"""Inisialisasi database: buat tabel, migrasi ringan, dan seed materi awal.

Aman dipanggil berkali-kali (idempotent) dan aman dari race condition ketika
beberapa worker uvicorn start bersamaan (memakai advisory lock PostgreSQL).
"""
from __future__ import annotations

import logging

from sqlalchemy import text

import models
from database import Base, SessionLocal, engine
from seed import seed_initial_materi

logger = logging.getLogger("bioverse.db")

_ADVISORY_LOCK_KEY = 72_727_401  # angka bebas, harus sama di semua worker


def _run_postgres_migrations(conn) -> None:
    """Menyamakan tabel lama dengan models.py tanpa menghapus data.

    `create_all` hanya membuat tabel yang belum ada; ia TIDAK menambah kolom
    pada tabel yang sudah ada. Karena itu kolom baru ditambahkan di sini.
    """
    conn.execute(text(
        "ALTER TABLE users ADD COLUMN IF NOT EXISTS "
        "avatar_index INTEGER NOT NULL DEFAULT 0"
    ))
    conn.execute(text(
        "ALTER TABLE user_scores ADD COLUMN IF NOT EXISTS "
        "kategori_quiz VARCHAR(100)"
    ))
    conn.execute(text(
        "ALTER TABLE questions ADD COLUMN IF NOT EXISTS penjelasan TEXT"
    ))

    # Tabel `materi` yang dibuat lewat seed_materi.sql versi lama tidak punya
    # created_at sehingga SELECT dari API gagal ("column does not exist").
    conn.execute(text(
        "ALTER TABLE materi ADD COLUMN IF NOT EXISTS created_at TIMESTAMP"
    ))
    conn.execute(text(
        "UPDATE materi SET created_at = NOW() WHERE created_at IS NULL"
    ))

    # SQL lama mendefinisikan `id integer PRIMARY KEY` tanpa auto-increment,
    # sehingga INSERT dari API (POST /materi) gagal karena id NULL.
    row = conn.execute(text(
        "SELECT column_default, is_identity FROM information_schema.columns "
        "WHERE table_schema = current_schema() "
        "AND table_name = 'materi' AND column_name = 'id'"
    )).first()
    if row is not None and row[0] is None and row[1] != "YES":
        conn.execute(text("CREATE SEQUENCE IF NOT EXISTS materi_id_seq"))
        conn.execute(text("ALTER SEQUENCE materi_id_seq OWNED BY materi.id"))
        conn.execute(text(
            "ALTER TABLE materi ALTER COLUMN id SET DEFAULT nextval('materi_id_seq')"
        ))

    # Sinkronkan sequence bila id pernah dimasukkan manual (seed SQL).
    seq = conn.execute(text("SELECT pg_get_serial_sequence('materi', 'id')")).scalar()
    if seq:
        conn.execute(
            text(
                "SELECT setval(CAST(:seq AS regclass), "
                "GREATEST((SELECT COALESCE(MAX(id), 0) FROM materi), 1), "
                "(SELECT COUNT(*) > 0 FROM materi))"
            ),
            {"seq": seq},
        )


def init_db() -> None:
    is_pg = engine.dialect.name == "postgresql"

    lock_conn = engine.connect()
    try:
        if is_pg:
            lock_conn.execute(
                text("SELECT pg_advisory_lock(:k)"), {"k": _ADVISORY_LOCK_KEY}
            )
            lock_conn.commit()

        Base.metadata.create_all(bind=engine)

        if is_pg:
            with engine.begin() as conn:
                _run_postgres_migrations(conn)

        with SessionLocal() as db:
            seed_initial_materi(db)

        logger.info("Database siap (%s).", engine.dialect.name)
    finally:
        try:
            if is_pg:
                lock_conn.execute(
                    text("SELECT pg_advisory_unlock(:k)"), {"k": _ADVISORY_LOCK_KEY}
                )
                lock_conn.commit()
        finally:
            lock_conn.close()


# Diimpor agar `models` terdaftar di Base.metadata sebelum create_all.
__all__ = ["init_db", "models"]
