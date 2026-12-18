"""Reset password lewat email: kode 6 digit + pengiriman SMTP.

Alur
----
1. Pengguna memasukkan email -> `issue_code` membuat kode 6 digit (berlaku 15
   menit) dan server mengirimkannya lewat email (SMTP).
2. Pengguna memasukkan email + kode + password baru -> `verify_and_consume`
   memeriksa kode (maks. 5 percobaan, sekali pakai), lalu password diganti.

Keamanan: kode TIDAK disimpan polos (HMAC-SHA256 dengan SECRET_KEY), percobaan
dibatasi, kode lama dibatalkan saat kode baru dibuat, dan jeda 60 detik antar
permintaan. Modul ini tidak mengimpor FastAPI sehingga mudah diuji.
"""
from __future__ import annotations

import hashlib
import hmac
import logging
import os
import secrets
import smtplib
import ssl
from datetime import datetime, timedelta
from email.message import EmailMessage
from typing import Optional

from sqlalchemy import Boolean, Column, DateTime, ForeignKey, Integer, String
from sqlalchemy.orm import Session

import models
from database import Base

logger = logging.getLogger("bioverse.reset")

CODE_TTL_MINUTES = 15
MAX_ATTEMPTS = 5
RESEND_COOLDOWN_SECONDS = 60

GENERIC_ERROR = "Kode salah atau sudah kedaluwarsa."


class PasswordReset(Base):
    __tablename__ = "password_resets"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(
        Integer, ForeignKey("users.id", ondelete="CASCADE"), nullable=False, index=True
    )
    code_hash = Column(String(64), nullable=False)
    expires_at = Column(DateTime, nullable=False)
    attempts = Column(Integer, nullable=False, default=0)
    used = Column(Boolean, nullable=False, default=False)
    created_at = Column(DateTime, default=models.utcnow)


class ResetError(Exception):
    def __init__(self, message: str = GENERIC_ERROR) -> None:
        super().__init__(message)
        self.message = message


def hash_code(secret: str, user_id: int, code: str) -> str:
    return hmac.new(
        secret.encode("utf-8"), f"{user_id}:{code}".encode("utf-8"), hashlib.sha256
    ).hexdigest()


def issue_code(
    db: Session,
    user: models.User,
    secret: str,
    now: Optional[datetime] = None,
) -> Optional[str]:
    """Buat kode baru. None bila permintaan sebelumnya masih < 60 detik lalu."""
    now = now or models.utcnow()

    last = (
        db.query(PasswordReset)
        .filter(PasswordReset.user_id == user.id)
        .order_by(PasswordReset.id.desc())
        .first()
    )
    if last is not None and (now - last.created_at).total_seconds() < RESEND_COOLDOWN_SECONDS:
        return None

    # batalkan semua kode lama yang belum dipakai
    db.query(PasswordReset).filter(
        PasswordReset.user_id == user.id, PasswordReset.used.is_(False)
    ).update({PasswordReset.used: True}, synchronize_session=False)

    code = f"{secrets.randbelow(10 ** 6):06d}"
    db.add(
        PasswordReset(
            user_id=user.id,
            code_hash=hash_code(secret, user.id, code),
            expires_at=now + timedelta(minutes=CODE_TTL_MINUTES),
            created_at=now,
        )
    )
    db.commit()
    return code


def verify_and_consume(
    db: Session,
    user: models.User,
    code: str,
    secret: str,
    now: Optional[datetime] = None,
) -> None:
    """Memeriksa kode; lolos = kode ditandai terpakai. Gagal -> ResetError."""
    now = now or models.utcnow()

    row = (
        db.query(PasswordReset)
        .filter(PasswordReset.user_id == user.id, PasswordReset.used.is_(False))
        .order_by(PasswordReset.id.desc())
        .first()
    )
    if row is None:
        raise ResetError()

    if row.expires_at < now:
        row.used = True
        db.commit()
        raise ResetError()

    if row.attempts >= MAX_ATTEMPTS:
        row.used = True
        db.commit()
        raise ResetError("Terlalu banyak percobaan. Minta kode baru.")

    row.attempts += 1
    expected = hash_code(secret, user.id, code)
    if not hmac.compare_digest(row.code_hash, expected):
        db.commit()
        raise ResetError()

    row.used = True
    db.commit()


# ---------------------------------------------------------------- email
def smtp_configured() -> bool:
    return bool(os.getenv("SMTP_HOST", "").strip())


def dev_log_enabled() -> bool:
    """Hanya untuk uji lokal tanpa SMTP: kode dicetak di log server."""
    return os.getenv("DEV_PRINT_RESET_CODE", "").strip().lower() in {"1", "true", "yes"}


def build_message(to_email: str, nama: str, code: str) -> EmailMessage:
    sender = os.getenv("SMTP_FROM", "").strip() or os.getenv("SMTP_USER", "").strip()
    msg = EmailMessage()
    msg["Subject"] = f"Kode reset password BioVerse: {code}"
    msg["From"] = f"BioVerse <{sender}>" if sender else "BioVerse"
    msg["To"] = to_email
    msg.set_content(
        f"Halo {nama},\n\n"
        "Kami menerima permintaan untuk mengatur ulang password akun BioVerse-mu.\n\n"
        f"Kode verifikasi: {code}\n\n"
        f"Kode berlaku {CODE_TTL_MINUTES} menit dan hanya bisa dipakai sekali. "
        "Masukkan kode ini di aplikasi BioVerse bersama password barumu.\n\n"
        "Jika kamu tidak merasa memintanya, abaikan email ini; passwordmu tidak berubah.\n\n"
        "Salam,\nTim BioVerse\n"
    )
    return msg


def send_email(msg: EmailMessage) -> None:
    """Kirim lewat SMTP. SMTP_SECURITY: starttls (bawaan) | ssl | none."""
    host = os.environ["SMTP_HOST"].strip()
    port = int(os.getenv("SMTP_PORT", "587"))
    user = os.getenv("SMTP_USER", "").strip()
    password = os.getenv("SMTP_PASSWORD", "")
    security = os.getenv("SMTP_SECURITY", "").strip().lower() or (
        "ssl" if port == 465 else "starttls"
    )

    if security == "ssl":
        client = smtplib.SMTP_SSL(
            host, port, timeout=15, context=ssl.create_default_context()
        )
    else:
        client = smtplib.SMTP(host, port, timeout=15)

    with client:
        if security == "starttls":
            client.starttls(context=ssl.create_default_context())
        if user:
            client.login(user, password)
        client.send_message(msg)


def deliver_code(to_email: str, nama: str, code: str) -> None:
    """Dijalankan di background; tidak pernah melempar error ke pengguna."""
    try:
        if smtp_configured():
            send_email(build_message(to_email, nama, code))
            logger.info("Kode reset terkirim ke %s", to_email)
        elif dev_log_enabled():
            logger.warning("[DEV] Kode reset untuk %s = %s", to_email, code)
    except Exception:  # noqa: BLE001
        logger.exception("Gagal mengirim email reset password ke %s", to_email)
