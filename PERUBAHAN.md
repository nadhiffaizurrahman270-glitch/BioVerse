# Update 2 - UI/UX, animasi, logo, keyboard

## Landing page (Android-first)
- Header berubah menjadi **bar pencarian materi** saat halaman di-scroll (logo di kiri, tombol akun di kanan); di atas halaman tampil logo + tombol Sign in.
- Hero ringkas dengan kolom pencarian; **Start Learning meluncur halus ke bagian Materi** (juga memfokuskan pencarian bila lewat kolom cari).
- **Daftar materi dipadatkan**: satu baris per materi (ikon, judul, deskripsi 1 baris, kategori/level), bukan kartu besar berkolom. Dashboard & tab Materi ikut diperkecil. Di layar lebar (>=900px) 2 kolom.
- Fitur ringkas bisa digeser horizontal, banner BioBot, kartu akun gratis, footer ringkas.

## Ikon materi
- Setiap materi kini mendapat **ikon + warna berbeda** (dari kata kunci judul/kategori: DNA, sel, virus, ekosistem, tumbuhan, dst.; bila bentrok dipilih ikon cadangan). Dipakai di landing, dashboard, tab Materi, dan detail materi.

## Logo & loading
- Logo BioVerse dari file Anda dipakai di seluruh aplikasi (header, dashboard, side rail, login, sign up, tentang) + **favicon & ikon PWA** web.
- **Splash screen beranimasi** (logo membesar elastis, cincin gelombang, gelembung, judul, bar loading) sebelum landing/aplikasi; ketuk untuk melewati.
- **BioLoader**: loading kecil berupa logo yang "bernapas" dengan cincin hijau berputar, menggantikan spinner bawaan di halaman penuh.

## Animasi
- `Reveal` (muncul halus saat scroll), `ParallaxBox` (dekorasi hero bergeser berbeda dari konten), `Pressable` (naik/membesar saat hover, menciut saat ditekan) pada tombol & kartu materi.
- `SmoothScroll` (gaya Lenis) menghaluskan roda mouse/trackpad di web; scroll memantul lembut di semua platform; transisi antar tab (fade + geser) dan antar halaman.
- Catatan: ini implementasi Flutter native; GSAP/Lenis (JavaScript) tidak bisa dipakai langsung di Flutter, jadi efeknya ditiru dengan widget Flutter.

## Keyboard (Android)
- **BioBot**: kolom chat memakai `readOnly` (bukan `enabled:false`) + FocusNode, sehingga keyboard **tidak menutup** setelah mengirim; tombol keyboard menjadi "Kirim".
- **Login/Sign up**: field email memakai **keyboard email** (ada @ dan .com), autofill email, tombol Next/Done berurutan; nama otomatis huruf kapital; konfirmasi password bisa submit dari keyboard.
- **Pencarian** (landing, Materi, Progres, Bookmark): keyboard teks dengan tombol "Cari".
- Bottom navigation disembunyikan saat keyboard terbuka agar tidak menutupi kolom input.

# Daftar perbaikan

