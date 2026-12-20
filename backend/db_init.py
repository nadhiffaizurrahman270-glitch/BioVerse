"""Inisialisasi database: buat tabel yang belum ada, migrasi ringan, dan seed.

AMAN UNTUK ROLE NON-OWNER. Aplikasi sebaiknya berjalan dengan role terbatas
(mis. `bioverse_api`) yang BUKAN pemilik tabel. Di PostgreSQL, ALTER TABLE
selalu butuh hak pemilik (bahkan `ADD COLUMN IF NOT EXISTS` pada kolom yang
sudah ada), jadi modul ini:

  * memeriksa dulu (hanya baca) dan TIDAK menjalankan ALTER bila kolom sudah ada;
  * bila perlu mengubah skema tapi tidak punya hak, hanya MENCATAT PERINGATAN
    yang jelas dan server tetap hidup (tidak 503);
  * menyarankan menjalankan `migrations/001_owner_migration.sql` sebagai pemilik.

Env `AUTO_MIGRATE=false` mematikan seluruh perubahan skema otomatis (disarankan
di produksi bila skema sudah dikelola lewat SQL).

Aman dipanggil berkali-kali dan aman dari balapan beberapa worker uvicorn
(advisory lock PostgreSQL).
"""
from __future__ import annotations

import logging
import os
from typing import List, Optional

from sqlalchemy import inspect, text
from sqlalchemy.exc import DBAPIError, SQLAlchemyError

import models
from database import Base, SessionLocal, engine
from seed import seed_initial_materi

logger = logging.getLogger("bioverse.db")

_ADVISORY_LOCK_KEY = 72_727_401  # angka bebas, harus sama di semua worker

_HINT = (
    "Jalankan backend/migrations/001_owner_migration.sql sebagai pemilik tabel "
    "(mis. role postgres) di pgAdmin."
)

# (tabel, kolom, definisi) - kolom yang ditambahkan pada versi baru aplikasi.
_COLUMNS = [
    ("users", "avatar_index", "INTEGER NOT NULL DEFAULT 0"),
    ("user_scores", "kategori_quiz", "VARCHAR(100)"),
    ("materi", "created_at", "TIMESTAMP"),
    ("questions", "penjelasan", "TEXT"),
]


def _auto_migrate_enabled() -> bool:
    return os.getenv("AUTO_MIGRATE", "true").strip().lower() not in {"0", "false", "no", "off"}


def _short(exc: Exception) -> str:
    """Satu baris pesan error database (tanpa SQL panjang)."""
    orig = getattr(exc, "orig", None)
    message = str(orig if orig is not None else exc).strip()
    return message.splitlines()[0] if message else exc.__class__.__name__


# --------------------------------------------------------- pemeriksaan (baca)
def _table_exists(conn, table: str) -> bool:
    row = conn.execute(
        text(
            "SELECT 1 FROM information_schema.tables "
            "WHERE table_schema = current_schema() AND table_name = :t"
        ),
        {"t": table},
    ).first()
    return row is not None


def _column_exists(conn, table: str, column: str) -> bool:
    row = conn.execute(
        text(
            "SELECT 1 FROM information_schema.columns "
            "WHERE table_schema = current_schema() "
            "AND table_name = :t AND column_name = :c"
        ),
        {"t": table, "c": column},
    ).first()
    return row is not None


def _try(conn, description: str, sql: str, params: Optional[dict] = None) -> bool:
    """Jalankan satu perubahan di dalam SAVEPOINT; gagal -> peringatan saja."""
    try:
        with conn.begin_nested():
            conn.execute(text(sql), params or {})
        return True
    except DBAPIError as exc:
        logger.warning("Migrasi '%s' dilewati: %s. %s", description, _short(exc), _HINT)
        return False


def _ensure_column(conn, table: str, column: str, ddl: str) -> None:
    if not _table_exists(conn, table):
        return  # tabelnya belum ada; dibuat terpisah
    if _column_exists(conn, table, column):
        return  # sudah ada -> TIDAK perlu ALTER (yang butuh hak pemilik)
    _try(
        conn,
        f"{table}.{column}",
        f"ALTER TABLE {table} ADD COLUMN IF NOT EXISTS {column} {ddl}",
    )


