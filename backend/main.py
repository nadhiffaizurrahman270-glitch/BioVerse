"""BioVerse API (FastAPI + PostgreSQL).

Jalankan dari folder backend/:

    uvicorn main:app --host 0.0.0.0 --port 8000 --reload

Dokumentasi interaktif: http://127.0.0.1:8000/docs
"""
import logging
import os
import secrets
import threading
import time
from collections import defaultdict, deque
from contextlib import asynccontextmanager
from datetime import datetime, timedelta, timezone
from typing import Deque, Dict, List, Optional

from dotenv import load_dotenv
from fastapi import Depends, FastAPI, HTTPException, Query, Request, status
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse
from fastapi.security import OAuth2PasswordBearer, OAuth2PasswordRequestForm
from jose import JWTError, jwt
from passlib.context import CryptContext
from sqlalchemy import func, text
from sqlalchemy.exc import IntegrityError, SQLAlchemyError
from sqlalchemy.orm import Session
import progress_api
import models
import schemas
from database import engine, get_db
from db_init import init_db
import password_reset_api

load_dotenv()
logging.basicConfig(level=os.getenv("LOG_LEVEL", "INFO"))
logger = logging.getLogger("bioverse.backend")

APP_VERSION = "1.1.0"


# ==========================================
# KONFIGURASI (semua dari environment / .env)
# ==========================================
def _csv_env(name: str) -> List[str]:
    return [item.strip() for item in os.getenv(name, "").split(",") if item.strip()]


_WEAK_SECRETS = {"", "rahasia_bioverse_super_aman", "GANTI_DENGAN_KUNCI_ACAK_PANJANG"}
SECRET_KEY = os.getenv("SECRET_KEY", "").strip()
if SECRET_KEY in _WEAK_SECRETS:
    # Kunci acak per-proses: aman, tetapi semua token tidak valid setelah
    # server restart. Set SECRET_KEY di .env untuk produksi.
    SECRET_KEY = secrets.token_urlsafe(48)
    logger.warning(
        "SECRET_KEY belum diisi / masih nilai contoh. Memakai kunci acak "
        "sementara; pengguna harus login ulang setiap server restart."
    )

ALGORITHM = "HS256"
# Default 7 hari supaya pengguna aplikasi mobile tidak dipaksa login tiap jam.
ACCESS_TOKEN_EXPIRE_MINUTES = int(os.getenv("ACCESS_TOKEN_EXPIRE_MINUTES", "10080"))
ADMIN_EMAILS = {e.lower() for e in _csv_env("ADMIN_EMAILS")}
ALLOWED_ORIGINS = _csv_env("ALLOWED_ORIGINS")
GEMINI_MODEL = os.getenv("GEMINI_MODEL", "gemini-3.5-flash-lite").strip()


# ==========================================
# DATABASE: siap secara lazy, server tetap hidup walau DB belum menyala
# ==========================================
_db_ready = False
_db_lock = threading.Lock()


def ensure_database() -> bool:
    """Membuat tabel + migrasi + seed sekali saja. True jika DB siap."""
    global _db_ready
    if _db_ready:
        return True
    with _db_lock:
        if _db_ready:
            return True
        try:
            init_db()
            _db_ready = True
        except Exception:  # noqa: BLE001 - dilaporkan lewat /health
            logger.exception("Inisialisasi database gagal")
    return _db_ready


def get_session():
    if not ensure_database():
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Database belum siap. Coba lagi sebentar lagi.",
        )
    yield from get_db()


@asynccontextmanager
async def lifespan(_: FastAPI):
    ensure_database()
    yield


app = FastAPI(
    title="BioVerse API",
    version=APP_VERSION,
    description="Backend BioVerse: PostgreSQL, Auth JWT, Google Login, dan BioBot AI Tutor.",
    lifespan=lifespan,
)

# CORS: frontend GitHub Pages + localhost (port bebas saat `flutter run -d chrome`).
# Memakai Bearer token (bukan cookie) sehingga allow_credentials tidak perlu.
if ALLOWED_ORIGINS and "*" not in ALLOWED_ORIGINS:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=ALLOWED_ORIGINS,
        allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )
