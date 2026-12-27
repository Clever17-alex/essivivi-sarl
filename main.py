from fastapi import FastAPI, WebSocket, WebSocketDisconnect
from fastapi.staticfiles import StaticFiles
from fastapi.responses import FileResponse
from fastapi.middleware.cors import CORSMiddleware

from app.database import Base, engine
from app.routers import auth, admin, agent
from app.websocket_manager import manager

# Création automatique des tables
Base.metadata.create_all(bind=engine)

app = FastAPI(
    title="ESSIVIVI-Sarl API",
    description="Plateforme de gestion des dépôts de boissons — Web & Mobile",
    version="2.0.0",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(auth.router)
app.include_router(admin.router)
app.include_router(agent.router)


@app.get("/", include_in_schema=False)
def index():
    return FileResponse("templates/login.html")


@app.websocket("/ws/dashboard")
async def websocket_dashboard(websocket: WebSocket):
    await manager.connect(websocket)
    try:
        while True:
            # Garde la connexion ouverte ; on peut recevoir un ping
            await websocket.receive_text()
    except WebSocketDisconnect:
        manager.disconnect(websocket)


app.mount("/static", StaticFiles(directory="static"), name="static")
