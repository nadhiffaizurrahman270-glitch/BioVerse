"""Uji logika peringkat dengan SQLite (tanpa PostgreSQL / FastAPI).

    python test_ranking.py
"""
import os

os.environ["DATABASE_URL"] = "sqlite://"  # hanya untuk uji

from datetime import timedelta  # noqa: E402

import models  # noqa: E402
from database import Base, SessionLocal, engine  # noqa: E402
from ranking import compute_ranking, find_user  # noqa: E402

# Hanya tabel yang dibutuhkan (kolom JSONB pada materi tidak ada di SQLite).
Base.metadata.create_all(
    bind=engine, tables=[models.User.__table__, models.UserScore.__table__]
)

db = SessionLocal()


def user(nama, avatar=0, active=True):
    u = models.User(
        nama=nama, email=f"{nama.lower()}@mail.com", hashed_password="x",
        avatar_index=avatar, is_active=active,
    )
    db.add(u)
    db.commit()
    return u


def score(u, kategori, skor, days_ago=0):
    db.add(models.UserScore(
        user_id=u.id, kategori_quiz=kategori, skor=skor,
        created_at=models.utcnow() - timedelta(days=days_ago),
    ))
    db.commit()


ani, budi, citra, dodi, eka = (
    user("Ani", 1), user("Budi", 2), user("Citra", 3),
    user("Dodi", 4, active=False), user("Eka"),
)

score(ani, "DNA", 30); score(ani, "Sel", 20)            # total 50
score(budi, "DNA", 10); score(budi, "DNA", 30)           # mengulang: terbaik 30
score(budi, "DNA", 20)                                   # lebih rendah, diabaikan
score(budi, "Sel", 20)                                   # total 50 (seri dgn Ani)
score(citra, "DNA", 40, days_ago=20)                     # hanya masuk 'month'/'all'
score(dodi, "DNA", 99)                                   # nonaktif -> tidak tampil
# eka: belum ada skor -> tidak tampil

rows = compute_ranking(db, "all")
print("all  :", [(r.nama, r.rank, r.total_score) for r in rows])
assert [r.nama for r in rows] == ["Ani", "Budi", "Citra"]
assert rows[0].total_score == 50 and rows[1].total_score == 50
assert rows[0].rank == rows[1].rank == 1, "seri berbagi peringkat"
assert rows[2].rank == 3, "peringkat setelah seri melompat"
assert rows[0].quizzes_done == 2 and rows[0].avatar_index == 1
assert all(r.nama != "Dodi" for r in rows)

week = compute_ranking(db, "week")
print("week :", [(r.nama, r.rank, r.total_score) for r in week])
assert [r.nama for r in week] == ["Ani", "Budi"], "Citra (20 hari lalu) tidak masuk minggu ini"

month = compute_ranking(db, "month")
assert [r.nama for r in month] == ["Ani", "Budi", "Citra"]

assert find_user(rows, citra.id).rank == 3
assert find_user(rows, eka.id) is None
print("SEMUA UJI PERINGKAT LOLOS")
