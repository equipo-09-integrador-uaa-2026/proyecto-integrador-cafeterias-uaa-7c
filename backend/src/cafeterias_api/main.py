
from fastapi import FastAPI

app = FastAPI(
    title="API Cafeterías UAA",
    description="Backend del sistema de cafeterías universitarias",
    version="0.1.0"
)


@app.get("/health", tags=["Estado"])
def verificar_estado() -> dict[str, str]:
    return {
        "estado": "ok",
        "modo": "demostracion",
        "persistencia": "no_configurada"
    }
