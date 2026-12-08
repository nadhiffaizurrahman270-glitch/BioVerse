"""Koneksi database PostgreSQL (SQLAlchemy 2.x + psycopg 3).

Urutan pembacaan konfigurasi:
  1. DATABASE_URL            (satu baris URL)
  2. DATABASE_HOST/PORT/NAME/USER/PASSWORD (variabel terpisah)

Tidak ada password bawaan di kode. Jika konfigurasi kosong, aplikasi berhenti
dengan pesan yang jelas, bukan diam-diam memakai kredensial tertentu.
"""
from __future__ import annotations

import os

from dotenv import load_dotenv
from sqlalchemy import create_engine
from sqlalchemy.engine import URL, make_url
from sqlalchemy.orm import declarative_base, sessionmaker

# override=False: variabel environment asli (systemd, Docker, hosting)
# selalu menang atas isi file .env.
load_dotenv()

_DRIVER = "postgresql+psycopg"  # psycopg 3 (paket: psycopg[binary])


def _normalize_url(raw: str) -> URL:
    """Ubah postgres:// / postgresql:// menjadi driver psycopg 3."""
    raw = raw.strip()
    if raw.startswith("postgres://"):
        raw = "postgresql://" + raw[len("postgres://"):]
    if raw.startswith("postgresql://"):
        raw = _DRIVER + "://" + raw[len("postgresql://"):]
    return make_url(raw)


def build_database_url() -> URL:
    direct = os.getenv("DATABASE_URL", "").strip()
    if direct:
        return _normalize_url(direct)

    host = os.getenv("DATABASE_HOST", "").strip()
    name = os.getenv("DATABASE_NAME", "").strip()
    user = os.getenv("DATABASE_USER", "").strip()
    password = os.getenv("DATABASE_PASSWORD", "")
    port = os.getenv("DATABASE_PORT", "5432").strip() or "5432"

    if host and name and user:
        # URL.create otomatis meng-escape karakter spesial pada password.
        return URL.create(
            _DRIVER,
            username=user,
            password=password or None,
            host=host,
            port=int(port),
            database=name,
        )

    raise RuntimeError(
        "Konfigurasi database belum diisi. Set DATABASE_URL, atau "
        "DATABASE_HOST + DATABASE_NAME + DATABASE_USER + DATABASE_PASSWORD "
        "di file backend/.env (lihat .env.example)."
    )


DATABASE_URL = build_database_url()

_engine_kwargs: dict = {"pool_pre_ping": True}
if DATABASE_URL.get_backend_name() == "sqlite":
    # Dipakai hanya untuk pengujian lokal tanpa PostgreSQL.
    _engine_kwargs["connect_args"] = {"check_same_thread": False}
else:
    _engine_kwargs.update(
        pool_recycle=1800,
        pool_size=5,
        max_overflow=10,
        # Jangan menggantung selamanya bila PostgreSQL belum menyala.
        connect_args={"connect_timeout": 5},
    )

engine = create_engine(DATABASE_URL, **_engine_kwargs)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