def _run_postgres_migrations(conn) -> None:
    """Menyamakan tabel lama dengan models.py tanpa menghapus data."""
    for table, column, ddl in _COLUMNS:
        _ensure_column(conn, table, column, ddl)

    if _table_exists(conn, "materi") and _column_exists(conn, "materi", "created_at"):
        _try(
            conn,
            "isi materi.created_at",
            "UPDATE materi SET created_at = NOW() WHERE created_at IS NULL",
        )

    # SQL lama mendefinisikan `materi.id` tanpa auto-increment.
    if _table_exists(conn, "materi"):
        row = conn.execute(
            text(
                "SELECT column_default, is_identity FROM information_schema.columns "
                "WHERE table_schema = current_schema() "
                "AND table_name = 'materi' AND column_name = 'id'"
            )
        ).first()
        if row is not None and row[0] is None and row[1] != "YES":
            _try(conn, "materi_id_seq", "CREATE SEQUENCE IF NOT EXISTS materi_id_seq")
            _try(conn, "materi_id_seq owner", "ALTER SEQUENCE materi_id_seq OWNED BY materi.id")
            _try(
                conn,
                "materi.id default",
                "ALTER TABLE materi ALTER COLUMN id SET DEFAULT nextval('materi_id_seq')",
            )

        seq = conn.execute(text("SELECT pg_get_serial_sequence('materi', 'id')")).scalar()
        if seq:
            _try(
                conn,
                "sinkron sequence materi",
                "SELECT setval(CAST(:seq AS regclass), "
                "GREATEST((SELECT COALESCE(MAX(id), 0) FROM materi), 1), "
                "(SELECT COUNT(*) > 0 FROM materi))",
                {"seq": seq},
            )


def _create_missing_tables() -> None:
    """Membuat tabel yang belum ada, satu per satu (satu gagal tidak menghentikan yang lain)."""
    for table in Base.metadata.sorted_tables:
        try:
            table.create(bind=engine, checkfirst=True)
        except SQLAlchemyError as exc:
            logger.warning("Tabel '%s' tidak dibuat: %s. %s", table.name, _short(exc), _HINT)


def schema_problems() -> List[str]:
    """Daftar tabel/kolom yang diharapkan aplikasi tetapi belum ada di database."""
    try:
        inspector = inspect(engine)
        existing = set(inspector.get_table_names())
        problems: List[str] = []
        for table in Base.metadata.sorted_tables:
            if table.name not in existing:
                problems.append(f"tabel '{table.name}' belum ada")
                continue
            columns = {c["name"] for c in inspector.get_columns(table.name)}
            for column in table.columns:
                if column.name not in columns:
                    problems.append(f"kolom '{table.name}.{column.name}' belum ada")
        return problems
    except SQLAlchemyError as exc:
        return [f"gagal memeriksa skema: {_short(exc)}"]


def init_db() -> None:
    is_pg = engine.dialect.name == "postgresql"

    lock_conn = engine.connect()
    try:
        if is_pg:
            lock_conn.execute(
                text("SELECT pg_advisory_lock(:k)"), {"k": _ADVISORY_LOCK_KEY}
            )
            lock_conn.commit()

        if _auto_migrate_enabled():
            _create_missing_tables()
            if is_pg:
                with engine.begin() as conn:
                    _run_postgres_migrations(conn)
        else:
            logger.info("AUTO_MIGRATE=false: perubahan skema otomatis dimatikan.")

        try:
            with SessionLocal() as db:
                seed_initial_materi(db)
        except SQLAlchemyError as exc:
            logger.warning("Seed materi dilewati: %s", _short(exc))

        problems = schema_problems()
        if problems:
            logger.warning(
                "Skema database belum lengkap (%d masalah): %s. %s",
                len(problems),
                "; ".join(problems),
                _HINT,
            )
        else:
            logger.info("Database siap (%s), skema lengkap.", engine.dialect.name)
    finally:
        try:
            if is_pg:
                lock_conn.execute(
                    text("SELECT pg_advisory_unlock(:k)"), {"k": _ADVISORY_LOCK_KEY}
                )
                lock_conn.commit()
        finally:
            lock_conn.close()


# Diimpor agar `models` terdaftar di Base.metadata sebelum membuat tabel.
__all__ = ["init_db", "schema_problems", "models"]
