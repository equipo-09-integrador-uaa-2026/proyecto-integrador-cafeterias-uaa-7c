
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


class EstablecimientoNoDisponible(ErrorDominio):
    """El establecimiento no existe o esta inactivo."""


class ProductosPedidoInvalidos(ErrorDominio):
    """El carrito contiene productos invalidos para el establecimiento."""


class ProductoPedidoNoDisponible(ErrorDominio):
    """Un producto del carrito no se encuentra disponible."""

class PedidoNoEncontrado(ErrorDominio):
    """El pedido no existe o no pertenece al usuario."""

class TransicionPedidoInvalida(ErrorDominio):
    """El cambio solicitado no esta permitido desde el estado actual."""