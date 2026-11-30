from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker, DeclarativeBase

# Para empezar usamos SQLite (un solo archivo). Para producción cambia a PostgreSQL:
# DATABASE_URL = "postgresql+psycopg2://usuario:clave@localhost/pizzeria_break"
DATABASE_URL = "sqlite:///./pizzeria_break.db"

engine = create_engine(
    DATABASE_URL,
    connect_args={"check_same_thread": False} if DATABASE_URL.startswith("sqlite") else {},
)
SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False)


class Base(DeclarativeBase):
    pass


def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
