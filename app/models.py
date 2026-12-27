from sqlalchemy import (
    Column, Integer, String, Float, Boolean, DateTime, ForeignKey, Text
)
from sqlalchemy.orm import relationship
from datetime import datetime
from app.database import Base


class Utilisateur(Base):
    __tablename__ = "utilisateurs"

    id = Column(Integer, primary_key=True, index=True)
    nom = Column(String(120), nullable=False)
    email = Column(String(150), unique=True, nullable=False, index=True)
    password_hash = Column(String(255), nullable=False)
    role = Column(String(20), default="agent")  # admin | agent
    telephone = Column(String(30), nullable=True)
    est_actif = Column(Boolean, default=True)
    twofa_secret = Column(String(64), nullable=True)
    twofa_enabled = Column(Boolean, default=False)
    date_creation = Column(DateTime, default=datetime.utcnow)

    agent = relationship("Agent", back_populates="utilisateur", uselist=False)
    logs = relationship("LogConnexion", back_populates="utilisateur")
    audits = relationship("JournalAudit", back_populates="utilisateur")
    notifications = relationship("Notification", back_populates="utilisateur")


class Agent(Base):
    __tablename__ = "agents"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("utilisateurs.id"), unique=True, nullable=False)
    matricule = Column(String(50), unique=True, nullable=False)
    zone_affectee = Column(String(100), nullable=False)

    utilisateur = relationship("Utilisateur", back_populates="agent")
    depots = relationship("Depot", back_populates="agent")
    file_sync = relationship("FileAttenteSync", back_populates="agent")


class Client(Base):
    __tablename__ = "clients"

    id = Column(Integer, primary_key=True, index=True)
    nom = Column(String(150), nullable=False)
    telephone = Column(String(30), nullable=False)
    adresse = Column(String(255), nullable=False)
    ville = Column(String(100), default="Lomé")
    quartier = Column(String(100), nullable=True)
    date_creation = Column(DateTime, default=datetime.utcnow)

    points_vente = relationship("PointDeVente", back_populates="client", cascade="all, delete-orphan")
    depots = relationship("Depot", back_populates="client")


class PointDeVente(Base):
    __tablename__ = "points_vente"

    id = Column(Integer, primary_key=True, index=True)
    client_id = Column(Integer, ForeignKey("clients.id"), nullable=False)
    nom = Column(String(150), nullable=False)
    type_point = Column(String(30), nullable=False)  # bar | restaurant | cafette
    latitude = Column(Float, nullable=False)
    longitude = Column(Float, nullable=False)

    client = relationship("Client", back_populates="points_vente")
    depots = relationship("Depot", back_populates="point_vente")


class Categorie(Base):
    __tablename__ = "categories"

    id = Column(Integer, primary_key=True, index=True)
    nom = Column(String(80), unique=True, nullable=False)
    description = Column(String(255), nullable=True)

    produits = relationship("Produit", back_populates="categorie")


class Produit(Base):
    __tablename__ = "produits"

    id = Column(Integer, primary_key=True, index=True)
    categorie_id = Column(Integer, ForeignKey("categories.id"), nullable=False)
    nom = Column(String(120), nullable=False)
    prix_unitaire = Column(Float, nullable=False, default=0.0)
    stock_actuel = Column(Integer, default=0)

    categorie = relationship("Categorie", back_populates="produits")
    lignes = relationship("LigneDepot", back_populates="produit")


class Depot(Base):
    __tablename__ = "depots"

    id = Column(Integer, primary_key=True, index=True)
    agent_id = Column(Integer, ForeignKey("agents.id"), nullable=False)
    client_id = Column(Integer, ForeignKey("clients.id"), nullable=False)
    point_vente_id = Column(Integer, ForeignKey("points_vente.id"), nullable=False)
    date_depot = Column(DateTime, default=datetime.utcnow)
    montant_total = Column(Float, default=0.0)
    quantite_totale = Column(Integer, default=0)
    statut = Column(String(30), default="valide")  # valide | en_attente | annule
    latitude = Column(Float, nullable=True)
    longitude = Column(Float, nullable=True)
    uuid_mobile = Column(String(64), unique=True, nullable=True)

    agent = relationship("Agent", back_populates="depots")
    client = relationship("Client", back_populates="depots")
    point_vente = relationship("PointDeVente", back_populates="depots")
    lignes = relationship("LigneDepot", back_populates="depot", cascade="all, delete-orphan")
    paiement = relationship("Paiement", back_populates="depot", uselist=False, cascade="all, delete-orphan")


class LigneDepot(Base):
    __tablename__ = "lignes_depot"

    id = Column(Integer, primary_key=True, index=True)
    depot_id = Column(Integer, ForeignKey("depots.id"), nullable=False)
    produit_id = Column(Integer, ForeignKey("produits.id"), nullable=False)
    quantite = Column(Integer, nullable=False)
    prix_unitaire = Column(Float, nullable=False)
    sous_total = Column(Float, nullable=False)

    depot = relationship("Depot", back_populates="lignes")
    produit = relationship("Produit", back_populates="lignes")


class Paiement(Base):
    __tablename__ = "paiements"

    id = Column(Integer, primary_key=True, index=True)
    depot_id = Column(Integer, ForeignKey("depots.id"), unique=True, nullable=False)
    mode_paiement = Column(String(50), default="especes")  # especes | mobile_money | credit
    reference = Column(String(100), nullable=True)
    montant = Column(Float, nullable=False)

    depot = relationship("Depot", back_populates="paiement")


class LogConnexion(Base):
    __tablename__ = "logs_connexion"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("utilisateurs.id"), nullable=False)
    date_connexion = Column(DateTime, default=datetime.utcnow)
    ip_adresse = Column(String(64), default="127.0.0.1")
    statut = Column(String(30), default="succes")

    utilisateur = relationship("Utilisateur", back_populates="logs")


class JournalAudit(Base):
    __tablename__ = "journal_audit"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("utilisateurs.id"), nullable=False)
    action = Column(String(150), nullable=False)
    details = Column(Text, nullable=True)
    date_action = Column(DateTime, default=datetime.utcnow)

    utilisateur = relationship("Utilisateur", back_populates="audits")


class Notification(Base):
    __tablename__ = "notifications"

    id = Column(Integer, primary_key=True, index=True)
    user_id = Column(Integer, ForeignKey("utilisateurs.id"), nullable=False)
    message = Column(String(255), nullable=False)
    est_lue = Column(Boolean, default=False)
    date_creation = Column(DateTime, default=datetime.utcnow)

    utilisateur = relationship("Utilisateur", back_populates="notifications")


class FileAttenteSync(Base):
    __tablename__ = "file_attente_sync"

    id = Column(Integer, primary_key=True, index=True)
    agent_id = Column(Integer, ForeignKey("agents.id"), nullable=False)
    donnees_json = Column(Text, nullable=False)
    statut = Column(String(30), default="en_attente")  # en_attente | synchronise | erreur
    date_creation = Column(DateTime, default=datetime.utcnow)

    agent = relationship("Agent", back_populates="file_sync")


class ConfigurationApp(Base):
    __tablename__ = "configuration_app"

    id = Column(Integer, primary_key=True, index=True)
    parametre = Column(String(100), unique=True, nullable=False)
    valeur = Column(String(255), nullable=False)
