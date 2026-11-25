
from fastapi import FastAPI

from cafeterias_api.routers import (
    administracion,
    autenticacion,
    health,
    organizacion,
    productos,
)

app = FastAPI(
    title="API Cafeterías UAA",
    description="Backend del sistema de cafeterías universitarias",
    version="0.1.0",
)

app.include_router(health.router)
app.include_router(organizacion.router)
app.include_router(productos.router)
app.include_router(autenticacion.router)
app.include_router(administracion.router)
