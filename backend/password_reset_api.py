"""Endpoint reset password: POST /api/v1/auth/reset-password[/confirm]."""
from typing import Callable

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, Request, status
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy.orm import Session

from password_reset import (
    CODE_TTL_MINUTES,
    ResetError,
    deliver_code,
    dev_log_enabled,
    issue_code,
    smtp_configured,
    verify_and_consume,
)


class ForgotIn(BaseModel):
    email: EmailStr


class ResetIn(BaseModel):
    email: EmailStr
    code: str = Field(..., pattern=r"^\d{6}$")
    new_password: str = Field(..., min_length=6, max_length=128)


class MessageOut(BaseModel):
    message: str


def build_router(
    get_session: Callable,
    find_user_by_email: Callable,
    hash_password: Callable,
    rate_limit: Callable,
    secret: str,
) -> APIRouter:
    """Dibuat lewat fungsi agar tidak terjadi import melingkar dengan main.py."""
    router = APIRouter(prefix="/api/v1/auth", tags=["auth"])

    @router.post("/reset-password", response_model=MessageOut)
    def request_reset(
        req: ForgotIn,
        request: Request,
        background: BackgroundTasks,
        db: Session = Depends(get_session),
    ):
        rate_limit(request)

        if not (smtp_configured() or dev_log_enabled()):
            raise HTTPException(
                status_code=status.HTTP_501_NOT_IMPLEMENTED,
                detail="Reset password lewat email belum diaktifkan. Hubungi admin BioVerse.",
            )

        user = find_user_by_email(db, str(req.email))
        if user is not None and user.is_active:
            code = issue_code(db, user, secret)
            if code:
                background.add_task(deliver_code, user.email, user.nama, code)

        # Jawaban SAMA baik email terdaftar maupun tidak (anti penebakan akun).
        return MessageOut(
            message=(
                "Jika email terdaftar, kode reset sudah dikirim. Cek inbox atau "
                f"folder spam (berlaku {CODE_TTL_MINUTES} menit)."
            )
        )

    @router.post("/reset-password/confirm", response_model=MessageOut)
    def confirm_reset(
        req: ResetIn,
        request: Request,
        db: Session = Depends(get_session),
    ):
        rate_limit(request)

        user = find_user_by_email(db, str(req.email))
        try:
            if user is None or not user.is_active:
                raise ResetError()
            verify_and_consume(db, user, req.code, secret)
        except ResetError as exc:
            raise HTTPException(status_code=400, detail=exc.message)

        user.hashed_password = hash_password(req.new_password)
        db.commit()
        return MessageOut(message="Password berhasil diubah. Silakan masuk dengan password baru.")

    return router
