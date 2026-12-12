"""Logika peringkat (leaderboard) BioVerse.

Murni SQLAlchemy (tanpa FastAPI) sehingga mudah diuji.

Aturan poin
-----------
Poin seorang pengguna = jumlah SKOR TERBAIK pada setiap kuis (per
`kategori_quiz`). Mengulang kuis yang sama hanya mengganti skor bila lebih
tinggi, jadi poin tidak bisa "dipompa" dengan mengulang-ulang satu kuis.
"""
from __future__ import annotations

from dataclasses import dataclass
from datetime import timedelta
from typing import List, Optional

from sqlalchemy import func
from sqlalchemy.orm import Session

import models

# nama periode -> jumlah hari (None = sepanjang waktu)
PERIODS = {"all": None, "week": 7, "month": 30}


@dataclass
class RankRow:
    rank: int
    user_id: int
    nama: str
    avatar_index: int
    total_score: int
    quizzes_done: int


def compute_ranking(db: Session, period: str = "all") -> List[RankRow]:
    """Seluruh pemain yang punya skor, urut dari peringkat 1.

    Pemain dengan poin sama berbagi peringkat yang sama (1, 2, 2, 4, ...).
    """
    days = PERIODS.get(period)

    category = func.coalesce(models.UserScore.kategori_quiz, "")
    best_query = db.query(
        models.UserScore.user_id.label("user_id"),
        category.label("category"),
        func.max(models.UserScore.skor).label("best"),
    )
    if days:
        since = models.utcnow() - timedelta(days=days)
        best_query = best_query.filter(models.UserScore.created_at >= since)
    best = best_query.group_by(models.UserScore.user_id, category).subquery()

    total = func.sum(best.c.best)
    rows = (
        db.query(
            models.User.id,
            models.User.nama,
            models.User.avatar_index,
            total.label("total_score"),
            func.count(best.c.category).label("quizzes_done"),
        )
        .join(best, best.c.user_id == models.User.id)
        .filter(models.User.is_active.is_(True))
        .group_by(models.User.id, models.User.nama, models.User.avatar_index)
        .order_by(total.desc(), models.User.id.asc())
        .all()
    )

    result: List[RankRow] = []
    previous_total: Optional[int] = None
    previous_rank = 0
    for position, row in enumerate(rows, start=1):
        score = int(row.total_score or 0)
        rank = previous_rank if score == previous_total else position
        result.append(
            RankRow(
                rank=rank,
                user_id=row.id,
                nama=row.nama,
                avatar_index=int(row.avatar_index or 0),
                total_score=score,
                quizzes_done=int(row.quizzes_done or 0),
            )
        )
        previous_total, previous_rank = score, rank
    return result


def find_user(rows: List[RankRow], user_id: int) -> Optional[RankRow]:
    return next((r for r in rows if r.user_id == user_id), None)
