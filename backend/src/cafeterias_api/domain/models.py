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

    @staticmethod
    def _validar_precio(valor: object) -> None:
        """Proteger la invariante monetaria del alimento."""

        if not isinstance(valor, Decimal):
            raise TypeError("El precio debe ser Decimal")

        if not valor.is_finite():
            raise ValueError("El precio debe ser finito")

        if valor < 0:
            raise ValueError("El precio no puede ser negativo")

        if valor != valor.quantize(Decimal("0.01")):
            raise ValueError(
                "El precio debe tener como maximo dos decimales"
            )

    def __setattr__(self, nombre: str, valor: object) -> None:
        """Validar el precio al asignarlo, no solo al construir."""

        if nombre == "precio":
            self._validar_precio(valor)

        object.__setattr__(self, nombre, valor)

    def __post_init__(self) -> None:
        self._validar_precio(self.precio)

    def calcular_subtotal(self, cantidad: int) -> Decimal:
        if type(cantidad) is not int or cantidad <= 0:
            raise ValueError("La cantidad debe ser un entero positivo")

        return self.precio * cantidad
