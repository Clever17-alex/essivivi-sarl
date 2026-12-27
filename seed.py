from app.database import SessionLocal, Base, engine
from app.models import (
    Utilisateur, Agent, Client, PointDeVente, Categorie, Produit,
    Depot, LigneDepot, Paiement, JournalAudit, Notification, ConfigurationApp
)
from app.auth import hash_password
from datetime import datetime, timedelta
import random

Base.metadata.create_all(bind=engine)
db = SessionLocal()

if db.query(Utilisateur).first():
    print("Base déjà remplie.")
    db.close()
    exit()

print("Création des données de démonstration...")

# 1. Admin
admin = Utilisateur(
    nom="Kossi Responsable",
    email="admin@essivivi.com",
    password_hash=hash_password("admin123"),
    role="admin",
    telephone="+22890000001",
    est_actif=True,
    twofa_enabled=False,
)
db.add(admin)
db.commit()
db.refresh(admin)

# 2. Agents
agents_data = [
    ("Afi Agent", "agent@essivivi.com", "agent123", "+22890000002", "AG-001", "Lomé Centre"),
    ("Kodjo Commercial", "kodjo@essivivi.com", "agent123", "+22890000003", "AG-002", "Lomé Nord"),
]
agents = []
for nom, email, pwd, tel, mat, zone in agents_data:
    u = Utilisateur(
        nom=nom, email=email, password_hash=hash_password(pwd),
        role="agent", telephone=tel, est_actif=True, twofa_enabled=False
    )
    db.add(u); db.commit(); db.refresh(u)
    a = Agent(user_id=u.id, matricule=mat, zone_affectee=zone)
    db.add(a); db.commit(); db.refresh(a)
    agents.append(a)

# 3. Catégories & Produits
categories_data = [
    ("Bière", "Bières locales et importées"),
    ("Soda", "Boissons gazeuses"),
    ("Eau", "Eaux minérales"),
    ("Énergisante", "Boissons énergétiques"),
]
categories = []
for nom, desc in categories_data:
    c = Categorie(nom=nom, description=desc)
    db.add(c); db.commit(); db.refresh(c)
    categories.append(c)

produits_data = [
    ("Bière Champion", 600, 500, 0),
    ("Bière Awooyo", 700, 300, 0),
    ("Coca-Cola 1.5L", 900, 200, 1),
    ("Fanta 1.5L", 850, 180, 1),
    ("Sprite 1.5L", 850, 150, 1),
    ("Eau Voltic 1.5L", 400, 400, 2),
    ("Eau Awooyo 1.5L", 350, 350, 2),
    ("Red Bull", 1200, 100, 3),
]
produits = []
for nom, prix, stock, cat_idx in produits_data:
    p = Produit(
        categorie_id=categories[cat_idx].id,
        nom=nom, prix_unitaire=prix, stock_actuel=stock
    )
    db.add(p); db.commit(); db.refresh(p)
    produits.append(p)

# 4. Clients & Points de vente (coordonnées GPS autour de Lomé)
clients_data = [
    ("Bar Le Palmier", "+22890123456", "Bè, Lomé", "Bè", [
        ("Le Palmier - Terrasse", "bar", 6.1319, 1.2228),
    ]),
    ("Restaurant Chez Paulo", "+22891234567", "Tokoin, Lomé", "Tokoin", [
        ("Chez Paulo", "restaurant", 6.1450, 1.2350),
    ]),
    ("Cafette du Marché", "+22892345678", "Adawlato, Lomé", "Adawlato", [
        ("Cafette Marché", "cafette", 6.1280, 1.2180),
    ]),
    ("Bar Le Club", "+22893456789", "Agoè, Lomé", "Agoè", [
        ("Le Club Agoè", "bar", 6.1750, 1.2650),
    ]),
    ("Restaurant La Terrasse", "+22894567890", "Kpalimé", "Kpalimé", [
        ("La Terrasse", "restaurant", 6.9000, 0.6333),
    ]),
    ("Cafette Espoir", "+22895678901", "Baguida, Lomé", "Baguida", [
        ("Espoir Baguida", "cafette", 6.1667, 1.3167),
    ]),
]
clients = []
points_vente = []
for nom, tel, adr, quartier, pdvs in clients_data:
    c = Client(nom=nom, telephone=tel, adresse=adr, ville="Lomé" if quartier != "Kpalimé" else "Kpalimé", quartier=quartier)
    db.add(c); db.commit(); db.refresh(c)
    clients.append(c)
    for pnom, ptype, lat, lng in pdvs:
        p = PointDeVente(client_id=c.id, nom=pnom, type_point=ptype, latitude=lat, longitude=lng)
        db.add(p); db.commit(); db.refresh(p)
        points_vente.append(p)

# 5. Dépôts de démonstration sur 14 jours
now = datetime.utcnow()
for _ in range(35):
    agent = random.choice(agents)
    pdv = random.choice(points_vente)
    client = pdv.client
    date_depot = now - timedelta(days=random.randint(0, 14), hours=random.randint(0, 12))

    depot = Depot(
        agent_id=agent.id,
        client_id=client.id,
        point_vente_id=pdv.id,
        date_depot=date_depot,
        latitude=pdv.latitude + random.uniform(-0.002, 0.002),
        longitude=pdv.longitude + random.uniform(-0.002, 0.002),
        statut="valide",
    )
    db.add(depot); db.flush()

    total = 0.0
    qte_totale = 0
    for _ in range(random.randint(1, 3)):
        prod = random.choice(produits)
        qte = random.randint(5, 25)
        st = prod.prix_unitaire * qte
        total += st
        qte_totale += qte
        db.add(LigneDepot(
            depot_id=depot.id, produit_id=prod.id,
            quantite=qte, prix_unitaire=prod.prix_unitaire, sous_total=st
        ))

    depot.montant_total = total
    depot.quantite_totale = qte_totale

    db.add(Paiement(
        depot_id=depot.id,
        mode_paiement=random.choice(["especes", "mobile_money"]),
        reference=f"PAY-{random.randint(1000,9999)}",
        montant=total,
    ))

# 6. Notifications & Config
for a in agents:
    db.add(Notification(
        user_id=a.utilisateur.id,
        message="Bienvenue sur la plateforme ESSIVIVI-Sarl. Pensez à activer votre 2FA.",
        est_lue=False,
    ))

db.add(ConfigurationApp(parametre="devise", valeur="FCFA"))
db.add(ConfigurationApp(parametre="pays", valeur="Togo"))
db.commit()

print("✅ Base complète créée avec succès !")
print("Comptes de démo :")
print(" - Admin : admin@essivivi.com / admin123")
print(" - Agent : agent@essivivi.com / agent123")
db.close()
