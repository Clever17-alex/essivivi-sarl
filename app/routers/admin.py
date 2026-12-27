from fastapi import APIRouter, Depends, HTTPException, Query
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import Optional
from datetime import datetime, timedelta

from app.database import get_db
from app.models import (
    Utilisateur, Agent, Client, PointDeVente, Categorie, Produit,
    Depot, LigneDepot, Paiement, LogConnexion, JournalAudit
)
from app.schemas import (
    AgentCreate, ClientCreate, PointDeVenteCreate,
    CategorieCreate, ProduitCreate
)
from app.auth import require_admin, hash_password

router = APIRouter(prefix="/admin", tags=["Administration"])


# ---------- DASHBOARD ----------
@router.get("/dashboard")
def dashboard(db: Session = Depends(get_db), _=Depends(require_admin)):
    total_agents = db.query(Agent).count()
    total_clients = db.query(Client).count()
    total_depots = db.query(Depot).count()
    ca = db.query(func.coalesce(func.sum(Depot.montant_total), 0)).scalar()
    quantite = db.query(func.coalesce(func.sum(Depot.quantite_totale), 0)).scalar()

    # Ventes par catégorie / type de boisson
    ventes_categories = (
        db.query(Categorie.nom, func.sum(LigneDepot.sous_total))
        .join(Produit, Produit.categorie_id == Categorie.id)
        .join(LigneDepot, LigneDepot.produit_id == Produit.id)
        .group_by(Categorie.nom)
        .all()
    )

    # Performance agents
    perf_agents = (
        db.query(Utilisateur.nom, func.sum(Depot.montant_total))
        .join(Agent, Agent.user_id == Utilisateur.id)
        .join(Depot, Depot.agent_id == Agent.id)
        .group_by(Utilisateur.nom)
        .all()
    )

    # 7 derniers jours
    date_limite = datetime.utcnow() - timedelta(days=7)
    depots_jour = (
        db.query(func.date(Depot.date_depot), func.sum(Depot.montant_total))
        .filter(Depot.date_depot >= date_limite)
        .group_by(func.date(Depot.date_depot))
        .order_by(func.date(Depot.date_depot))
        .all()
    )

    # Derniers dépôts
    derniers = (
        db.query(Depot)
        .order_by(Depot.date_depot.desc())
        .limit(10)
        .all()
    )

    return {
        "total_agents": total_agents,
        "total_clients": total_clients,
        "total_depots": total_depots,
        "chiffre_affaires": float(ca),
        "quantite_totale": int(quantite),
        "ventes_par_categorie": [
            {"categorie": r[0], "total": float(r[1] or 0)} for r in ventes_categories
        ],
        "performance_agents": [
            {"agent": r[0], "total": float(r[1] or 0)} for r in perf_agents
        ],
        "depots_7_jours": [
            {"date": str(r[0]), "total": float(r[1] or 0)} for r in depots_jour
        ],
        "derniers_depots": [
            {
                "id": d.id,
                "agent_id": d.agent_id,
                "client": d.client.nom if d.client else "",
                "telephone": d.client.telephone if d.client else "",
                "adresse": d.client.adresse if d.client else "",
                "montant_total": d.montant_total,
                "quantite_totale": d.quantite_totale,
                "latitude": d.latitude,
                "longitude": d.longitude,
                "heure_depot": d.date_depot.isoformat(),
            }
            for d in derniers
        ],
    }


@router.get("/top-depots")
def top_depots(db: Session = Depends(get_db), _=Depends(require_admin)):
    rows = (
        db.query(
            PointDeVente.id,
            PointDeVente.nom,
            PointDeVente.type_point,
            Client.nom.label("client_nom"),
            func.sum(Depot.montant_total).label("total"),
        )
        .join(Depot, Depot.point_vente_id == PointDeVente.id)
        .join(Client, Client.id == PointDeVente.client_id)
        .group_by(PointDeVente.id, PointDeVente.nom, PointDeVente.type_point, Client.nom)
        .order_by(func.sum(Depot.montant_total).desc())
        .limit(5)
        .all()
    )
    return [
        {
            "point_vente_id": r[0],
            "nom": r[1],
            "type_point": r[2],
            "client": r[3],
            "total": float(r[4]),
        }
        for r in rows
    ]


