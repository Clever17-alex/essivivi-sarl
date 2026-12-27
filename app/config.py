from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    DATABASE_URL: str = "sqlite:///./essivivi.db"
    JWT_SECRET: str = "essivivi-sarl-secret-key-2026"
    JWT_ALGORITHM: str = "HS256"
    JWT_EXPIRE_MINUTES: int = 120
    APP_NAME: str = "ESSIVIVI-Sarl"

    class Config:
        env_file = ".env"
        extra = "ignore"

settings = Settings()
