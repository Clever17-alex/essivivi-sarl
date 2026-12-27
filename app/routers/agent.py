from fastapi import APIRouter, Depends, HTTPException
from sqlalchemy.orm import Session
from sqlalchemy import func
from typing import List

from app.database import get_db
from app.models import (
    Utilisateur, Agent, Client, PointDeVente, Produit,
    Depot, LigneDepot, Paiement, JournalAudit
)
from app.schemas import DepotCreate
from app.auth import require_agent_or_admin
from app.websocket_manager import manager

router = APIRouter(prefix="/agent", tags=["Agent"])


def get_agent_or_403(user: Utilisateur, db: Session) -> Agent:
    agent = db.query(Agent).filter(Agent.user_id == user.id).first()
    if not agent:
        raise HTTPException(403, "Profil agent introuvable pour cet utilisateur")
    return agent


@router.get("/me")
def agent_me(
    user: Utilisateur = Depends(require_agent_or_admin),
    db: Session = Depends(get_db),
):
    agent = get_agent_or_403(user, db)
    total_depots = db.query(Depot).filter(Depot.agent_id == agent.id).count()
    total_ca = db.query(func.coalesce(func.sum(Depot.montant_total), 0)).filter(
        Depot.agent_id == agent.id
    ).scalar()
    total_qte = db.query(func.coalesce(func.sum(Depot.quantite_totale), 0)).filter(
        Depot.agent_id == agent.id
    ).scalar()

    return {
        "id": agent.id,
        "nom": user.nom,
        "email": user.email,
        "matricule": agent.matricule,
        "zone_affectee": agent.zone_affectee,
        "twofa_enabled": user.twofa_enabled,
        "stats": {
            "total_depots": total_depots,
            "chiffre_affaires": float(total_ca),
            "quantite_totale": int(total_qte),
        },
    }


@router.get("/clients")
def agent_clients(
    user: Utilisateur = Depends(require_agent_or_admin),
    db: Session = Depends(get_db),
):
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


@router.get("/produits")
def agent_produits(
    user: Utilisateur = Depends(require_agent_or_admin),
    db: Session = Depends(get_db),
):
    produits = db.query(Produit).all()
    return [
        {
            "id": p.id,
            "nom": p.nom,
            "prix_unitaire": p.prix_unitaire,
            "stock_actuel": p.stock_actuel,
            "categorie": p.categorie.nom if p.categorie else "",
        }
        for p in produits
    ]


@router.post("/depots", status_code=201)
async def create_depot(
    data: DepotCreate,
    user: Utilisateur = Depends(require_agent_or_admin),
    db: Session = Depends(get_db),
):
    agent = get_agent_or_403(user, db)

    # Vérifier client et point de vente
    client = db.query(Client).filter(Client.id == data.client_id).first()
    if not client:
        raise HTTPException(404, "Client introuvable")
    pdv = db.query(PointDeVente).filter(PointDeVente.id == data.point_vente_id).first()
    if not pdv:
        raise HTTPException(404, "Point de vente introuvable")

    if not data.lignes:
        raise HTTPException(400, "Le dépôt doit contenir au moins une ligne de boisson")

    # Anti-doublon mobile (UUID)
    if data.uuid_mobile:
        existing = db.query(Depot).filter(Depot.uuid_mobile == data.uuid_mobile).first()
        if existing:
            return {"id": existing.id, "message": "Dépôt déjà synchronisé"}

    # Calculs et création
    montant_total = 0.0
    quantite_totale = 0
    lignes_a_creer = []

    for ligne in data.lignes:
        produit = db.query(Produit).filter(Produit.id == ligne.produit_id).first()
        if not produit:
            raise HTTPException(404, f"Produit {ligne.produit_id} introuvable")
        if ligne.quantite <= 0:
            raise HTTPException(400, "La quantité doit être positive")

        sous_total = float(produit.prix_unitaire) * ligne.quantite
        montant_total += sous_total
        quantite_totale += ligne.quantite

        # Décrémenter stock (sans bloquer si négatif pour la démo, mais on peut limiter)
        produit.stock_actuel = max(0, (produit.stock_actuel or 0) - ligne.quantite)

        lignes_a_creer.append({
            "produit_id": produit.id,
            "quantite": ligne.quantite,
            "prix_unitaire": produit.prix_unitaire,
            "sous_total": sous_total,
        })

    depot = Depot(
        agent_id=agent.id,
        client_id=client.id,
        point_vente_id=pdv.id,
        latitude=data.latitude or pdv.latitude,
        longitude=data.longitude or pdv.longitude,
        montant_total=montant_total,
        quantite_totale=quantite_totale,
        statut="valide",
        uuid_mobile=data.uuid_mobile,
    )
    db.add(depot)
    db.flush()

    for l in lignes_a_creer:
        db.add(LigneDepot(depot_id=depot.id, **l))

    db.add(Paiement(
        depot_id=depot.id,
        mode_paiement=data.mode_paiement,
        reference=data.reference,
        montant=montant_total,
    ))

    db.add(JournalAudit(
        user_id=user.id,
        action="CREATION_DEPOT",
        details=f"Dépôt #{depot.id} chez {client.nom} - {montant_total} FCFA"
    ))
    db.commit()
    db.refresh(depot)

    # Broadcast temps réel au dashboard web
    await manager.broadcast({
        "type": "nouveau_depot",
        "depot_id": depot.id,
        "agent": user.nom,
        "client": client.nom,
        "point_vente": pdv.nom,
        "montant_total": depot.montant_total,
        "quantite_totale": depot.quantite_totale,
        "latitude": depot.latitude,
        "longitude": depot.longitude,
        "date_depot": depot.date_depot.isoformat(),
    })

    return {
        "id": depot.id,
        "montant_total": depot.montant_total,
        "quantite_totale": depot.quantite_totale,
        "message": "Dépôt enregistré avec succès",
    }


@router.get("/depots")
def my_depots(
    user: Utilisateur = Depends(require_agent_or_admin),
    db: Session = Depends(get_db),
):
    agent = get_agent_or_403(user, db)
    depots = (
        db.query(Depot)
        .filter(Depot.agent_id == agent.id)
        .order_by(Depot.date_depot.desc())
        .all()
    )
    return [
        {
            "id": d.id,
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
                    "sous_total": l.sous_total,
                }
                for l in d.lignes
            ],
        }
        for d in depots
    ]


@router.post("/sync")
async def sync_offline_depots(
    depots: List[DepotCreate],
    user: Utilisateur = Depends(require_agent_or_admin),
    db: Session = Depends(get_db),
):
    resultats = []
    for d in depots:
        try:
            res = await create_depot(d, user, db)
            resultats.append({"uuid_mobile": d.uuid_mobile, "status": "ok", "depot_id": res["id"]})
        except HTTPException as e:
            resultats.append({"uuid_mobile": d.uuid_mobile, "status": "erreur", "detail": e.detail})
    return {"resultats": resultats}
