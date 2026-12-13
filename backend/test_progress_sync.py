"""Uji penyimpanan progres per akun dengan SQLite (tanpa PostgreSQL/FastAPI).

    python test_progress_sync.py
"""
import os

os.environ["DATABASE_URL"] = "sqlite://"  # hanya untuk uji

import models  # noqa: E402
from database import Base, SessionLocal, engine  # noqa: E402
from progress_sync import (  # noqa: E402
    MAX_BYTES,
    RevConflict,
    TooLarge,
    UserProgress,
    load_progress,
    save_progress,
)

Base.metadata.create_all(
    bind=engine,
    tables=[models.User.__table__, UserProgress.__table__],
)
db = SessionLocal()


def make_user(name):
    u = models.User(nama=name, email=f"{name}@mail.com", hashed_password="x")
    db.add(u)
    db.commit()
    return u


def expect(exc, fn):
    try:
        fn()
    except exc as e:
        return e
    raise AssertionError(f"harus melempar {exc.__name__}")


ani, budi = make_user("ani"), make_user("budi")
snap1 = {"v": 1, "progress": {"DNA": {"score": 3, "totalQuestions": 3}}}
snap2 = {"v": 1, "progress": {"DNA": {"score": 3, "totalQuestions": 3}, "Sel": {"score": 2, "totalQuestions": 4}}}

# 1. belum ada data
assert load_progress(db, ani.id) == (None, 0, None)

# 2. simpan pertama (base_rev 0) -> rev 1
rev, ts = save_progress(db, ani.id, snap1, 0)
assert rev == 1 and ts is not None
data, rev, _ = load_progress(db, ani.id)
assert data == snap1 and rev == 1

# 3. perbarui dengan base_rev benar -> rev 2
rev, _ = save_progress(db, ani.id, snap2, 1)
assert rev == 2 and load_progress(db, ani.id)[0] == snap2

# 4. base_rev usang (perangkat lain sudah menyimpan) -> konflik, data tidak berubah
e = expect(RevConflict, lambda: save_progress(db, ani.id, snap1, 1))
assert e.current_rev == 2
assert load_progress(db, ani.id)[0] == snap2, "konflik tidak boleh menimpa data"

# 5. base_rev 0 padahal sudah ada baris -> konflik
expect(RevConflict, lambda: save_progress(db, ani.id, snap1, 0))

# 6. baris belum ada tapi klien mengaku rev 5 -> konflik
expect(RevConflict, lambda: save_progress(db, budi.id, snap1, 5))

# 7. data antarpengguna terpisah
save_progress(db, budi.id, {"v": 1, "progress": {}}, 0)
assert load_progress(db, ani.id)[0] == snap2
assert load_progress(db, budi.id)[0] == {"v": 1, "progress": {}}

# 8. timpa tanpa cek (base_rev None) menaikkan rev
rev, _ = save_progress(db, ani.id, snap1, None)
assert rev == 3

# 9. terlalu besar ditolak dan tidak mengubah data
big = {"v": 1, "blob": "x" * (MAX_BYTES + 10)}
expect(TooLarge, lambda: save_progress(db, ani.id, big, 3))
assert load_progress(db, ani.id)[1] == 3

# 10. karakter Unicode aman
uni = {"v": 1, "progress": {"Sel \u2013 Tumbuhan \u2603": {"score": 1, "totalQuestions": 2}}}
rev, _ = save_progress(db, ani.id, uni, 3)
assert load_progress(db, ani.id)[0] == uni and rev == 4

print("SEMUA UJI SINKRONISASI PROGRES LOLOS")
