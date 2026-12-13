"""Endpoint sinkronisasi progres: GET/PUT /api/v1/progress."""
from datetime import datetime
from typing import Any, Callable, Dict, Optional

from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

import models
from progress_sync import (
    MAX_BYTES,
    RevConflict,
    TooLarge,
    load_progress,
    save_progress,
)


class ProgressIn(BaseModel):
    data: Dict[str, Any]
    # Revisi terakhir yang dilihat klien (0 = belum pernah ada di server).
    base_rev: Optional[int] = Field(default=None, ge=0)


class ProgressOut(BaseModel):
    data: Optional[Dict[str, Any]] = None
    rev: int = 0
    updated_at: Optional[datetime] = None


class ProgressSaved(BaseModel):
    rev: int
    updated_at: Optional[datetime] = None


def build_router(
    get_session: Callable, get_current_user: Callable
) -> APIRouter:
    """Dibuat lewat fungsi agar tidak terjadi import melingkar dengan main.py."""
    router = APIRouter(prefix="/api/v1/progress", tags=["progress"])

    @router.get("", response_model=ProgressOut)
    def read_progress(
        current_user: models.User = Depends(get_current_user),
        db: Session = Depends(get_session),
    ):
        data, rev, updated_at = load_progress(db, current_user.id)
        return ProgressOut(data=data, rev=rev, updated_at=updated_at)

    @router.put("", response_model=ProgressSaved)
    def write_progress(
        payload: ProgressIn,
        current_user: models.User = Depends(get_current_user),
        db: Session = Depends(get_session),
    ):
        try:
            rev, updated_at = save_progress(
                db, current_user.id, payload.data, payload.base_rev
            )
        except RevConflict as exc:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=(
                    "Progres di server lebih baru (rev "
                    f"{exc.current_rev}). Ambil, gabungkan, lalu kirim ulang."
                ),
            )
        except TooLarge:
            raise HTTPException(
                status_code=status.HTTP_413_REQUEST_ENTITY_TOO_LARGE,
                detail=f"Data progres terlalu besar (maks {MAX_BYTES} byte).",
            )
        return ProgressSaved(rev=rev, updated_at=updated_at)

    return router