else:
    if not ALLOWED_ORIGINS:
        logger.warning("ALLOWED_ORIGINS kosong: CORS dibuka untuk semua origin.")
    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_credentials=False,
        allow_methods=["*"],
        allow_headers=["*"],
    )


@app.exception_handler(SQLAlchemyError)
async def _database_error_handler(_: Request, exc: SQLAlchemyError):
    logger.error("Database error: %s", exc)
    return JSONResponse(
        status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
        content={"detail": "Terjadi gangguan pada database. Coba lagi nanti."},
    )


# ==========================================
# RATE LIMIT SEDERHANA (in-memory, per IP)
# ==========================================
class RateLimiter:
    def __init__(self, limit: int, window_seconds: float) -> None:
        self.limit = limit
        self.window = window_seconds
        self._hits: Dict[str, Deque[float]] = defaultdict(deque)
        self._lock = threading.Lock()

    def allow(self, key: str) -> bool:
        now = time.monotonic()
        with self._lock:
            hits = self._hits[key]
            while hits and now - hits[0] > self.window:
                hits.popleft()
            if len(hits) >= self.limit:
                return False
            hits.append(now)

            if len(self._hits) > 5000:  # buang IP lama agar memori tidak membengkak
                for stale in [k for k, v in self._hits.items() if not v]:
                    self._hits.pop(stale, None)
            return True


auth_limiter = RateLimiter(limit=15, window_seconds=60)
ai_limiter = RateLimiter(limit=20, window_seconds=60)


def _client_ip(request: Request) -> str:
    # Di belakang Cloudflare Tunnel / reverse proxy, IP asli ada di header.
    forwarded = request.headers.get("cf-connecting-ip") or request.headers.get(
        "x-forwarded-for", ""
    )
    if forwarded:
        return forwarded.split(",")[0].strip()
    return request.client.host if request.client else "unknown"


def _enforce_rate_limit(limiter: RateLimiter, request: Request) -> None:
    if not limiter.allow(_client_ip(request)):
        raise HTTPException(
            status_code=status.HTTP_429_TOO_MANY_REQUESTS,
            detail="Terlalu banyak permintaan. Coba lagi sebentar lagi.",
        )


# ==========================================
# KEAMANAN: password & JWT
# ==========================================
# Hash baru memakai PBKDF2-SHA256. Hash bcrypt lama ($2b$...) tetap bisa
# diverifikasi lewat library `bcrypt` langsung (tanpa passlib, yang bentrok
# dengan bcrypt >= 4.1).
_pwd_context = CryptContext(schemes=["pbkdf2_sha256"], deprecated="auto")
_BCRYPT_PREFIXES = ("$2a$", "$2b$", "$2y$")


def get_password_hash(password: str) -> str:
    return _pwd_context.hash(password)


def verify_password(plain_password: str, hashed_password: str) -> bool:
    if not hashed_password:
        return False
    try:
        if hashed_password.startswith(_BCRYPT_PREFIXES):
            import bcrypt

            return bcrypt.checkpw(
                plain_password.encode("utf-8")[:72], hashed_password.encode("utf-8")
            )
        return _pwd_context.verify(plain_password, hashed_password)
    except Exception:  # noqa: BLE001 - hash rusak = password salah
        return False


def create_access_token(subject: str, expires_delta: Optional[timedelta] = None) -> str:
    expire = datetime.now(timezone.utc) + (
        expires_delta or timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)
    )
    return jwt.encode({"sub": subject, "exp": expire}, SECRET_KEY, algorithm=ALGORITHM)


oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/login")


def _find_user_by_email(db: Session, email: str) -> Optional[models.User]:
    return (
        db.query(models.User)
        .filter(func.lower(models.User.email) == email.strip().lower())
        .first()
    )