## Backend (FastAPI / PostgreSQL)
- **Crash saat start:** seeding database tidak lagi dijalankan saat `import`; kini lewat `lifespan` + inisialisasi lazy, server tetap hidup bila PostgreSQL belum menyala (`/health` -> 503).
- **Tabel `materi` dari `seed_materi.sql` lama tidak cocok dengan model** (tanpa `created_at`, `id` tanpa auto-increment) sehingga `GET/POST /materi` gagal. Ditambah migrasi otomatis idempotent + `seed_materi.sql`/`schema.sql` baru untuk pgAdmin.
- Password database **hardcoded** di `database.py` dihapus. Mendukung `DATABASE_URL` atau variabel terpisah; driver psycopg 3.
- Schema/model sinkron (`UserScore.kategori_quiz`, `User.avatar_index`); Pydantic v2 (`model_dump`, `ConfigDict`).
- Model Gemini default `gemini-3.8-flash` **tidak ada** -> diganti `gemini-3.5-flash-lite` (bisa diubah via `GEMINI_MODEL`); variabel `GEMINI_API_KEY`/`GOOGLE_API_KEY` sama-sama dibaca.
- Keamanan: `POST /materi` hanya admin (+PUT/DELETE); `/scores` memakai user dari token (bukan dari body); `/leaderboard` tidak lagi membocorkan email; rate limit login/AI; email case-insensitive; CORS dari `ALLOWED_ORIGINS`; `SECRET_KEY` tanpa default publik; bcrypt lama tetap bisa diverifikasi tanpa bentrok passlib.
- Endpoint baru: `GET/PATCH /users/me` (nama, avatar, XP), `GET /scores/me`, `/auth/reset-password` (501 jujur).
- README: perintah benar `uvicorn main:app` (bukan `app.main:app`).

## Flutter
- **Class kembar & circular import:** `BookmarkPage` ada di `controllers/bookmark_controller.dart` DAN `views/pages/bookmark_page.dart`. Controller kini murni logika (dan tersimpan di perangkat).
- **Token tidak cocok:** `main.dart` membaca `access_token`, `AuthService` menyimpan `jwt_token`. Disatukan + cek kedaluwarsa token; sesi habis -> kembali ke login.
- **Dashboard refetch API tiap hover** (`FutureBuilder` dibuat ulang di `build` + delay buatan 1,5 dtk) -> data hanya dari `Provider`, state hover dipisah.
- Profil & nama masih **data palsu** ("Siswa BioVerse", "Explorer") -> kini data asli dari server, edit tersimpan ke PostgreSQL.
- Logout tidak lagi menjadikan `LoginPage` sebagai root (tombol back -> layar kosong).
- `MateriScreen` (tap tidak melakukan apa-apa), `GeminiChatScreen`/`gemini_service` (API key di sisi klien), `LearningChart` (data palsu), file Google button duplikat dihapus; dependensi tak terpakai dibuang (`google_generative_ai`, `flutter_dotenv`, `lottie`, `fl_chart`, dll).
- Aset: nama file tanpa spasi; foto tim dikompres (mis. 2,7 MB -> 1 MB).
- `CellBackground` ditulis ulang dengan satu `CustomPainter` (sebelumnya 18 widget blur dibangun ulang tiap frame).
- `test/widget_test.dart` (template counter yang pasti gagal) diganti test model.
- Web: judul/manifest BioVerse, splash, viewport meta, `404.html` + `.nojekyll` pada deploy.

## UI mobile
- **Bottom navigation bar** (Beranda, Materi, AI Tutor, Progres, Profil) di HP; navigation rail di layar lebar; tombol back Android kembali ke Beranda dulu.
- Dashboard, Explore, Progres, Bookmark, Login, Sign up, About, landing: padding/grid/ukuran font responsif, tanpa overflow pada lebar ~360 px; dropdown profil 500 px yang keluar layar diganti tab Profil.
- Pull-to-refresh, status error + tombol "Coba lagi", pencarian di tab Materi.

## Belum dikerjakan / perlu Anda ketahui
- Saya **tidak bisa menjalankan Flutter/FastAPI di lingkungan ini** (tanpa SDK & internet). Kode dicek statis (kurung, import, simbol) dan lapisan database diuji dengan SQLite; jalankan `flutter pub get && flutter analyze`, lalu `python smoke_test.py`.
- Reset password lewat email belum ada (butuh SMTP + layar konfirmasi).
- Progres/XP/bookmark masih per-perangkat (hanya skor kuis yang dikirim ke server).
- **Rotasi rahasia:** `backend/.env` Anda (password DB `postgres`, API key, SECRET_KEY) ikut ter-zip. Saya tidak menyertakannya; bila pernah dibagikan, ganti semuanya dan pakai role DB khusus.
