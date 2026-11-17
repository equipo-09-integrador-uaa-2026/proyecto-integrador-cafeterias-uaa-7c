
from abc import ABC, abstractmethod
from dataclasses import dataclass


@dataclass(kw_only=True, slots=True)
class Usuario(ABC):
    id_usuario: int
    nombre: str
    correo: str
    correo_verificado: bool = False

    @abstractmethod
    def puede_gestionar(self, id_establecimiento: int) -> bool:
        """Determina si puede gestionar un establecimiento."""


@dataclass(kw_only=True, slots=True)
class Consumidor(Usuario):
    def puede_gestionar(self, id_establecimiento: int) -> bool:
        return False


@dataclass(kw_only=True, slots=True)
class GestorEstablecimiento(Usuario):
    id_establecimiento_asignado: int

    def puede_gestionar(self, id_establecimiento: int) -> bool:
        return self.id_establecimiento_asignado == id_establecimiento


@dataclass(kw_only=True, slots=True)
class AdministradorGeneral(Usuario):
    def puede_gestionar(self, id_establecimiento: int) -> bool:
        return True