def get_current_user(
    token: str = Depends(oauth2_scheme), db: Session = Depends(get_session)
) -> models.User:
    credentials_exception = HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Token tidak valid atau telah kadaluwarsa",
        headers={"WWW-Authenticate": "Bearer"},
    )
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        email = payload.get("sub")
        if not email:
            raise credentials_exception
    except JWTError:
        raise credentials_exception

    user = _find_user_by_email(db, email)
    if user is None or not user.is_active:
        raise credentials_exception
    return user


def require_admin(user: models.User = Depends(get_current_user)) -> models.User:
    if user.role != "admin":
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Hanya admin yang boleh melakukan ini.",
        )
    return user


def _token_response(user: models.User) -> dict:
    return {"access_token": create_access_token(user.email), "token_type": "bearer"}


def _role_for(email: str) -> str:
    return "admin" if email.lower() in ADMIN_EMAILS else "student"


def _total_xp(db: Session, user_id: int) -> int:
    total = (
        db.query(func.coalesce(func.sum(models.UserScore.skor), 0))
        .filter(models.UserScore.user_id == user_id)
        .scalar()
    )
    return int(total or 0)


def _user_me(db: Session, user: models.User) -> schemas.UserMe:
    avatar = int(user.avatar_index or 0)
    return schemas.UserMe(
        id=user.id,
        nama=user.nama,
        name=user.nama,
        username=user.nama,
        email=user.email,
        role=user.role,
        xp=_total_xp(db, user.id),
        avatar_index=avatar,
        avatarIndex=avatar,
    )


# ==========================================
# ROOT & HEALTH
# ==========================================
@app.get("/", include_in_schema=False)
def root():
    return {"name": "BioVerse API", "version": APP_VERSION, "docs": "/docs"}


@app.get("/api/v1/health", tags=["health"])
def health_check():
    try:
        if not ensure_database():
            raise RuntimeError("inisialisasi database gagal")
        with engine.connect() as conn:
            conn.execute(text("SELECT 1"))
        return {
            "status": "ok",
            "version": APP_VERSION,
            "database": f"terhubung ({engine.dialect.name})",
        }
    except Exception as exc:  # noqa: BLE001
        logger.error("Health check gagal: %s", exc)
        return JSONResponse(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            content={
                "status": "error",
                "version": APP_VERSION,
                "database": f"tidak terhubung ({type(exc).__name__})",
            },
        )


# ==========================================
# AUTH
# ==========================================
@app.post(
    "/api/v1/auth/register",
    response_model=schemas.UserOut,
    status_code=status.HTTP_201_CREATED,
    tags=["auth"],
)
def register_user(
    user: schemas.UserCreate, request: Request, db: Session = Depends(get_session)
):
    _enforce_rate_limit(auth_limiter, request)

    email = str(user.email).strip().lower()
    if _find_user_by_email(db, email):
        raise HTTPException(status_code=400, detail="Email sudah terdaftar")

    new_user = models.User(
        nama=user.nama,
        email=email,
        hashed_password=get_password_hash(user.password),
        role=_role_for(email),
    )
    db.add(new_user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=400, detail="Email sudah terdaftar")
    db.refresh(new_user)
    return new_user


@app.post("/api/v1/auth/login", response_model=schemas.Token, tags=["auth"])
def login_user(
    request: Request,
    form_data: OAuth2PasswordRequestForm = Depends(),
    db: Session = Depends(get_session),
):
    _enforce_rate_limit(auth_limiter, request)

    user = _find_user_by_email(db, form_data.username)
    if not user or not verify_password(form_data.password, user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Email atau password salah",
            headers={"WWW-Authenticate": "Bearer"},
        )
    if not user.is_active:
        raise HTTPException(status_code=403, detail="Akun dinonaktifkan")
    return _token_response(user)


def _google_client_ids() -> List[str]:
    """Client ID OAuth Google yang sah (boleh lebih dari satu, pisah koma)."""
    raw = os.getenv("GOOGLE_CLIENT_ID") or os.getenv("GOOGLE_OAUTH_CLIENT_ID") or ""
    return [c.strip() for c in raw.split(",") if c.strip()]


