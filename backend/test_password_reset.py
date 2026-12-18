"""Uji alur reset password dengan SQLite + SMTP palsu (tanpa FastAPI/jaringan).

    python test_password_reset.py
"""
import os

os.environ["DATABASE_URL"] = "sqlite://"  # hanya untuk uji

from datetime import timedelta  # noqa: E402
from unittest import mock  # noqa: E402

import models  # noqa: E402
import password_reset as pr  # noqa: E402
from database import Base, SessionLocal, engine  # noqa: E402

Base.metadata.create_all(
    bind=engine, tables=[models.User.__table__, pr.PasswordReset.__table__]
)
db = SessionLocal()
SECRET = "kunci-uji"

user = models.User(nama="Ani", email="ani@mail.com", hashed_password="lama")
other = models.User(nama="Budi", email="budi@mail.com", hashed_password="x")
db.add_all([user, other])
db.commit()


def expect_error(fn, message=None):
    try:
        fn()
    except pr.ResetError as e:
        if message:
            assert message in e.message, e.message
        return e
    raise AssertionError("harus melempar ResetError")


t0 = models.utcnow()

# 1. kode 6 digit, tersimpan sebagai hash (bukan polos)
code = pr.issue_code(db, user, SECRET, now=t0)
assert code and len(code) == 6 and code.isdigit()
row = db.query(pr.PasswordReset).filter_by(user_id=user.id).one()
assert row.code_hash != code and len(row.code_hash) == 64 and code not in row.code_hash

# 2. permintaan ulang < 60 detik ditolak (None)
assert pr.issue_code(db, user, SECRET, now=t0 + timedelta(seconds=10)) is None

# 3. kode salah -> error, dihitung sebagai percobaan, kode masih bisa dipakai
wrong = "000000" if code != "000000" else "111111"
expect_error(lambda: pr.verify_and_consume(db, user, wrong, SECRET, now=t0 + timedelta(minutes=1)))
assert db.query(pr.PasswordReset).filter_by(user_id=user.id).one().attempts == 1

# 4. kode benar -> lolos, lalu TIDAK bisa dipakai lagi (sekali pakai)
pr.verify_and_consume(db, user, code, SECRET, now=t0 + timedelta(minutes=2))
expect_error(lambda: pr.verify_and_consume(db, user, code, SECRET, now=t0 + timedelta(minutes=3)))

# 5. kode milik pengguna lain tidak berlaku
code2 = pr.issue_code(db, user, SECRET, now=t0 + timedelta(minutes=5))
expect_error(lambda: pr.verify_and_consume(db, other, code2, SECRET, now=t0 + timedelta(minutes=6)))

# 6. kode baru membatalkan kode lama
code3 = pr.issue_code(db, user, SECRET, now=t0 + timedelta(minutes=7))
assert code3
if code3 != code2:
    expect_error(lambda: pr.verify_and_consume(db, user, code2, SECRET, now=t0 + timedelta(minutes=8)))
pr.verify_and_consume(db, user, code3, SECRET, now=t0 + timedelta(minutes=8))

# 7. kedaluwarsa setelah 15 menit
code4 = pr.issue_code(db, user, SECRET, now=t0 + timedelta(minutes=20))
expect_error(lambda: pr.verify_and_consume(db, user, code4, SECRET, now=t0 + timedelta(minutes=36)))

# 8. maksimal 5 percobaan, setelah itu kode hangus (walau lalu benar)
code5 = pr.issue_code(db, user, SECRET, now=t0 + timedelta(minutes=40))
bad = "000000" if code5 != "000000" else "111111"
for i in range(pr.MAX_ATTEMPTS):
    expect_error(lambda: pr.verify_and_consume(db, user, bad, SECRET, now=t0 + timedelta(minutes=41)))
expect_error(lambda: pr.verify_and_consume(db, user, code5, SECRET, now=t0 + timedelta(minutes=41)), "Terlalu banyak")
expect_error(lambda: pr.verify_and_consume(db, user, code5, SECRET, now=t0 + timedelta(minutes=42)))

# 9. email: isi pesan memuat kode & nama
os.environ.update(SMTP_HOST="smtp.test", SMTP_PORT="587", SMTP_USER="bot@bioverse.id", SMTP_PASSWORD="rahasia")
msg = pr.build_message("ani@mail.com", "Ani", "123456")
body = msg.get_content()
assert "123456" in body and "Ani" in body and "123456" in msg["Subject"]
assert msg["To"] == "ani@mail.com" and "bot@bioverse.id" in msg["From"]

# 10. pengiriman SMTP: STARTTLS -> login -> kirim (SMTP palsu)
calls = []


class FakeSMTP:
    def __init__(self, host, port, timeout=None, context=None):
        calls.append(("connect", host, port))

    def __enter__(self):
        return self

    def __exit__(self, *a):
        calls.append(("quit",))

    def starttls(self, context=None):
        calls.append(("starttls",))

    def login(self, u, p):
        calls.append(("login", u, p))

    def send_message(self, m):
        calls.append(("send", m["To"]))


with mock.patch("smtplib.SMTP", FakeSMTP):
    pr.deliver_code("ani@mail.com", "Ani", "123456")
assert calls == [
    ("connect", "smtp.test", 587), ("starttls",),
    ("login", "bot@bioverse.id", "rahasia"), ("send", "ani@mail.com"), ("quit",),
], calls

# 11. port 465 memakai SMTP_SSL
calls.clear()
os.environ["SMTP_PORT"] = "465"
with mock.patch("smtplib.SMTP_SSL", FakeSMTP):
    pr.send_email(pr.build_message("ani@mail.com", "Ani", "654321"))
assert ("starttls",) not in calls and ("send", "ani@mail.com") in calls

# 12. kegagalan SMTP tidak melempar error ke pemanggil (background task)
class BrokenSMTP(FakeSMTP):
    def send_message(self, m):
        raise OSError("koneksi putus")


os.environ["SMTP_PORT"] = "587"
with mock.patch("smtplib.SMTP", BrokenSMTP):
    pr.deliver_code("ani@mail.com", "Ani", "123456")  # tidak boleh melempar

# 13. status konfigurasi
assert pr.smtp_configured()
del os.environ["SMTP_HOST"]
assert not pr.smtp_configured() and not pr.dev_log_enabled()
os.environ["DEV_PRINT_RESET_CODE"] = "true"
assert pr.dev_log_enabled()

print("SEMUA UJI RESET PASSWORD LOLOS")
