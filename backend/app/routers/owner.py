from fastapi import APIRouter, Depends, HTTPException, Query, status
from pydantic import BaseModel, EmailStr, Field
from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.db import get_db
from app.core.deps import require_admin
from app.core.security import hash_password
from app.models import Farm, User, UserRole

router = APIRouter(prefix="/api/v1/owner", tags=["Módulo Dueño"])


class OwnerAdminCreate(BaseModel):
    full_name: str = Field(min_length=2, max_length=100)
    email: EmailStr
    password: str = Field(min_length=6, max_length=128)
    farm_ids: list[int] = Field(default_factory=list)
    module_permissions: list[str] = Field(default_factory=list)


class OwnerAdminUpdate(BaseModel):
    full_name: str | None = Field(default=None, min_length=2, max_length=100)
    email: EmailStr | None = None
    is_active: bool | None = None
    farm_ids: list[int] | None = None
    module_permissions: list[str] | None = None


class OwnerUserCreate(BaseModel):
    full_name: str = Field(min_length=2, max_length=100)
    email: EmailStr
    password: str = Field(min_length=6, max_length=128)
    role: str = "MAYORDOMO"
    farm_ids: list[int] = Field(default_factory=list)
    permissions: list[str] = Field(default_factory=list)


class OwnerUserUpdate(BaseModel):
    full_name: str | None = Field(default=None, min_length=2, max_length=100)
    email: EmailStr | None = None
    role: str | None = None
    is_active: bool | None = None
    farm_ids: list[int] | None = None
    permissions: list[str] | None = None


class OwnerAssignmentCreate(BaseModel):
    user_id: int
    farm_id: int


def _normalize_role(raw_role: str) -> UserRole:
    normalized = raw_role.strip().upper()
    if normalized == "TRABAJADOR":
        normalized = "MAYORDOMO"
    return UserRole(normalized)


def _serialize_admin(user: User, farms_by_id: dict[int, Farm]) -> dict:
    farm_ids = [user.farm_id] if user.farm_id and user.farm_id in farms_by_id else []
    farm_names = [farms_by_id[fid].name for fid in farm_ids]
    return {
        "id": user.id,
        "email": user.email,
        "full_name": user.full_name,
        "is_active": user.is_active,
        "farm_ids": farm_ids,
        "farm_names": farm_names,
        "module_permissions": user.module_permissions or [],
    }


def _serialize_user(user: User, farms_by_id: dict[int, Farm]) -> dict:
    farm_ids = [user.farm_id] if user.farm_id and user.farm_id in farms_by_id else []
    farm_names = [farms_by_id[fid].name for fid in farm_ids]
    return {
        "id": user.id,
        "email": user.email,
        "full_name": user.full_name,
        "role": user.role.value,
        "is_active": user.is_active,
        "farm_ids": farm_ids,
        "farm_names": farm_names,
        "permissions": user.module_permissions or [],
    }


@router.get("/summary")
def owner_summary(db: Session = Depends(get_db), owner: User = Depends(require_admin)):
    farms = db.scalars(select(Farm)).all()
    users = db.scalars(select(User).where(User.id != owner.id)).all()
    admins = [u for u in users if u.role == UserRole.ADMIN]
    staff = [u for u in users if u.role in (UserRole.VETERINARIO, UserRole.MAYORDOMO)]
    assigned = [u for u in users if u.farm_id is not None]
    return {
        "total_fincas": len(farms),
        "total_administradores": len(admins),
        "total_usuarios": len(staff),
        "fincas_asignadas": len(assigned),
    }


@router.get("/admins")
def list_owner_admins(db: Session = Depends(get_db), owner: User = Depends(require_admin)):
    farms_by_id = {f.id: f for f in db.scalars(select(Farm)).all()}
    admins = db.scalars(
        select(User).where(User.role == UserRole.ADMIN, User.id != owner.id).order_by(User.id)
    ).all()
    return [_serialize_admin(a, farms_by_id) for a in admins]


@router.post("/admins", status_code=status.HTTP_201_CREATED)
def create_owner_admin(
    data: OwnerAdminCreate,
    db: Session = Depends(get_db),
    owner: User = Depends(require_admin),
):
    farms_by_id = {f.id: f for f in db.scalars(select(Farm)).all()}
    target_farm_id = next((fid for fid in data.farm_ids if fid in farms_by_id), owner.farm_id)
    admin_user = User(
        full_name=data.full_name.strip(),
        email=str(data.email).lower(),
        hashed_password=hash_password(data.password),
        role=UserRole.ADMIN,
        farm_id=target_farm_id,
        module_permissions=data.module_permissions,
        is_active=True,
    )
    db.add(admin_user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="El correo ya está registrado")
    db.refresh(admin_user)
    return _serialize_admin(admin_user, farms_by_id)