# ---------- AGENTS ----------
@router.get("/agents")
def list_agents(db: Session = Depends(get_db), _=Depends(require_admin)):
    agents = db.query(Agent).all()
    result = []
    for a in agents:
        total = db.query(func.coalesce(func.sum(Depot.montant_total), 0)).filter(
            Depot.agent_id == a.id
        ).scalar()
        result.append({
            "id": a.id,
            "user_id": a.user_id,
            "nom": a.utilisateur.nom,
            "email": a.utilisateur.email,
            "telephone": a.utilisateur.telephone,
            "matricule": a.matricule,
            "zone_affectee": a.zone_affectee,
            "est_actif": a.utilisateur.est_actif,
            "twofa_enabled": a.utilisateur.twofa_enabled,
            "total_ventes": float(total),
        })
    return result


@router.post("/agents", status_code=201)
def create_agent(data: AgentCreate, db: Session = Depends(get_db), _=Depends(require_admin)):
    if db.query(Utilisateur).filter(Utilisateur.email == data.email).first():
        raise HTTPException(400, "Email déjà utilisé")
    if db.query(Agent).filter(Agent.matricule == data.matricule).first():
        raise HTTPException(400, "Matricule déjà utilisé")

    u = Utilisateur(
        nom=data.nom,
        email=data.email,
        password_hash=hash_password(data.password),
        role="agent",
        telephone=data.telephone,
    )
    db.add(u)
    db.flush()
    a = Agent(
        user_id=u.id,
        matricule=data.matricule,
        zone_affectee=data.zone_affectee,
    )
    db.add(a)
    db.commit()
    db.refresh(a)
    return {"id": a.id, "nom": u.nom, "matricule": a.matricule}


@router.patch("/agents/{agent_id}/toggle")
def toggle_agent(agent_id: int, db: Session = Depends(get_db), admin=Depends(require_admin)):
    a = db.query(Agent).filter(Agent.id == agent_id).first()
    if not a:
        raise HTTPException(404, "Agent introuvable")
    a.utilisateur.est_actif = not a.utilisateur.est_actif
    db.commit()
    return {"id": a.id, "est_actif": a.utilisateur.est_actif}


@router.post("/agents/{agent_id}/reset-2fa")
def reset_2fa_agent(agent_id: int, db: Session = Depends(get_db), admin=Depends(require_admin)):
    a = db.query(Agent).filter(Agent.id == agent_id).first()
    if not a:
        raise HTTPException(404, "Agent introuvable")
    a.utilisateur.twofa_enabled = False
    a.utilisateur.twofa_secret = None
    db.commit()
    db.add(JournalAudit(
        user_id=admin.id,
        action="RESET_2FA",
        details=f"Reset 2FA pour l'agent {a.matricule}"
    ))
    db.commit()
    return {"message": "2FA réinitialisée"}


# ---------- CLIENTS & POINTS DE VENTE ----------
@router.get("/clients")
def list_clients(db: Session = Depends(get_db), _=Depends(require_admin)):
    clients = db.query(Client).all()
    return [
        {
            "id": c.id,
            "nom": c.nom,
            "telephone": c.telephone,
            "adresse": c.adresse,
            "ville": c.ville,
            "quartier": c.quartier,
            "points_vente": [
                {
                    "id": p.id,
                    "nom": p.nom,
                    "type_point": p.type_point,
                    "latitude": p.latitude,
                    "longitude": p.longitude,
                }
                for p in c.points_vente
            ],
        }
        for c in clients
    ]


@router.post("/clients", status_code=201)
def create_client(data: ClientCreate, db: Session = Depends(get_db), _=Depends(require_admin)):
    c = Client(**data.model_dump())
    db.add(c)
    db.commit()
    db.refresh(c)
    return c


@router.put("/clients/{client_id}")
def update_client(
    client_id: int,
    data: ClientCreate,
    db: Session = Depends(get_db),
    _=Depends(require_admin)
):
    c = db.query(Client).filter(Client.id == client_id).first()
    if not c:
        raise HTTPException(404, "Client introuvable")
    for k, v in data.model_dump().items():
        setattr(c, k, v)
    db.commit()
    db.refresh(c)
    return c


@router.delete("/clients/{client_id}")
def delete_client(client_id: int, db: Session = Depends(get_db), _=Depends(require_admin)):
    c = db.query(Client).filter(Client.id == client_id).first()
    if not c:
        raise HTTPException(404, "Client introuvable")
    db.delete(c)
    db.commit()
    return {"message": "Client supprimé"}


@router.post("/points-vente", status_code=201)
def create_point_vente(
    data: PointDeVenteCreate,
    db: Session = Depends(get_db),
    _=Depends(require_admin)
):
    p = PointDeVente(**data.model_dump())
    db.add(p)
    db.commit()
    db.refresh(p)
    return p


