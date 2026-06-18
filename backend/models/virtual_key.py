import hashlib
import secrets
import uuid
from datetime import datetime

from sqlalchemy import Boolean, DateTime, Integer, String, func
from sqlalchemy.orm import Mapped, mapped_column

from database import Base


class VirtualKey(Base):
    __tablename__ = "virtual_keys"

    id: Mapped[str] = mapped_column(String, primary_key=True, default=lambda: str(uuid.uuid4()))
    user_id: Mapped[str] = mapped_column(String, nullable=False)
    key_hash: Mapped[str] = mapped_column(String, unique=True, nullable=False)
    key_value: Mapped[str | None] = mapped_column(String, unique=True, nullable=True)
    # First 12 chars (e.g. "sk-a1b2c3d4e5") shown in UI for identification
    key_prefix: Mapped[str] = mapped_column(String, nullable=False)
    label: Mapped[str | None] = mapped_column(String, nullable=True)
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    # Max total tokens (input + output) this key may consume. NULL = unlimited.
    token_limit: Mapped[int | None] = mapped_column(Integer, nullable=True)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )

    @staticmethod
    def generate() -> tuple[str, str, str]:
        """Return (full_key, key_hash, key_prefix). Full key shown only once at creation."""
        raw = "sk-" + secrets.token_hex(32)
        return raw, hashlib.sha256(raw.encode()).hexdigest(), raw[:12]

    @staticmethod
    def hash_key(key: str) -> str:
        return hashlib.sha256(key.encode()).hexdigest()
