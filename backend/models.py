from __future__ import annotations

from datetime import datetime, timezone

from sqlalchemy import (
    Boolean,
    Column,
    DateTime,
    ForeignKey,
    Integer,
    String,
    Text,
)
from sqlalchemy.orm import relationship

from database import Base

from sqlalchemy.dialects.postgresql import JSONB


def utcnow() -> datetime:
    """UTC naive (kolom TIMESTAMP tanpa zona waktu, sama seperti skema lama)."""
    return datetime.now(timezone.utc).replace(tzinfo=None)


class User(Base):
    __tablename__ = "users"

    id = Column(Integer, primary_key=True, index=True)
    nama = Column(String, nullable=False)
    email = Column(String, unique=True, index=True, nullable=False)
    hashed_password = Column(String, nullable=False)
    role = Column(String, default="student", nullable=False)  # 'student' | 'admin'
    is_active = Column(Boolean, default=True, nullable=False)
    avatar_index = Column(Integer, default=0, server_default="0", nullable=False)
    created_at = Column(DateTime, default=utcnow)

    scores = relationship(
        "UserScore", back_populates="user", cascade="all, delete-orphan"
    )


class Materi(Base):
    __tablename__ = "materi"

    id = Column(Integer, primary_key=True, index=True)
    judul = Column(String(150), nullable=False)
    kategori = Column(String(50), default="General")
    level = Column(String(50), default="Beginner")
    deskripsi = Column(Text, nullable=True)
    konten = Column(Text, nullable=False)
    video_id = Column(String(100), nullable=True) 
    detail_interaktif = Column(JSONB, nullable=True)
    created_at = Column(DateTime, default=utcnow)


class UserScore(Base):
    __tablename__ = "user_scores"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    kategori_quiz = Column(String(100), nullable=True)
    skor = Column(Integer, nullable=False)
    created_at = Column(DateTime, default=utcnow)

    user = relationship("User", back_populates="scores")


class Question(Base):
    __tablename__ = "questions"

    id = Column(Integer, primary_key=True, index=True)
    materi_id = Column(
        Integer, ForeignKey("materi.id", ondelete="CASCADE"), nullable=False, index=True
    )
    pertanyaan = Column(Text, nullable=False)
    pilihan = Column(JSONB, nullable=False)
    jawaban_benar = Column(Integer, nullable=False)
    penjelasan = Column(Text, nullable=True)
    created_at = Column(DateTime, default=utcnow)
