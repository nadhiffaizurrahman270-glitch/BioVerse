"""Uji cepat API yang sedang berjalan (butuh server + PostgreSQL menyala).

    python smoke_test.py                       # default http://127.0.0.1:8000
    python smoke_test.py https://api.domainmu/api/v1
"""
import sys
import time

import requests

BASE = (sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8000").rstrip("/")
if not BASE.endswith("/api/v1"):
    BASE += "/api/v1"

ok = True


def check(name, cond, extra=""):
    global ok
    ok &= bool(cond)
    print(("PASS " if cond else "FAIL ") + name + (f"  -> {extra}" if extra and not cond else ""))


r = requests.get(f"{BASE}/health", timeout=15)
check("health 200", r.status_code == 200, r.text)

r = requests.get(f"{BASE}/materi", timeout=15)
check("materi list", r.status_code == 200 and isinstance(r.json(), list) and r.json(), r.text[:200])

email = f"smoke{int(time.time())}@example.com"
r = requests.post(f"{BASE}/auth/register", json={"nama": "Smoke Test", "email": email, "password": "rahasia123"}, timeout=15)
check("register 201", r.status_code == 201, r.text)

r = requests.post(f"{BASE}/auth/login", data={"username": email, "password": "rahasia123"}, timeout=15)
check("login 200", r.status_code == 200, r.text)
token = r.json().get("access_token", "") if r.ok else ""
h = {"Authorization": f"Bearer {token}"}

r = requests.post(f"{BASE}/auth/login", data={"username": email, "password": "salah"}, timeout=15)
check("login salah -> 401", r.status_code == 401, r.text)

r = requests.get(f"{BASE}/users/me", headers=h, timeout=15)
check("users/me", r.status_code == 200 and r.json().get("email") == email, r.text)

r = requests.patch(f"{BASE}/users/me", json={"nama": "Nama Baru", "avatar_index": 3}, headers=h, timeout=15)
check("patch profil", r.status_code == 200 and r.json().get("avatar_index") == 3, r.text)

r = requests.post(f"{BASE}/scores", json={"skor": 75, "kategori_quiz": "DNA & Genetics"}, headers=h, timeout=15)
check("submit skor", r.status_code == 201, r.text)

r = requests.get(f"{BASE}/leaderboard", timeout=15)
check("leaderboard tanpa email", r.status_code == 200 and all("email" not in x for x in r.json()), r.text[:200])

r = requests.post(f"{BASE}/materi", json={"judul": "x", "konten": "y"}, headers=h, timeout=15)
check("POST materi oleh siswa -> 403", r.status_code == 403, r.text)

r = requests.post(f"{BASE}/ai/tutor", json={"pertanyaan": "Apa itu DNA?"}, timeout=60)
check("ai/tutor 200", r.status_code == 200, r.text)
print("     status BioBot:", r.json().get("status") if r.ok else "-")

print("\nSEMUA LOLOS" if ok else "\nADA YANG GAGAL")
sys.exit(0 if ok else 1)
