## 🧬 BIOVERSE

BioVerse adalah platform pembelajaran biologi interaktif berbasis web dan mobile (Flutter) yang membantu siswa memahami konsep biologi secara visual, terstruktur, dan menyenangkan. Setiap topik disusun sebagai **jalur belajar bertahap** (materi → kuis), dilengkapi gamifikasi (XP, level, streak, pencapaian, papan peringkat), progres yang **tersinkron ke akun**, serta asisten belajar berbasis AI (**BioBot**).

---

## ✨ Fitur

### 📚 Belajar
- **Katalog materi dinamis**: 12 topik biologi (sel, genetika, ekologi, anatomi, mikrobiologi, imunologi, dll.) dengan pencarian materi.
- **Jalur belajar bertahap**: tiap topik dipecah menjadi maksimal 3 tahap. Urutannya *Materi → Kuis Tahap → Materi berikutnya*. Tahap berikutnya terbuka setelah kuis tahap sebelumnya lulus (nilai minimal **50%**).
- **Materi kaya**: teks Markdown, video YouTube pengantar, dan visual interaktif pada halaman detail materi.
- **Kuis yang lebih adil**: urutan pilihan jawaban **diacak** setiap kuis dimulai atau diulang. Soal bertipe "Semua benar" atau "A dan B" tidak diacak.
- **Penjelasan jawaban**: setelah menjawab, penjelasan tampil bila tersedia.
- **Tinjau jawaban salah**: layar hasil menyediakan halaman tinjau berisi jawabanmu, jawaban benar, dan penjelasannya.
- **Bookmark** materi dan **bagikan** materi ke aplikasi lain.

### 🔖 Lanjutkan Belajar
- **Penanda "lanjutkan membaca"**: progres scroll tiap materi tersimpan. Saat dibuka lagi, halaman melompat ke posisi terakhir, dengan pilihan **"Dari awal"**.
- **Continue Learning** di Beranda: daftar topik yang sudah dimulai tetapi belum tamat, yang terakhir dibuka di atas. Ketuk untuk langsung membuka materi terakhir.
- **Bar progres di kartu materi**: persentase dihitung dari langkah jalur belajar (materi dibaca dan kuis lulus), bukan hanya topik yang sudah tamat.
- **Buka lagi halaman terakhir** setelah refresh browser (tab, materi, tahap, atau kuis).

### 🎮 Gamifikasi
- **XP, level, dan streak harian** (1.000 XP per level).
- **Pencapaian (achievement)**.
- **Papan peringkat (leaderboard)** dengan filter *Semua waktu*, *Minggu ini*, dan *30 hari*.
- Grafik aktivitas belajar.

### ☁️ Progres Tersinkron
- Progres (materi dibaca, skor kuis, topik tuntas, XP) tersimpan di perangkat dan **disinkronkan ke akun** lewat `/api/v1/progress`, sehingga bisa dilanjutkan dari perangkat atau browser lain setelah login.
- Penggabungan data lokal dan server dilakukan otomatis (`progress_merge`).

### 🎨 Tampilan
- **Mode terang dan gelap** dengan tombol matahari/bulan di Beranda dan transisi yang halus. Aplikasi selalu dimulai dalam mode terang.
- **Ukuran huruf** 4 tingkat (Kecil, Normal, Besar, Sangat besar), digabung dengan pengaturan huruf sistem. Disimpan di perangkat.
- **Responsif**: bottom navigation di layar sempit, navigation rail di layar lebar. Hero Beranda versi ringkas untuk HP.
- Layar pembuka beranimasi dan halaman landing untuk tamu.

### 🔐 Akun
- Registrasi dan login email/password (JWT), **Login dengan Google**, dan **reset password**.
- Profil: avatar bawaan atau **foto sendiri** (pilih dan potong), serta edit nama.
- Mode tamu: materi dapat dibuka tanpa login (progres di perangkat saja).

### 🤖 BioBot
- Asisten belajar berbasis **Google Gemini** yang menjawab pertanyaan biologi dengan format Markdown.

---

## 🧭 Alur Belajar

```text
Beranda / Materi / Tersimpan
        │  ketuk kartu materi
        ▼
  Jalur Belajar (LearningPathPage)
        │
        ├─► Materi Tahap 1 ──► Kuis Tahap 1 ──(lulus ≥ 50%)──┐
        │                                                      │
        ├─► Materi Tahap 2 ──► Kuis Tahap 2 ──(lulus ≥ 50%)──┤
        │                                                      │
        └─► Materi Tahap 3 ──► Kuis Tahap 3 ──(lulus ≥ 50%)──┘
                                                               ▼
                               Topik tuntas  →  XP + skor masuk leaderboard
```

