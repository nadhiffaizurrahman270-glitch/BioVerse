# BioVerse

Aplikasi belajar biologi interaktif (Flutter Web + Android/iOS) dengan backend FastAPI + PostgreSQL.

| Bagian | Teknologi | Folder |
|---|---|---|
| Frontend | Flutter (Dart ^3.13) | `lib/`, `web/` |
| API | Python FastAPI | `backend/` |
| Database | PostgreSQL (kelola via pgAdmin 4) | `backend/schema.sql`, `backend/seed_materi.sql` |

## Menjalankan lokal

### 1) Backend
Lihat `backend/README.md`. Ringkasnya:
```bash
cd backend
cp .env.example .env        # isi DATABASE_URL & SECRET_KEY
pip install -r requirements.txt
uvicorn main:app --reload --port 8000
python smoke_test.py        # uji otomatis
```

### 2) Flutter
```bash
flutter pub get
# Web, terhubung ke backend lokal:
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
# Android emulator (localhost = 10.0.2.2):
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1
```
Tanpa `--dart-define`, aplikasi memakai API produksi di `lib/config/api_config.dart`.

> Folder `android/` dan `ios/` tidak ada di repo ini. Untuk menjalankan di HP/emulator:
> `flutter create . --platforms=android,ios` (tidak menimpa `lib/`), lalu jalankan seperti di atas.

## Deploy web (GitHub Pages)
Push ke `main` -> workflow `.github/workflows/deploy.yml` membangun dan men-deploy ke
`https://<user>.github.io/BioVerse/`.
- Isi variabel repo `API_BASE_URL` (Settings > Secrets and variables > Actions > Variables).
- Tambahkan origin GitHub Pages ke `ALLOWED_ORIGINS` di `.env` backend.
- Login Google: tambahkan origin yang sama ke *Authorized JavaScript origins* di Google Cloud Console,
  dan isi `GOOGLE_CLIENT_ID` di backend.

## Navigasi aplikasi
Setelah login: **Beranda - Materi - AI Tutor - Progres - Profil**.
HP (lebar < 700 px) memakai bottom navigation bar; layar lebar memakai navigation rail di kiri.