@app.post("/api/v1/auth/google", response_model=schemas.Token, tags=["auth"])
def google_login(
    req: schemas.GoogleLoginRequest,
    request: Request,
    db: Session = Depends(get_session),
):
    _enforce_rate_limit(auth_limiter, request)

    client_ids = _google_client_ids()
    if not client_ids:
        logger.error("GOOGLE_CLIENT_ID belum diisi di .env backend")
        raise HTTPException(
            status_code=503, detail="Login Google belum dikonfigurasi di server."
        )

    try:
        from google.auth.transport import requests as google_requests
        from google.oauth2 import id_token

        # audience diverifikasi terhadap Client ID BioVerse, sehingga token
        # Google milik aplikasi lain ditolak.
        idinfo = id_token.verify_oauth2_token(
            req.id_token, google_requests.Request(), audience=client_ids
        )
    except ImportError:
        logger.exception("Paket google-auth belum terpasang")
        raise HTTPException(status_code=503, detail="Login Google belum tersedia.")
    except Exception:  # noqa: BLE001 - ValueError, GoogleAuthError, TransportError
        raise HTTPException(
            status_code=401, detail="Token Google tidak valid atau kadaluwarsa"
        )

    email = (idinfo.get("email") or "").strip().lower()
    if not email:
        raise HTTPException(status_code=400, detail="Email tidak ditemukan dari akun Google")
    if not idinfo.get("email_verified", False):
        raise HTTPException(status_code=401, detail="Email Google belum terverifikasi")

    user = _find_user_by_email(db, email)
    if not user:
        user = models.User(
            nama=idinfo.get("name") or email.split("@")[0],
            email=email,
            # Akun Google tidak memakai password; isi acak agar tidak bisa ditebak.
            hashed_password=get_password_hash(secrets.token_hex(16)),
            role=_role_for(email),
        )
        db.add(user)
        try:
            db.commit()
        except IntegrityError:
            db.rollback()
            user = _find_user_by_email(db, email)
            if user is None:
                raise HTTPException(status_code=500, detail="Gagal membuat akun")
        else:
            db.refresh(user)

    if not user.is_active:
        raise HTTPException(status_code=403, detail="Akun dinonaktifkan")
    return _token_response(user)

# ==========================================
# PROFIL PENGGUNA
# ==========================================
@app.get("/api/v1/users/me", response_model=schemas.UserMe, tags=["users"])
def read_users_me(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_session),
):
    return _user_me(db, current_user)


@app.patch("/api/v1/users/me", response_model=schemas.UserMe, tags=["users"])
def update_users_me(
    payload: schemas.UserUpdate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_session),
):
    changes = payload.model_dump(exclude_unset=True, exclude_none=True)
    for field, value in changes.items():
        setattr(current_user, field, value)
    db.commit()
    db.refresh(current_user)
    return _user_me(db, current_user)


# ==========================================
# MATERI
# ==========================================
@app.get("/api/v1/materi", response_model=List[schemas.MateriResponse], tags=["materi"])
def get_all_materi(db: Session = Depends(get_session)):
    return db.query(models.Materi).order_by(models.Materi.id.asc()).all()


@app.get(
    "/api/v1/materi/{materi_id}", response_model=schemas.MateriResponse, tags=["materi"]
)
def get_materi_by_id(materi_id: int, db: Session = Depends(get_session)):
    materi = db.query(models.Materi).filter(models.Materi.id == materi_id).first()
    if not materi:
        raise HTTPException(status_code=404, detail="Materi tidak ditemukan")
    return materi


@app.post(
    "/api/v1/materi",
    response_model=schemas.MateriResponse,
    status_code=status.HTTP_201_CREATED,
    tags=["materi"],
)
def create_materi(
    materi: schemas.MateriCreate,
    db: Session = Depends(get_session),
    _admin: models.User = Depends(require_admin),
):
    db_materi = models.Materi(**materi.model_dump())
    db.add(db_materi)
    db.commit()
    db.refresh(db_materi)
    return db_materi


