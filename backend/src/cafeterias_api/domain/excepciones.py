
class ErrorDominio(Exception):
    """Clase base para los errores de negocio del sistema."""


class ProductoNoEncontrado(ErrorDominio):
    """El producto solicitado no existe en el catálogo."""


class AlimentoNoDisponible(ErrorDominio):
    """El producto no está disponible para realizar un pedido."""


class CafeteriaCerrada(ErrorDominio):
    """La cafetería no admite pedidos en este momento."""


class PermisoDenegado(ErrorDominio):
    """El usuario no puede administrar este establecimiento."""
