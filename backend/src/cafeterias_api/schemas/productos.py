
from pydantic import BaseModel, Field

from cafeterias_api.domain.models import Alimento


class ProductoRespuesta(BaseModel):
    id_producto: int
    id_establecimiento: int
    id_campus: int
    nombre: str
    precio_centavos: int = Field(ge=0)
    disponible: bool
    ingredientes: list[str]


def convertir_producto(alimento: Alimento) -> ProductoRespuesta:
    return ProductoRespuesta(
        id_producto=alimento.id_producto,
        id_establecimiento=alimento.id_establecimiento,
        id_campus=alimento.id_campus,
        nombre=alimento.nombre,
        precio_centavos=int(alimento.precio * 100),
        disponible=alimento.disponible,
        ingredientes=list(alimento.ingredientes),
    )
