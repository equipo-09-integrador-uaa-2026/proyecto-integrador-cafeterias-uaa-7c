"""Contrato de imagenes Matplotlib para el panel ADMIN_GENERAL."""

from pydantic import BaseModel, ConfigDict, Field


class GraficasAnalisisCatalogo(BaseModel):
    model_config = ConfigDict(extra="forbid")

    establecimientos_por_campus: str
    disponibilidad_menu_por_campus: str
    precio_promedio_por_campus: str


class AnalisisCatalogoRespuesta(BaseModel):
    model_config = ConfigDict(extra="forbid")

    total_campus: int = Field(ge=0)
    total_establecimientos_activos: int = Field(ge=0)
    total_productos_menu: int = Field(ge=0)
    graficas: GraficasAnalisisCatalogo
