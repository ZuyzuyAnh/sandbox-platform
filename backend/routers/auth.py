from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel
from sqlalchemy import select
from sqlalchemy.ext.asyncio import AsyncSession

from database import get_db
from dependencies import get_current_user
from models.group import Group, UserGroup
from models.user import User
from services.auth_service import create_access_token, verify_password

router = APIRouter()


class LoginRequest(BaseModel):
    email: str
    password: str


class LoginResponse(BaseModel):
    access_token: str
    token_type: str
    role: str


class MeResponse(BaseModel):
    id: str
    email: str
    role: str
    sandbox_role: str | None


class EgressRuleOut(BaseModel):
    action: str
    target: str


class PolicyResponse(BaseModel):
    defaultAction: str
    egress: list[EgressRuleOut]


@router.post("/api/auth/login", response_model=LoginResponse)
async def login(req: LoginRequest, db: AsyncSession = Depends(get_db)):
    result = await db.execute(select(User).where(User.email == req.email))
    user = result.scalar_one_or_none()
    if not user or not verify_password(req.password, user.hashed_password):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Invalid email or password",
        )
    if not user.is_active:
        raise HTTPException(status_code=status.HTTP_403_FORBIDDEN, detail="Account is disabled")
    token = create_access_token(user.id, user.role)
    return LoginResponse(access_token=token, token_type="bearer", role=user.role)


@router.get("/api/auth/me", response_model=MeResponse)
async def me(current_user: User = Depends(get_current_user)):
    return MeResponse(
        id=current_user.id,
        email=current_user.email,
        role=current_user.role,
        sandbox_role=current_user.sandbox_role,
    )


@router.get("/api/me/policy", response_model=PolicyResponse)
async def my_policy(
    current_user: User = Depends(get_current_user),
    db: AsyncSession = Depends(get_db),
):
    result = await db.execute(
        select(Group)
        .join(UserGroup, UserGroup.group_id == Group.id)
        .where(UserGroup.user_id == current_user.id)
    )
    groups = result.scalars().all()
    seen: set[str] = set()
    unique_rules: list[dict] = []
    for g in groups:
        for r in (g.network_policy or {}).get("egress", []):
            if r["target"] not in seen:
                seen.add(r["target"])
                unique_rules.append(r)
    return PolicyResponse(
        defaultAction="deny",
        egress=[EgressRuleOut(action=r["action"], target=r["target"]) for r in unique_rules],
    )
