from pydantic import BaseModel, EmailStr
from typing import Optional, List
from datetime import datetime


class UserCreate(BaseModel):
    nom: str
    email: EmailStr
    password: str
    role: str = "agent"
    telephone: Optional[str] = None


class LoginRequest(BaseModel):
    email: EmailStr
    password: str


class LoginResponse(BaseModel):
    access_token: str = ""
    token_type: str = "bearer"
    requires_2fa: bool = False
    twofa_token: Optional[str] = None
    role: Optional[str] = None
    nom: Optional[str] = None


class Verify2FA(BaseModel):
    twofa_token: str
    code: str


class AgentCreate(BaseModel):
    nom: str
    email: EmailStr
    password: str
    telephone: Optional[str] = None
    matricule: str
    zone_affectee: str


class ClientCreate(BaseModel):
    nom: str
    telephone: str
    adresse: str
    ville: str = "Lomé"
    quartier: Optional[str] = None


class PointDeVenteCreate(BaseModel):
    client_id: int
    nom: str
    type_point: str
    latitude: float
    longitude: float


class CategorieCreate(BaseModel):
    nom: str
    description: Optional[str] = None


class ProduitCreate(BaseModel):
    categorie_id: int
    nom: str
    prix_unitaire: float
    stock_actuel: int = 0


class LigneDepotCreate(BaseModel):
    produit_id: int
    quantite: int


class DepotCreate(BaseModel):
    client_id: int
    point_vente_id: int
    latitude: Optional[float] = None
    longitude: Optional[float] = None
    lignes: List[LigneDepotCreate]
    mode_paiement: str = "especes"
    reference: Optional[str] = None
    uuid_mobile: Optional[str] = None
