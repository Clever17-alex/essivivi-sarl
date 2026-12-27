from fastapi import APIRouter, Depends, HTTPException, Body, Request
from sqlalchemy.orm import Session
import pyotp, qrcode, io, base64
from jose import jwt
from typing import Optional

from app.database import get_db
from app.models import Utilisateur, LogConnexion, JournalAudit
from app.schemas import UserCreate, LoginRequest, LoginResponse, Verify2FA
from app.auth import (
    hash_password, verify_password, create_token,
    get_current_user
)
from app.config import settings

router = APIRouter(prefix="/auth", tags=["Authentification"])


@router.post("/register", status_code=201)
def register(data: UserCreate, db: Session = Depends(get_db)):
    if db.query(Utilisateur).filter(Utilisateur.email == data.email).first():
        raise HTTPException(400, "Email déjà utilisé")
    u = Utilisateur(
        nom=data.nom,
        email=data.email,
        password_hash=hash_password(data.password),
        role=data.role,
        telephone=data.telephone,
    )
    db.add(u)
    db.commit()
    db.refresh(u)
    return {"id": u.id, "email": u.email, "role": u.role}


@router.post("/login", response_model=LoginResponse)
def login(data: LoginRequest, request: Request, db: Session = Depends(get_db)):
    u = db.query(Utilisateur).filter(Utilisateur.email == data.email).first()
    ip = request.client.host if request.client else "127.0.0.1"

    if not u or not verify_password(data.password, u.password_hash):
        db.add(LogConnexion(
            user_id=u.id if u else 0,
            ip_adresse=ip,
            statut="echec"
        ))
        db.commit()
        raise HTTPException(401, "Identifiants invalides")

    if not u.est_actif:
        raise HTTPException(403, "Compte désactivé. Contactez l'administrateur.")

    db.add(LogConnexion(user_id=u.id, ip_adresse=ip, statut="succes"))
    db.commit()

    if u.twofa_enabled:
        temp = create_token({"sub": str(u.id), "stage": "2fa"}, expires_minutes=5)
        return LoginResponse(requires_2fa=True, twofa_token=temp)

    token = create_token({"sub": str(u.id), "role": u.role})
    return LoginResponse(
        access_token=token,
        role=u.role,
        nom=u.nom
    )


@router.post("/setup-2fa")
def setup_2fa(
    user: Utilisateur = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    secret = pyotp.random_base32()
    user.twofa_secret = secret
    db.commit()

    uri = pyotp.TOTP(secret).provisioning_uri(
        name=user.email,
        issuer_name=settings.APP_NAME
    )
    img = qrcode.make(uri)
    buf = io.BytesIO()
    img.save(buf, format="PNG")
    b64 = base64.b64encode(buf.getvalue()).decode()

    return {
        "secret": secret,
        "uri": uri,
        "qr_code_base64": f"data:image/png;base64,{b64}",
    }


@router.post("/verify-setup")
def verify_setup(
    code: str = Body(..., embed=True),
    user: Utilisateur = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    if not user.twofa_secret:
        raise HTTPException(400, "2FA non initialisée")
    if not pyotp.TOTP(user.twofa_secret).verify(code):
        raise HTTPException(400, "Code invalide")
    user.twofa_enabled = True
    db.commit()
    db.add(JournalAudit(
        user_id=user.id,
        action="ACTIVATION_2FA",
        details="L'utilisateur a activé l'authentification à deux facteurs"
    ))
    db.commit()
    return {"message": "2FA activée avec succès"}


@router.post("/verify-2fa")
def verify_2fa(data: Verify2FA, db: Session = Depends(get_db)):
    try:
        payload = jwt.decode(
            data.twofa_token,
            settings.JWT_SECRET,
            algorithms=[settings.JWT_ALGORITHM]
        )
        if payload.get("stage") != "2fa":
            raise HTTPException(401, "Token 2FA invalide")
        user_id = int(payload["sub"])
    except Exception:
        raise HTTPException(401, "Token 2FA invalide ou expiré")

    u = db.query(Utilisateur).filter(Utilisateur.id == user_id).first()
    if not u or not u.twofa_secret:
        raise HTTPException(401, "Utilisateur invalide")
    if not pyotp.TOTP(u.twofa_secret).verify(data.code):
        raise HTTPException(400, "Code 2FA invalide")

    token = create_token({"sub": str(u.id), "role": u.role})
    return {
        "access_token": token,
        "token_type": "bearer",
        "role": u.role,
        "nom": u.nom,
    }


@router.get("/me")
def me(
    user: Utilisateur = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    result = {
        "id": user.id,
        "nom": user.nom,
        "email": user.email,
        "role": user.role,
        "telephone": user.telephone,
        "twofa_enabled": user.twofa_enabled,
        "est_actif": user.est_actif,
    }
    if user.agent:
        result["agent"] = {
            "id": user.agent.id,
            "matricule": user.agent.matricule,
            "zone_affectee": user.agent.zone_affectee,
        }
    return result
