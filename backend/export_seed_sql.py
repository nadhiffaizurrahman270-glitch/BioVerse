"""Membuat seed_materi.sql dari seed.py supaya isi keduanya tidak pernah beda.

    python export_seed_sql.py > seed_materi.sql
"""
import os

# Hanya membaca data seed; tidak perlu PostgreSQL menyala.
os.environ.setdefault("DATABASE_URL", "sqlite://")

from seed import INITIAL_MATERI  # noqa: E402


def q(value):
    return "NULL" if value is None else "'" + str(value).replace("'", "''") + "'"


print("""-- ============================================================
-- Seed materi BioVerse (dibuat otomatis dari seed.py)
-- pgAdmin 4: klik kanan database bioverse_db -> Query Tool ->
--            buka file ini -> F5.  Aman dijalankan berulang (idempotent).
-- Jalankan schema.sql lebih dulu jika database masih kosong.
-- ============================================================
""")
print("INSERT INTO public.materi (id, judul, deskripsi, kategori, level, konten, video_id)\nVALUES")
rows = []
for i, m in enumerate(INITIAL_MATERI, start=1):
    rows.append(
        f"({i}, {q(m['judul'])}, {q(m['deskripsi'])}, {q(m['kategori'])}, "
        f"{q(m['level'])},\n $md${m['konten']}$md$, {q(m['video_id'])})"
    )
print(",\n".join(rows))
print("""ON CONFLICT (id) DO UPDATE SET
    judul = EXCLUDED.judul, deskripsi = EXCLUDED.deskripsi,
    kategori = EXCLUDED.kategori, level = EXCLUDED.level,
    konten = EXCLUDED.konten, video_id = EXCLUDED.video_id;

-- Sinkronkan auto-increment agar POST /materi tidak bentrok dengan id manual.
SELECT setval(pg_get_serial_sequence('public.materi', 'id'),
              (SELECT MAX(id) FROM public.materi));""")
