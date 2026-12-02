
"""Limitacion temporal de intentos de autenticacion SEG-14."""

from collections import OrderedDict, deque
from collections.abc import Callable
from math import ceil
from threading import Lock
from time import monotonic

from fastapi import HTTPException, Request, status

from cafeterias_api.security.auditoria import (
    EventoSeguridad,
    OperacionSeguridad,
    ResultadoSeguridad,
    registrar_evento,
)

MAX_INTENTOS_LOGIN = 5
VENTANA_LOGIN_SEGUNDOS = 60
MAX_CLIENTES_REGISTRADOS = 10_000


class LimitadorAutenticacion:
    """Limitar intentos por cliente mediante una ventana movil."""

    def __init__(
        self,
        max_intentos: int = MAX_INTENTOS_LOGIN,
        ventana_segundos: int = VENTANA_LOGIN_SEGUNDOS,
        max_clientes: int = MAX_CLIENTES_REGISTRADOS,
        reloj: Callable[[], float] = monotonic,
    ) -> None:
        if min(
            max_intentos,
            ventana_segundos,
            max_clientes,
        ) <= 0:
            raise ValueError(
                "La configuracion del limitador debe ser positiva"
            )

        self._max_intentos = max_intentos
        self._ventana = ventana_segundos
        self._max_clientes = max_clientes
        self._reloj = reloj

        self._intentos: OrderedDict[
            str, deque[float]
        ] = OrderedDict()

        self._candado = Lock()

    def registrar_intento(self, cliente: str) -> int:
        """Devolver cero si se permite o segundos de espera."""

        with self._candado:
            ahora = self._reloj()
            limite = ahora - self._ventana

            # Eliminar clientes cuya ventana ya expiro.
            while self._intentos:
                clave, intentos = next(
                    iter(self._intentos.items())
                )

                if intentos[-1] > limite:
                    break

                del self._intentos[clave]

            if cliente not in self._intentos:
                # Evitar crecimiento ilimitado de memoria.
                if len(self._intentos) >= self._max_clientes:
                    return self._ventana

                self._intentos[cliente] = deque()

            intentos = self._intentos[cliente]

            # Eliminar intentos anteriores a la ventana.
            while intentos and intentos[0] <= limite:
                intentos.popleft()

            if len(intentos) >= self._max_intentos:
                espera = (
                    intentos[0]
                    + self._ventana
                    - ahora
                )

                return max(1, ceil(espera))

            intentos.append(ahora)

            self._intentos.move_to_end(cliente)

            return 0


limitador_login = LimitadorAutenticacion()


def verificar_limite_login(request: Request) -> None:
    """Rechazar solicitudes que superan el limite permitido."""

    cliente = (
        request.client.host
        if request.client is not None
        else "cliente-desconocido"
    )

    espera = limitador_login.registrar_intento(cliente)

    if espera == 0:
        return

    registrar_evento(
        EventoSeguridad.LIMITE_LOGIN_EXCEDIDO,
        ResultadoSeguridad.DENEGADO,
        operacion=OperacionSeguridad.LOGIN,
        codigo_http=429,
    )

    raise HTTPException(
        status_code=status.HTTP_429_TOO_MANY_REQUESTS,
        detail="Demasiados intentos. Intente nuevamente mas tarde.",
        headers={
            "Retry-After": str(espera),
            "Cache-Control": "no-store",
        },
    )
