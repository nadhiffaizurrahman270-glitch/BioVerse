"""Mengisi kolom `penjelasan` (penjelasan jawaban) pada tabel questions.

Jalankan dari folder backend dengan venv aktif:

    python isi_penjelasan.py --daftar                 # lihat id & teks soal
    python isi_penjelasan.py penjelasan.json --coba   # cek saja, tanpa menyimpan
    python isi_penjelasan.py penjelasan.json          # simpan ke database

Isi penjelasan.json: daftar objek, dicocokkan lewat `id` atau teks `pertanyaan`:

    [
      {"id": 12, "penjelasan": "Mitosis menghasilkan dua sel anak identik."},
      {"pertanyaan": "Apa fungsi ribosom?", "penjelasan": "Ribosom tempat sintesis protein."}
    ]
"""
from __future__ import annotations

import json
import sys


def load_entries(path: str) -> list[dict]:
    with open(path, encoding="utf-8-sig") as f:
        data = json.load(f)
    if not isinstance(data, list):
        raise SystemExit("File JSON harus berisi daftar (list) objek.")
    return data


def plan(questions, entries):
    """Cocokkan entri ke soal. Mengembalikan (daftar (soal, teks), pesan_gagal)."""
    by_id = {q.id: q for q in questions}
    by_text = {(q.pertanyaan or "").strip().lower(): q for q in questions}
    todo, problems = [], []
    for i, entry in enumerate(entries, start=1):
        text = str(entry.get("penjelasan", "")).strip()
        if not text:
            problems.append(f"#{i}: 'penjelasan' kosong, dilewati.")
            continue
        question = None
        if entry.get("id") is not None:
            question = by_id.get(entry["id"])
        elif entry.get("pertanyaan"):
            question = by_text.get(str(entry["pertanyaan"]).strip().lower())
        if question is None:
            problems.append(f"#{i}: soal tidak ditemukan ({entry.get('id') or entry.get('pertanyaan')}).")
            continue
        todo.append((question, text))
    return todo, problems


def main(argv: list[str]) -> int:
    from sqlalchemy import text as sql

    import models
    from database import SessionLocal, engine

    # Pastikan kolomnya ada, walau server belum sempat di-restart.
    with engine.begin() as conn:
        conn.execute(sql("ALTER TABLE questions ADD COLUMN IF NOT EXISTS penjelasan TEXT"))

    db = SessionLocal()
    try:
        questions = db.query(models.Question).order_by(models.Question.id).all()

        if "--daftar" in argv:
            for q in questions:
                mark = "sudah" if q.penjelasan else "BELUM"
                print(f"[{q.id}] materi {q.materi_id} ({mark}) {q.pertanyaan}")
            return 0

        paths = [a for a in argv if not a.startswith("--")]
        if not paths:
            print(__doc__)
            return 1

        todo, problems = plan(questions, load_entries(paths[0]))
        for question, text in todo:
            print(f"[{question.id}] {question.pertanyaan[:60]}  ->  {text[:60]}")
            if "--coba" not in argv:
                question.penjelasan = text
        for message in problems:
            print("PERINGATAN", message)

        if "--coba" in argv:
            print(f"\nMode coba: {len(todo)} soal akan diisi, tidak ada yang disimpan.")
        else:
            db.commit()
            print(f"\nSelesai: {len(todo)} soal diisi.")
        return 0
    finally:
        db.close()


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