---

## 🏗️ System Architecture Overview
```text
BioVerse Ecosystem
├── Presentation Layer (Frontend — Flutter Web & Mobile)
│   ├── UI & Views (lib/views/)
│   │   ├── Landing & Authentication (HomePage, LoginPage, SignUpPage + Google OAuth)
│   │   ├── Student Workspace (DashboardPage, ExplorePage, ProgressPage, AccountPage, Leaderboard)
│   │   └── Learning Flow (LearningPathPage → StageReaderPage → StageQuizPage → QuizReviewPage)
│   ├── State Management (Provider / Controllers)
│   │   ├── TopicController, UserController (ChangeNotifier via Provider)
│   │   └── Controller lokal: Progress, PathProgress, Reading, Bookmark, LearningStats, Display
│   ├── Theme (lib/theme/) — mode terang/gelap dengan transisi halus
│   └── Network & Storage Services (lib/services/)
│       ├── AuthService (Dio) — register, login, Google, reset password
│       ├── ApiService, LeaderboardService, AiTutorService (http + Bearer JWT)
│       ├── ProgressSyncService + progress_merge (sinkron progres ke akun)
│       └── Local Storage (SharedPreferences: token, progres, XP, bookmark, tema, ukuran huruf)
│
├── Hosting Layer
│   └── Backend di home server — https://api.ancode.my.id (base URL dapat diganti lewat --dart-define)
│
└── Application & Data Layer (Backend — FastAPI Python)
    ├── API Gateway & Middleware (backend/main.py)
    │   ├── CORSMiddleware (ALLOWED_ORIGINS untuk Web & GitHub Pages)
    │   └── Security & Auth Guard (OAuth2PasswordBearer, JWT, Passlib PBKDF2 + verifikasi bcrypt lama)
    ├── REST API Endpoints (/api/v1)
    │   ├── /auth/*          ──► Register, Login (OAuth2 Form), Google ID Token, Reset password
    │   ├── /users/me        ──► Profil pengguna aktif & total XP
    │   ├── /materi/*        ──► Katalog materi, soal kuis, dan CRUD (admin)
    │   ├── /scores, /leaderboard ──► Pencatatan skor kuis & agregasi peringkat
    │   ├── /progress        ──► Sinkronisasi progres belajar per akun (GET / PUT)
    │   └── /ai/tutor        ──► Pemrosesan pertanyaan siswa ke BioBot
    └── External Integrations & Persistence
        ├── PostgreSQL (SQLAlchemy 2 ORM + psycopg 3)
        │   ├── Tabel `users`      (akun, kredensial terenkripsi, role)
        │   ├── Tabel `materi`     (konten, kategori, level, video, visual interaktif)
        │   ├── Tabel `questions`  (soal kuis per materi, kunci jawaban, penjelasan)
        │   └── Tabel `user_scores` (riwayat skor & XP, relasi one-to-many)
        └── Google Cloud & AI Services
            ├── Google Gemini API (BioBot Tutor)
            └── Google Identity Services (verifikasi token OAuth 2.0)
```

---

## 🛠️ Spesifikasi Teknis (Tech Stack)

### Frontend
| Teknologi | Penggunaan |
|---|---|
| Flutter | Framework (Web, Android, iOS) |
| provider | State management |
| dio | HTTP client untuk autentikasi (konfigurasi terpusat, penanganan error terstruktur) |
| http | HTTP client untuk data materi, soal, skor, AI Tutor, dan sinkronisasi progres |
| shared_preferences | Penyimpanan lokal (token, progres, tema, ukuran huruf) |
| google_sign_in (v7+) | Login dengan Google |
| flutter_markdown | Menampilkan materi dan jawaban BioBot |
| youtube_player_iframe | Video pembelajaran |
| fl_chart | Grafik aktivitas belajar |
| image_picker, crop_your_image, image | Foto profil: memilih, memotong, mengolah |
| share_plus, url_launcher | Berbagi materi dan membuka tautan |
| GitHub Actions + GitHub Pages | CI/CD dan deployment web |