@router.patch("/admins/{admin_id}")
def update_owner_admin(
    admin_id: int,
    data: OwnerAdminUpdate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
):
    admin_user = db.get(User, admin_id)
    if admin_user is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Administrador no encontrado")
    farms_by_id = {f.id: f for f in db.scalars(select(Farm)).all()}
    if data.full_name is not None:
        admin_user.full_name = data.full_name.strip()
    if data.email is not None:
        admin_user.email = str(data.email).lower()
    if data.is_active is not None:
        admin_user.is_active = data.is_active
    if data.farm_ids is not None:
        admin_user.farm_id = next((fid for fid in data.farm_ids if fid in farms_by_id), None)
    if data.module_permissions is not None:
        admin_user.module_permissions = data.module_permissions
    db.commit()
    db.refresh(admin_user)
    return _serialize_admin(admin_user, farms_by_id)


@router.get("/users")
def list_owner_users(db: Session = Depends(get_db), owner: User = Depends(require_admin)):
    farms_by_id = {f.id: f for f in db.scalars(select(Farm)).all()}
    users = db.scalars(
        select(User)
        .where(User.role.in_([UserRole.VETERINARIO, UserRole.MAYORDOMO]), User.id != owner.id)
        .order_by(User.id)
    ).all()
    return [_serialize_user(u, farms_by_id) for u in users]


@router.post("/users", status_code=status.HTTP_201_CREATED)
def create_owner_user(
    data: OwnerUserCreate,
    db: Session = Depends(get_db),
    owner: User = Depends(require_admin),
):
    farms_by_id = {f.id: f for f in db.scalars(select(Farm)).all()}
    target_farm_id = next((fid for fid in data.farm_ids if fid in farms_by_id), owner.farm_id)
    staff_user = User(
        full_name=data.full_name.strip(),
        email=str(data.email).lower(),
        hashed_password=hash_password(data.password),
        role=_normalize_role(data.role),
        farm_id=target_farm_id,
        module_permissions=data.permissions,
        is_active=True,
    )
    db.add(staff_user)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        raise HTTPException(status_code=status.HTTP_409_CONFLICT, detail="El correo ya está registrado")
    db.refresh(staff_user)
    return _serialize_user(staff_user, farms_by_id)


@router.patch("/users/{user_id}")
def update_owner_user(
    user_id: int,
    data: OwnerUserUpdate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
):
    staff_user = db.get(User, user_id)
    if staff_user is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Usuario no encontrado")
    farms_by_id = {f.id: f for f in db.scalars(select(Farm)).all()}
    if data.full_name is not None:
        staff_user.full_name = data.full_name.strip()
    if data.email is not None:
        staff_user.email = str(data.email).lower()
    if data.role is not None:
        staff_user.role = _normalize_role(data.role)
    if data.is_active is not None:
        staff_user.is_active = data.is_active
    if data.farm_ids is not None:
        staff_user.farm_id = next((fid for fid in data.farm_ids if fid in farms_by_id), None)
    if data.permissions is not None:
        staff_user.module_permissions = data.permissions
    db.commit()
    db.refresh(staff_user)
    return _serialize_user(staff_user, farms_by_id)


@router.post("/assignments", status_code=status.HTTP_201_CREATED)
def assign_farm_to_user(
    data: OwnerAssignmentCreate,
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
):
    user = db.get(User, data.user_id)
    farm = db.get(Farm, data.farm_id)
    if user is None or farm is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Usuario o finca no encontrados")
    user.farm_id = farm.id
    db.commit()
    return {"user_id": user.id, "farm_id": farm.id, "status": "assigned"}


@router.delete("/assignments", status_code=status.HTTP_200_OK)
def unassign_farm_from_user(
    user_id: int = Query(...),
    farm_id: int = Query(...),
    db: Session = Depends(get_db),
    _: User = Depends(require_admin),
):
    user = db.get(User, user_id)
    if user is None:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Usuario no encontrado")
    if user.farm_id == farm_id:
        user.farm_id = None
        db.commit()
    return {"user_id": user_id, "farm_id": farm_id, "status": "unassigned"}