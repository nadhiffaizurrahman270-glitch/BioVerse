"""Skema request/response API BioVerse (Pydantic v2)."""
from __future__ import annotations

from datetime import datetime
from typing import Any, Optional

from pydantic import BaseModel, ConfigDict, EmailStr, Field, field_validator

# Jumlah avatar bawaan di Flutter (assets/image/avatars/avatar_1..7.png).
MAX_AVATAR_INDEX = 6


# ==========================================
# MATERI  (field diselaraskan dengan BiologyTopic.fromJson di Flutter)
# ==========================================
class MateriBase(BaseModel):
    judul: str = Field(..., min_length=1, max_length=150)
    deskripsi: Optional[str] = ""
    kategori: Optional[str] = Field(default="General", max_length=50)
    level: Optional[str] = Field(default="Beginner", max_length=50)
    konten: str = Field(..., min_length=1)
    video_id: Optional[str] = Field(default=None, max_length=100)


class MateriCreate(MateriBase):
    pass


class MateriUpdate(BaseModel):
    judul: Optional[str] = Field(default=None, min_length=1, max_length=150)
    deskripsi: Optional[str] = None
    kategori: Optional[str] = Field(default=None, max_length=50)
    level: Optional[str] = Field(default=None, max_length=50)
    konten: Optional[str] = Field(default=None, min_length=1)
    video_id: Optional[str] = Field(default=None, max_length=100)


class MateriResponse(MateriBase):
    model_config = ConfigDict(from_attributes=True)

    id: int
    created_at: Optional[datetime] = None

    detail_interaktif: Optional[dict[str, Any]] = None


# ==========================================
# USER & AUTENTIKASI
# ==========================================
class UserCreate(BaseModel):
    nama: str = Field(..., min_length=1, max_length=100)
    email: EmailStr
    password: str = Field(..., min_length=6, max_length=128)

    @field_validator("nama")
    @classmethod
    def _strip_nama(cls, value: str) -> str:
        value = value.strip()
        if not value:
            raise ValueError("Nama tidak boleh kosong")
        return value


class UserOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    nama: str
    email: str  # str (bukan EmailStr) agar data lama yang tidak ketat tetap bisa dibaca
    role: str
    is_active: bool
    avatar_index: int = 0


class UserUpdate(BaseModel):
    nama: Optional[str] = Field(default=None, min_length=1, max_length=100)
    avatar_index: Optional[int] = Field(default=None, ge=0, le=MAX_AVATAR_INDEX)

    @field_validator("nama")
    @classmethod
    def _strip_nama(cls, value: Optional[str]) -> Optional[str]:
        if value is None:
            return value
        value = value.strip()
        if not value:
            raise ValueError("Nama tidak boleh kosong")
        return value


class UserMe(BaseModel):
    """Profil pengguna yang sedang login.

    Beberapa alias (`name`, `username`, `avatarIndex`) sengaja disertakan agar
    kompatibel dengan versi aplikasi Flutter yang lama maupun yang baru.
    """

    id: int
    nama: str
    name: str
    username: str
    email: str
    role: str
    xp: int
    avatar_index: int
    avatarIndex: int


class UserLogin(BaseModel):
    email: EmailStr
    password: str


class Token(BaseModel):
    access_token: str
    token_type: str


class GoogleLoginRequest(BaseModel):
    id_token: str = Field(..., min_length=10)


class PasswordResetRequest(BaseModel):
    email: EmailStr


class MessageResponse(BaseModel):
    message: str


# ==========================================
# SCORE & LEADERBOARD
# ==========================================
class ScoreCreate(BaseModel):
    skor: int = Field(..., ge=0, le=100_000)
    kategori_quiz: Optional[str] = Field(default=None, max_length=100)


class ScoreOut(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id: int
    user_id: int
    kategori_quiz: Optional[str] = None
    skor: int
    created_at: Optional[datetime] = None


class LeaderboardEntry(BaseModel):
    rank: int
    user_id: int
    nama: str
    email: Optional[str] = None
    avatar_index: int = 0
    total_score: int = 0
    quizzes_done: int = 0


# ==========================================
# BIOBOT AI TUTOR
# ==========================================
class AITutorRequest(BaseModel):
    pertanyaan: str = Field(..., min_length=1, max_length=2000)


# Alias agar kode lama yang memanggil TutorRequest tetap jalan.
TutorRequest = AITutorRequest


class TutorResponse(BaseModel):
    status: str
    pertanyaan: str
    jawaban: str