@app.put(
    "/api/v1/materi/{materi_id}", response_model=schemas.MateriResponse, tags=["materi"]
)
def update_materi(
    materi_id: int,
    payload: schemas.MateriUpdate,
    db: Session = Depends(get_session),
    _admin: models.User = Depends(require_admin),
):
    materi = db.query(models.Materi).filter(models.Materi.id == materi_id).first()
    if not materi:
        raise HTTPException(status_code=404, detail="Materi tidak ditemukan")
    for field, value in payload.model_dump(exclude_unset=True).items():
        setattr(materi, field, value)
    db.commit()
    db.refresh(materi)
    return materi


@app.delete(
    "/api/v1/materi/{materi_id}",
    status_code=status.HTTP_204_NO_CONTENT,
    tags=["materi"],
)
def delete_materi(
    materi_id: int,
    db: Session = Depends(get_session),
    _admin: models.User = Depends(require_admin),
):
    materi = db.query(models.Materi).filter(models.Materi.id == materi_id).first()
    if not materi:
        raise HTTPException(status_code=404, detail="Materi tidak ditemukan")
    db.delete(materi)
    db.commit()

# ==========================================
# QUIZ
# ==========================================
@app.get("/api/v1/materi/{materi_id}/questions", tags=["materi"])
def get_materi_questions(materi_id: int, db: Session = Depends(get_session)):
    rows = (
        db.query(models.Question)
        .filter(models.Question.materi_id == materi_id)
        .order_by(models.Question.id.asc())
        .all()
    )
    return [
        {
            "id": r.id,
            "materi_id": r.materi_id,
            "question": r.pertanyaan,
            "answers": r.pilihan,
            "correct_answer": r.jawaban_benar,
            "explanation": r.penjelasan,
        }
        for r in rows
    ]

# ==========================================
# SKOR & LEADERBOARD
# ==========================================
@app.post(
    "/api/v1/scores",
    response_model=schemas.ScoreOut,
    status_code=status.HTTP_201_CREATED,
    tags=["leaderboard"],
)
def submit_score(
    score_data: schemas.ScoreCreate,
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_session),
):
    # user_id selalu diambil dari token, bukan dari body, agar pengguna
    # tidak bisa menambah skor atas nama orang lain.
    new_score = models.UserScore(
        user_id=current_user.id,
        skor=score_data.skor,
        kategori_quiz=score_data.kategori_quiz,
    )
    db.add(new_score)
    db.commit()
    db.refresh(new_score)
    return new_score


@app.get("/api/v1/scores/me", response_model=List[schemas.ScoreOut], tags=["leaderboard"])
def my_scores(
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_session),
    limit: int = Query(100, ge=1, le=500),
):
    return (
        db.query(models.UserScore)
        .filter(models.UserScore.user_id == current_user.id)
        .order_by(models.UserScore.id.desc())
        .limit(limit)
        .all()
    )


@app.get(
    "/api/v1/leaderboard",
    response_model=List[schemas.LeaderboardEntry],
    tags=["leaderboard"],
)
def get_leaderboard(
    period: str = Query("all"),
    limit: int = Query(50, ge=1, le=200),
    db: Session = Depends(get_session),
):
    total = func.coalesce(func.sum(models.UserScore.skor), 0)
    quizzes = func.count(models.UserScore.id)

    rows = (
        db.query(
            models.User.id,
            models.User.nama,
            models.User.avatar_index,
            total.label("total_score"),
            quizzes.label("quizzes_done"),
        )
        .outerjoin(models.UserScore, models.User.id == models.UserScore.user_id)
        .filter(models.User.is_active.is_(True))
        .group_by(models.User.id, models.User.nama, models.User.avatar_index)
        .order_by(total.desc(), models.User.id.asc())
        .limit(limit)
        .all()
    )

    return [
        schemas.LeaderboardEntry(
            rank=index,
            user_id=row.id,
            nama=row.nama,
            avatar_index=int(row.avatar_index or 0),
            total_score=int(row.total_score or 0),
            quizzes_done=int(row.quizzes_done or 0),
        )
        for index, row in enumerate(rows, start=1)
    ]


