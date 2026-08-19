from sqlalchemy import create_engine, text
from sqlalchemy.orm import declarative_base, sessionmaker
from app.config import settings

def get_engine():
    db_url = settings.DATABASE_URL
    try:
        if db_url.startswith("postgresql"):
            eng = create_engine(db_url, connect_args={"connect_timeout": 2})
            with eng.connect() as conn:
                conn.execute(text("SELECT 1"))
            return eng
    except Exception as e:
        print(f"[DB Info] PostgreSQL connection unavailable ({e}). Using SQLite engine.")
        db_url = "sqlite:///./fewaste_local.db"
    
    return create_engine(db_url, connect_args={"check_same_thread": False})

engine = get_engine()

def is_sqlite():
    return str(engine.url).startswith("sqlite")

_postgis_available = False

def check_postgis():
    global _postgis_available
    if not is_sqlite():
        try:
            with engine.connect() as conn:
                try:
                    conn.execute(text('CREATE EXTENSION IF NOT EXISTS "uuid-ossp";'))
                    conn.execute(text('CREATE EXTENSION IF NOT EXISTS postgis;'))
                    conn.commit()
                    _postgis_available = True
                except Exception as e:
                    print(f"[DB Warning] PostGIS extension not active on PostgreSQL ({e}). Using standard location indexing.")
                    _postgis_available = False
        except Exception:
            _postgis_available = False

check_postgis()

def has_postgis():
    return _postgis_available

SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

def init_db():
    """Ensure schema tables exist."""
    check_postgis()
    Base.metadata.create_all(bind=engine)
