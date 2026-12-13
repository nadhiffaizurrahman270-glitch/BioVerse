"""Penyimpanan progres belajar per akun (tabel `user_progress`).

Satu baris per pengguna berisi snapshot JSON dari aplikasi (progres kuis, XP,
streak, aktivitas harian, bookmark). Server tidak menafsirkan isinya; aplikasi
yang menggabungkan (merge) data dari beberapa perangkat.

Konkurensi memakai nomor revisi (`rev`): klien mengirim `base_rev` yang ia
lihat terakhir; jika server sudah lebih baru, simpan ditolak (RevConflict) dan
klien harus mengambil, menggabungkan, lalu mengirim ulang.

Modul ini sengaja TIDAK mengimpor FastAPI/Pydantic agar mudah diuji.
"""
from __future__ import annotations

import json
from datetime import datetime
from typing import Any, Dict, Optional, Tuple

from sqlalchemy import JSON, Column, DateTime, ForeignKey, Integer
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

import models
from database import Base

MAX_BYTES = 200_000  # batas ukuran snapshot per pengguna


class UserProgress(Base):
    __tablename__ = "user_progress"

    user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )
    # JSONB di PostgreSQL, JSON biasa di SQLite (untuk uji).
    data = Column(JSON().with_variant(JSONB(), "postgresql"), nullable=False)
    rev = Column(Integer, nullable=False, default=1)
    updated_at = Column(DateTime, default=models.utcnow, onupdate=models.utcnow)


class RevConflict(Exception):
    """base_rev klien tidak sama dengan revisi di server."""

    def __init__(self, current_rev: int) -> None:
        super().__init__(f"konflik revisi, server di rev {current_rev}")
        self.current_rev = current_rev


class TooLarge(Exception):
    """Snapshot melebihi MAX_BYTES."""


def load_progress(
    db: Session, user_id: int
) -> Tuple[Optional[Dict[str, Any]], int, Optional[datetime]]:
    """(data, rev, updated_at). Belum pernah menyimpan -> (None, 0, None)."""
    row = db.get(UserProgress, user_id)
    if row is None:
        return None, 0, None
    return row.data, int(row.rev), row.updated_at


def save_progress(
    db: Session,
    user_id: int,
    data: Dict[str, Any],
    base_rev: Optional[int],
) -> Tuple[int, Optional[datetime]]:
    """Simpan snapshot. Mengembalikan (rev baru, updated_at).

    base_rev None  : timpa tanpa cek (tidak disarankan).
    base_rev 0     : hanya boleh jika belum ada baris untuk pengguna ini.
    base_rev N > 0 : hanya berhasil jika revisi di server tepat N.
    """
    size = len(json.dumps(data, separators=(",", ":"), ensure_ascii=False).encode("utf-8"))
    if size > MAX_BYTES:
        raise TooLarge(f"{size} byte > {MAX_BYTES} byte")

    row = db.get(UserProgress, user_id)

    if row is None:
        if base_rev not in (None, 0):
            raise RevConflict(0)
        row = UserProgress(user_id=user_id, data=data, rev=1)
        db.add(row)
        try:
            db.commit()
        except IntegrityError:  # perangkat lain menyimpan lebih dulu
            db.rollback()
            raise RevConflict(1)
        db.refresh(row)
        return int(row.rev), row.updated_at

    if base_rev is None:
        row.data = data
        row.rev = int(row.rev) + 1
        db.commit()
        db.refresh(row)
        return int(row.rev), row.updated_at

    # Perbarui secara atomik hanya jika revisi masih sama (anti balapan).
    updated = (
        db.query(UserProgress)
        .filter(UserProgress.user_id == user_id, UserProgress.rev == base_rev)
        .update(
            {
                UserProgress.data: data,
                UserProgress.rev: UserProgress.rev + 1,
                UserProgress.updated_at: models.utcnow(),
            },
            synchronize_session=False,
        )
    )
    if updated == 0:
        db.rollback()
        db.expire_all()
        current = db.get(UserProgress, user_id)
        raise RevConflict(int(current.rev) if current else 0)

    db.commit()
    db.expire_all()
    row = db.get(UserProgress, user_id)
    return int(row.rev), row.updated_at
