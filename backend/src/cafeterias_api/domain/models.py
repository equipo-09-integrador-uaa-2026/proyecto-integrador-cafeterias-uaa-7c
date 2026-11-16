
from dataclasses import dataclass
from decimal import Decimal


@dataclass(slots=True)
class Campus:
    id_campus: int
    nombre: str


@dataclass(slots=True)
class Cafeteria:
    id_cafeteria: int
    id_campus: int
    nombre: str


@dataclass(slots=True)
class Establecimiento:
    id_establecimiento: int
    id_cafeteria: int
    id_campus: int
    nombre: str


@dataclass(slots=True)
class Alimento:
    id_producto: int
    id_establecimiento: int
    id_campus: int
    nombre: str
    precio: Decimal
    disponible: bool = True
    ingredientes: tuple[str, ...] = ()

    def __post_init__(self) -> None:
        if self.precio < 0:
            raise ValueError("El precio no puede ser negativo")

    def calcular_subtotal(self, cantidad: int) -> Decimal:
        if cantidad <= 0:
            raise ValueError("La cantidad debe ser positiva")

        return self.precio * cantidad