@router.delete("/points-vente/{pdv_id}")
def delete_point_vente(pdv_id: int, db: Session = Depends(get_db), _=Depends(require_admin)):
    p = db.query(PointDeVente).filter(PointDeVente.id == pdv_id).first()
    if not p:
        raise HTTPException(404, "Point de vente introuvable")
    db.delete(p)
    db.commit()
    return {"message": "Point de vente supprimé"}


# ---------- CATEGORIES & PRODUITS ----------
@router.get("/categories")
def list_categories(db: Session = Depends(get_db), _=Depends(require_admin)):
    return db.query(Categorie).all()


@router.post("/categories", status_code=201)
def create_categorie(
    data: CategorieCreate,
    db: Session = Depends(get_db),
    _=Depends(require_admin)
):
    c = Categorie(**data.model_dump())
    db.add(c)
    db.commit()
    db.refresh(c)
    return c


@router.get("/produits")
def list_produits(db: Session = Depends(get_db), _=Depends(require_admin)):
    produits = db.query(Produit).all()
    return [
        {
            "id": p.id,
            "nom": p.nom,
            "prix_unitaire": p.prix_unitaire,
            "stock_actuel": p.stock_actuel,
            "categorie_id": p.categorie_id,
            "categorie": p.categorie.nom if p.categorie else "",
        }
        for p in produits
    ]


@router.post("/produits", status_code=201)
def create_produit(
    data: ProduitCreate,
    db: Session = Depends(get_db),
    _=Depends(require_admin)
):
    p = Produit(**data.model_dump())
    db.add(p)
    db.commit()
    db.refresh(p)
    return p


@router.patch("/produits/{produit_id}/stock")
def update_stock(
    produit_id: int,
    quantite: int = Query(..., ge=0),
    db: Session = Depends(get_db),
    _=Depends(require_admin)
):
    p = db.query(Produit).filter(Produit.id == produit_id).first()
    if not p:
        raise HTTPException(404, "Produit introuvable")
    p.stock_actuel = quantite
    db.commit()
    return {"id": p.id, "stock_actuel": p.stock_actuel}


# ---------- DEPOTS & AUDIT ----------
@router.get("/depots")
def list_depots(
    agent_id: Optional[int] = None,
    client_id: Optional[int] = None,
    date_debut: Optional[str] = None,
    date_fin: Optional[str] = None,
    db: Session = Depends(get_db),
    _=Depends(require_admin),
):
    q = db.query(Depot)
    if agent_id:
        q = q.filter(Depot.agent_id == agent_id)
    if client_id:
        q = q.filter(Depot.client_id == client_id)
    if date_debut:
        q = q.filter(Depot.date_depot >= datetime.fromisoformat(date_debut))
    if date_fin:
        q = q.filter(Depot.date_depot <= datetime.fromisoformat(date_fin))
    depots = q.order_by(Depot.date_depot.desc()).all()
    return [
        {
            "id": d.id,
            "agent_id": d.agent_id,
            "agent": d.agent.utilisateur.nom if d.agent else "",
            "client": d.client.nom if d.client else "",
            "point_vente": d.point_vente.nom if d.point_vente else "",
            "montant_total": d.montant_total,
            "quantite_totale": d.quantite_totale,
            "statut": d.statut,
            "latitude": d.latitude,
            "longitude": d.longitude,
            "date_depot": d.date_depot.isoformat(),
            "lignes": [
                {
                    "produit": l.produit.nom if l.produit else "",
                    "quantite": l.quantite,
                    "prix_unitaire": l.prix_unitaire,
                    "sous_total": l.sous_total,
                }
                for l in d.lignes
            ],
        }
        for d in depots
    ]


@router.get("/audit-logs")
def list_audit(db: Session = Depends(get_db), _=Depends(require_admin)):
    logs = db.query(JournalAudit).order_by(JournalAudit.date_action.desc()).limit(100).all()
    return [
        {
            "id": l.id,
            "utilisateur": l.utilisateur.nom if l.utilisateur else "",
            "action": l.action,
            "details": l.details,
            "date_action": l.date_action.isoformat(),
        }
        for l in logs
    ]


@router.get("/logs-connexion")
def list_logs(db: Session = Depends(get_db), _=Depends(require_admin)):
    logs = db.query(LogConnexion).order_by(LogConnexion.date_connexion.desc()).limit(100).all()
    return [
        {
            "id": l.id,
            "utilisateur": l.utilisateur.nom if l.utilisateur else "Inconnu",
            "date_connexion": l.date_connexion.isoformat(),
            "ip_adresse": l.ip_adresse,
            "statut": l.statut,
        }
        for l in logs
    ]
