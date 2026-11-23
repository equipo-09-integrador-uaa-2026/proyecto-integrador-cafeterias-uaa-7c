from dataclasses import dataclass
from decimal import Decimal
from uuid import UUID


@dataclass(slots=True)
class Campus:
    id_campus: int
    nombre: str


@dataclass(slots=True)
class Cafeteria:
    id_cafeteria: int | UUID
    id_campus: int
    nombre: str


@dataclass(slots=True)
class Establecimiento:
    id_establecimiento: int | UUID
    id_cafeteria: int | UUID
    id_campus: int
    nombre: str


@dataclass(slots=True)
class Alimento:
    id_producto: int | UUID
    id_establecimiento: int | UUID
    id_campus: int
    nombre: str
    precio: Decimal
    disponible: bool = True
    ingredientes: tuple[str, ...] = ()
    descripcion: str = ""
    alergenos: str = ""
    imagen_url: str | None = None

    def __post_init__(self) -> None:
        if not isinstance(self.precio, Decimal):
            raise TypeError("El precio debe ser Decimal")

        if not self.precio.is_finite():
            raise ValueError("El precio debe ser finito")

        if self.precio < 0:
            raise ValueError("El precio no puede ser negativo")

        if self.precio != self.precio.quantize(Decimal("0.01")):
            raise ValueError("El precio debe tener como maximo dos decimales")

    def calcular_subtotal(self, cantidad: int) -> Decimal:
        if type(cantidad) is not int or cantidad <= 0:
            raise ValueError("La cantidad debe ser un entero positivo")

        return self.precio * cantidad
