-- ============================================================
-- Skema database BioVerse (PostgreSQL) - untuk pgAdmin 4
--
-- 1. Buat database:  CREATE DATABASE bioverse_db;
-- 2. (Disarankan) role khusus API, JANGAN pakai superuser postgres:
--      CREATE ROLE bioverse_api LOGIN PASSWORD 'GANTI_PASSWORD';
--      GRANT CONNECT ON DATABASE bioverse_db TO bioverse_api;
--    lalu setelah skema dibuat, jalankan bagian GRANT di paling bawah.
-- 3. Klik kanan bioverse_db -> Query Tool -> buka file ini -> F5.
--
-- Skrip ini idempotent. FastAPI juga membuat/memigrasi tabel otomatis saat
-- start, jadi file ini opsional - berguna bila ingin membuat skema manual.
-- ============================================================

CREATE TABLE IF NOT EXISTS public.users (
    id              SERIAL PRIMARY KEY,
    nama            VARCHAR NOT NULL,
    email           VARCHAR NOT NULL UNIQUE,
    hashed_password VARCHAR NOT NULL,
    role            VARCHAR NOT NULL DEFAULT 'student',
    is_active       BOOLEAN NOT NULL DEFAULT TRUE,
    avatar_index    INTEGER NOT NULL DEFAULT 0,
    created_at      TIMESTAMP DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_users_email ON public.users (email);

CREATE TABLE IF NOT EXISTS public.materi (
    id         SERIAL PRIMARY KEY,
    judul      VARCHAR(150) NOT NULL,
    kategori   VARCHAR(50)  DEFAULT 'General',
    level      VARCHAR(50)  DEFAULT 'Beginner',
    deskripsi  TEXT,
    konten     TEXT NOT NULL,
    video_id   VARCHAR(100),
    created_at TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS public.user_scores (
    id            SERIAL PRIMARY KEY,
    user_id       INTEGER NOT NULL REFERENCES public.users (id) ON DELETE CASCADE,
    kategori_quiz VARCHAR(100),
    skor          INTEGER NOT NULL,
    created_at    TIMESTAMP DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS ix_user_scores_user_id ON public.user_scores (user_id);

-- Upgrade dari skema lama (aman jika kolom sudah ada)
ALTER TABLE public.users       ADD COLUMN IF NOT EXISTS avatar_index INTEGER NOT NULL DEFAULT 0;
ALTER TABLE public.user_scores ADD COLUMN IF NOT EXISTS kategori_quiz VARCHAR(100);
ALTER TABLE public.materi      ADD COLUMN IF NOT EXISTS created_at TIMESTAMP DEFAULT NOW();

-- Menjadikan seseorang admin (boleh tambah/ubah/hapus materi lewat API):
-- UPDATE public.users SET role = 'admin' WHERE email = 'email@kamu.com';

-- Hak akses role API (jalankan setelah tabel ada)
-- GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO bioverse_api;
-- GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO bioverse_api;
