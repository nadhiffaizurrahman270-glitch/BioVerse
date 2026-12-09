# BioVerse API (FastAPI + PostgreSQL)

## 1. Siapkan database di pgAdmin 4
1. Buat database `bioverse_db` (klik kanan *Databases* -> *Create*).
2. (Opsional) Query Tool -> buka `schema.sql` -> F5, lalu `seed_materi.sql` -> F5.
   Langkah ini opsional: FastAPI membuat tabel, menambah kolom yang kurang, dan
   mengisi 4 materi awal sendiri saat start.

## 2. Konfigurasi
```bash
cp .env.example .env      # Windows: copy .env.example .env
```
Isi minimal `DATABASE_URL` (atau `DATABASE_HOST/NAME/USER/PASSWORD`) dan `SECRET_KEY`.
Jangan pernah meng-commit `.env`.

## 3. Jalankan
```bash
python -m venv .venv
.venv\Scripts\activate          # Windows   |  source .venv/bin/activate (Linux/macOS)
pip install -r requirements.txt
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```
Buka http://127.0.0.1:8000/docs. Uji otomatis: `python smoke_test.py`.

> Perintahnya `main:app` (bukan `app.main:app`): `main.py` ada langsung di folder `backend/`.

## Endpoint (prefix `/api/v1`)
| Method | Path | Auth | Keterangan |
|---|---|---|---|
| GET | `/health` | - | 200 bila DB terhubung, 503 bila tidak |
| POST | `/auth/register` | - | `{nama,email,password}` |
| POST | `/auth/login` | - | form `username`(=email) + `password` |
| POST | `/auth/google` | - | `{id_token}` |
| POST | `/auth/reset-password` | - | 501 (belum ada layanan email) |
| GET/PATCH | `/users/me` | Bearer | profil, XP, `avatar_index` |
| GET | `/materi`, `/materi/{id}` | - | |
| POST/PUT/DELETE | `/materi[/{id}]` | admin | |
| POST | `/scores` | Bearer | `{skor,kategori_quiz}` untuk user yang login |
| GET | `/scores/me` | Bearer | |
| GET | `/leaderboard` | - | tanpa email |
| POST | `/ai/tutor` | - | BioBot (dibatasi 20 req/menit/IP) |

## Menjadikan akun admin
```sql
UPDATE public.users SET role = 'admin' WHERE email = 'email@kamu.com';
```
atau isi `ADMIN_EMAILS` di `.env` sebelum akun tersebut mendaftar.

## Catatan keamanan
- Pakai role PostgreSQL khusus (`bioverse_api`), bukan `postgres` (lihat `schema.sql`).
- Isi `SECRET_KEY` acak panjang; tanpa itu token hanya berlaku sampai server restart.
- Jika `.env` pernah ter-upload/dibagikan, **ganti** semua API key dan password di dalamnya.
