
from fastapi import FastAPI

from cafeterias_api.routers import (
    administracion,
    autenticacion,
    categorias,
    foros,
    health,
    imagenes,
    indicadores,
    organizacion,
    pedidos,
    pedidos_gestor,
    productos,
    responsables,
)
from cafeterias_api.security.auditoria import configurar_auditoria
from cafeterias_api.security.cors import configurar_cors
from cafeterias_api.security.documentacion import (
    configurar_documentacion_segura,
)
from cafeterias_api.security.manejadores_auditoria import (
    configurar_manejadores_auditoria,
)
from cafeterias_api.security.respuestas import (
    configurar_respuestas_seguras,
)

app = FastAPI(
    title="API Cafeterías UAA",
    description="Backend del sistema de cafeterías universitarias",
    version="0.1.0",
    docs_url=None,
    # El proyecto usa su propia auditoria; desactivar telemetria nativa evita
    # errores por incompatibilidad de firmas en OpenTelemetry/fastapi.
    telemetry={"tracing": False, "metrics": False, "logs": False, "auto_configure": False},
)

configurar_auditoria()
configurar_manejadores_auditoria(app)
configurar_cors(app)
configurar_respuestas_seguras(app)
configurar_documentacion_segura(app)

app.include_router(health.router)
app.include_router(organizacion.router)
app.include_router(productos.router)
app.include_router(autenticacion.router)
app.include_router(administracion.router)
app.include_router(categorias.router)
app.include_router(pedidos.router)
app.include_router(foros.router)
app.include_router(responsables.router)
app.include_router(imagenes.router)
app.include_router(indicadores.router)
app.include_router(pedidos_gestor.router)
