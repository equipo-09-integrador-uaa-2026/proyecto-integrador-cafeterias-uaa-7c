
from fastapi import APIRouter

router = APIRouter(tags=["Estado"])


@router.get("/health")
def verificar_estado() -> dict[str, str]:
    return {
        "estado": "ok",
        "modo": "demostracion",
        "persistencia": "no_configurada",
    }
