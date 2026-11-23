from uuid import UUID

from pydantic import BaseModel, ConfigDict


class CampusRespuesta(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id_campus: int
    nombre: str


class CafeteriaRespuesta(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id_cafeteria: int | UUID
    id_campus: int
    nombre: str


class EstablecimientoRespuesta(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    id_establecimiento: int | UUID
    id_cafeteria: int | UUID
    id_campus: int
    nombre: str