@app.get(
    "/api/v1/leaderboard/me",
    response_model=Optional[schemas.LeaderboardEntry],
    tags=["leaderboard"],
)
def get_my_leaderboard(
    period: str = Query("all"),
    current_user: models.User = Depends(get_current_user),
    db: Session = Depends(get_session),
):
    entries = get_leaderboard(period=period, limit=200, db=db)
    for entry in entries:
        if entry.user_id == current_user.id:
            return entry
    return None

app.include_router(progress_api.build_router(get_session, get_current_user))
reset_limiter = RateLimiter(limit=5, window_seconds=300)
app.include_router(
    password_reset_api.build_router(
        get_session,
        _find_user_by_email,
        get_password_hash,
        lambda req: _enforce_rate_limit(reset_limiter, req),
        SECRET_KEY,
    )
)

# ==========================================
# BIOBOT AI TUTOR (Gemini)
# ==========================================
_SYSTEM_PROMPT = (
    "Kamu adalah BioBot, tutor biologi untuk siswa di aplikasi belajar "
    "BioVerse. Jawab pertanyaan dalam Bahasa Indonesia, singkat, jelas, "
    "dan ramah. Fokus pada topik biologi (DNA & genetika, biologi sel, "
    "virus, ekosistem). Kalau pertanyaan di luar biologi, arahkan dengan "
    "sopan kembali ke topik biologi."
)

_FALLBACK_MESSAGE = (
    "BioBot belum terhubung ke Gemini AI. Minta admin mengisi "
    "GEMINI_API_KEY di file .env backend, lalu jalankan ulang servernya."
)

_ai_client = None
_ai_lock = threading.Lock()


def _get_ai_client():
    global _ai_client
    if _ai_client is not None:
        return _ai_client

    api_key = (os.getenv("GEMINI_API_KEY") or os.getenv("GOOGLE_API_KEY") or "").strip()
    if not api_key:
        return None

    with _ai_lock:
        if _ai_client is not None:
            return _ai_client
        try:
            from google import genai
            from google.genai import types

            try:
                _ai_client = genai.Client(
                    api_key=api_key,
                    http_options=types.HttpOptions(timeout=30_000),  # milidetik
                )
            except Exception:  # noqa: BLE001 - versi SDK tanpa opsi timeout
                _ai_client = genai.Client(api_key=api_key)
        except Exception:  # noqa: BLE001
            logger.exception("Gagal inisialisasi client Gemini")
            return None
    return _ai_client


@app.post("/api/v1/ai/tutor", response_model=schemas.TutorResponse, tags=["ai-tutor"])
def ask_ai_tutor(req: schemas.AITutorRequest, request: Request):
    # Endpoint publik yang memakai kuota Gemini, jadi dibatasi per IP.
    _enforce_rate_limit(ai_limiter, request)

    client = _get_ai_client()
    if client is None:
        return {
            "status": "fallback",
            "pertanyaan": req.pertanyaan,
            "jawaban": _FALLBACK_MESSAGE,
        }

    try:
        from google.genai import types

        response = client.models.generate_content(
            model=GEMINI_MODEL,
            contents=req.pertanyaan,
            config=types.GenerateContentConfig(
                system_instruction=_SYSTEM_PROMPT,
                # Model 3.x memakai sebagian token untuk "berpikir", jadi batas
                # dibuat longgar agar jawaban tidak terpotong / kosong.
                max_output_tokens=2048,
            ),
        )
        answer = (response.text or "").strip()
        return {
            "status": "sukses",
            "pertanyaan": req.pertanyaan,
            "jawaban": answer or "BioBot tidak menemukan jawaban untuk itu.",
        }
    except Exception:  # noqa: BLE001
        logger.exception("Gagal memanggil Gemini API (model=%s)", GEMINI_MODEL)
        return {
            "status": "error",
            "pertanyaan": req.pertanyaan,
            "jawaban": (
                "BioBot sedang bermasalah menghubungi Gemini AI. "
                "Coba lagi sebentar lagi."
            ),
        }
