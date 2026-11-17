
from fastapi import FastAPI

from cafeterias_api.routers import health, productos

app = FastAPI(
    title="API Cafeterías UAA",
    description="Backend del sistema de cafeterías universitarias",
    version="0.1.0",
)

app.include_router(health.router)
app.include_router(productos.router)