### Backend
| Teknologi | Penggunaan |
|---|---|
| FastAPI (Python 3.10+) | Framework |
| Uvicorn | Server ASGI |
| SQLAlchemy 2 + PostgreSQL (psycopg 3) | ORM & Database |
| python-jose, passlib, bcrypt, python-multipart | Keamanan, JWT, dan form login |
| google-auth | Verifikasi Google ID Token |
| google-genai | Integrasi Gemini (BioBot) |

### CI/CD
| Workflow | Fungsi |
|---|---|
| `.github/workflows/deploy.yml` | Build Flutter Web dan deploy ke GitHub Pages (push ke `main`) |
| `.github/workflows/build-apk.yml` | Build APK release dan GitHub Release (push tag `v*` atau manual) |

---

## 🌐 Live Demo
**[Aplikasi](https://nadhiffaizurrahman270-glitch.github.io/BioVerse/)**
&nbsp; • &nbsp;
**[API Documentation (Swagger UI)](http://127.0.0.1:8000/docs#/)** (tersedia saat backend berjalan lokal)

---

## 📁 Struktur Project

```text
├── lib/                          # Kode sumber utama Flutter
│   ├── config/                   # Konfigurasi API Base URL (api_config.dart)
│   ├── controllers/              # State & penyimpanan lokal (Topic, User, Progress, PathProgress,
│   │                             #   Reading, Bookmark, LearningStats, Achievement, Display)
│   ├── models/                   # Model data (BiologyTopic, QuizQuestion, LearningPath, UserProfile, ...)
│   ├── services/                 # API, autentikasi, leaderboard, AI tutor, sinkronisasi progres
│   ├── screens/                  # AI Tutor (BioBot)
│   ├── theme/                    # Tema terang/gelap (bio_theme.dart)
│   ├── views/
│   │   ├── pages/                # Halaman (Dashboard, Explore, LearningPath, StageReader, StageQuiz, ...)
│   │   └── widgets/              # Widget bersama (ContinueLearning, CompactHero, DisplaySettings, ...)
│   └── main.dart                 # Entry point aplikasi Flutter
├── test/                         # Unit & widget test
├── web/                          # Konfigurasi Flutter Web & Google OAuth Client ID (index.html)
├── .github/workflows/            # CI/CD: deploy web dan build APK
└── backend/                      # Server Backend FastAPI
    ├── main.py                   # Endpoint API, CORS, JWT Auth, & BioBot (Gemini)
    ├── progress_api.py           # Endpoint sinkronisasi progres (/api/v1/progress)
    ├── progress_sync.py          # Logika penggabungan progres di sisi server
    ├── ranking.py                # Agregasi papan peringkat
    ├── database.py               # Koneksi engine & session PostgreSQL
    ├── db_init.py                # Pembuatan tabel & migrasi ringan saat startup
    ├── models.py                 # Tabel SQLAlchemy (User, Materi, Question, UserScore, ...)
    ├── schemas.py                # Validasi skema data Pydantic
    ├── seed.py, seed_materi.sql  # Data awal materi
    ├── .env.example              # Contoh konfigurasi environment
    └── requirements.txt          # Daftar dependensi Python
```

---

## 🔌 Daftar Endpoint API Utama

Semua endpoint berada di bawah prefix `/api/v1`.

| Method | Endpoint | Deskripsi | Autentikasi |
| :--- | :--- | :--- | :---: |
| `GET` | `/health` | Mengecek status server & koneksi PostgreSQL | Tidak |
| `POST` | `/auth/register` | Mendaftarkan akun baru | Tidak |
| `POST` | `/auth/login` | Login (OAuth2 Form) & menghasilkan JWT | Tidak |
| `POST` | `/auth/google` | Verifikasi Google ID Token & menghasilkan JWT | Tidak |
| `POST` | `/auth/reset-password` | Permintaan reset password | Tidak |
| `GET` | `/users/me` | Profil & total XP pengguna yang login | **Ya (Bearer)** |
| `PATCH` | `/users/me` | Memperbarui profil pengguna | **Ya (Bearer)** |
| `GET` | `/materi` | Seluruh daftar materi biologi | Tidak |
| `GET` | `/materi/{id}` | Detail materi berdasarkan ID | Tidak |
| `GET` | `/materi/{id}/questions` | Soal kuis untuk satu materi (termasuk `explanation` bila ada) | Tidak |
| `POST` `PUT` `DELETE` | `/materi`, `/materi/{id}` | Menambah, mengubah, menghapus materi | **Ya (Admin)** |
| `POST` | `/scores` | Menyimpan skor hasil kuis | **Ya (Bearer)** |
| `GET` | `/scores/me` | Riwayat skor pengguna | **Ya (Bearer)** |
| `GET` | `/leaderboard` | Peringkat berdasarkan total skor (`period`: `all`, `week`, `month`) | Tidak |
| `GET` `PUT` | `/progress` | Mengambil / menyimpan progres belajar akun | **Ya (Bearer)** |
| `POST` | `/ai/tutor` | Mengirim pertanyaan biologi ke BioBot (Gemini) | Tidak |

---

## 🚀 Panduan Menjalankan Proyek Secara Lokal

### 1. Menjalankan Backend (FastAPI)
```bash
# Masuk ke direktori backend
cd backend

# Buat dan aktifkan virtual environment
python -m venv venv
# Windows:
venv\Scripts\activate
# macOS/Linux:
source venv/bin/activate

# Install dependensi
pip install -r requirements.txt

# Salin contoh konfigurasi lalu isi nilainya
cp .env.example .env        # Windows: copy .env.example .env
```

Isi `backend/.env` (lihat `.env.example` untuk keterangan lengkap):

| Variabel | Keterangan |
|---|---|
| `DATABASE_URL` | URL PostgreSQL, atau pakai `DATABASE_HOST/PORT/NAME/USER/PASSWORD` |
| `SECRET_KEY` | Kunci penandatangan JWT. Buat dengan `python -c "import secrets; print(secrets.token_urlsafe(48))"` |
| `ACCESS_TOKEN_EXPIRE_MINUTES` | Masa berlaku token login (menit) |
| `ALLOWED_ORIGINS` | Origin frontend untuk CORS (localhost otomatis diizinkan) |
| `GOOGLE_CLIENT_ID` | Client ID Google OAuth (sama dengan yang di `web/index.html`) |
| `GEMINI_API_KEY` | API key Google Gemini untuk BioBot |
| `ADMIN_EMAILS` | (Opsional) email yang otomatis menjadi admin saat mendaftar |

```bash
# Jalankan server (tabel dibuat otomatis saat startup)
uvicorn main:app --host 0.0.0.0 --port 8000 --reload
```

> ⚠️ File `.env` berisi password database dan API key. Sudah masuk `.gitignore`, jangan pernah di-commit atau dibagikan.

### 2. Menjalankan Frontend (Flutter Web)
```bash
# Dari direktori root Flutter
flutter pub get

# Jalankan di Chrome pada port 8080 (sesuai Google OAuth Authorized Origin)
# dan arahkan ke backend lokal
flutter run -d chrome --web-port=8080 \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Tanpa `--dart-define`, aplikasi memakai base URL produksi yang diatur di `lib/config/api_config.dart`.

> 💡 **Data lokal di web tersimpan per alamat dan port.** Selalu jalankan di port yang sama (mis. `--web-port=8080`). Login akan memulihkan progres dari akun jika data lokal kosong.

### 3. Menjalankan Tes
```bash
flutter test
```
Tes backend ada di `backend/` (`test_progress_sync.py`, `test_ranking.py`, `smoke_test.py`).

---

## 📝 Mengisi Penjelasan Jawaban Kuis

Kolom `penjelasan` pada tabel `questions` bersifat opsional. Jika terisi, penjelasan tampil setelah soal dijawab dan pada halaman tinjau.

```bash
cd backend
python isi_penjelasan.py --daftar                  # lihat id & teks soal
python isi_penjelasan.py penjelasan.json --coba    # cek tanpa menyimpan
python isi_penjelasan.py penjelasan.json           # simpan ke database
```

Format `penjelasan.json`:
```json
[
  {"id": 1, "penjelasan": "Mitokondria adalah tempat respirasi seluler."},
  {"pertanyaan": "Teks soal persis", "penjelasan": "Penjelasan jawaban."}
]
```

---

## 🚢 Deployment

- **Web**: setiap push ke branch `main` memicu `deploy.yml`, yang membangun Flutter Web (`--base-href "/BioVerse/"`) dan menerbitkannya ke GitHub Pages.
- **Android**: push tag berawalan `v` (mis. `v1.0.0`) memicu `build-apk.yml`, yang membangun APK release dan melampirkannya pada GitHub Release. Workflow ini juga bisa dijalankan manual dari tab *Actions* (hasilnya berupa artifact tanpa Release).

---
