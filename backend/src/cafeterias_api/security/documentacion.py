
"""Documentacion Swagger con recursos locales y CSP."""

from pathlib import Path
from secrets import token_urlsafe

from fastapi import FastAPI, Request
from fastapi.openapi.docs import (
    get_swagger_ui_html,
    get_swagger_ui_oauth2_redirect_html,
)
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles

DIRECTORIO_SWAGGER = (
    Path(__file__).resolve().parents[1]
    / "static"
    / "swagger"
)


def proteger_html(
    respuesta: HTMLResponse,
) -> HTMLResponse:
    """Autorizar unicamente el script interno mediante nonce."""

    nonce = token_urlsafe(32)

    contenido = respuesta.body.decode("utf-8").replace(
        "<script>",
        f'<script nonce="{nonce}">',
    )

    politica = "; ".join(
        [
            "default-src 'none'",
            f"script-src 'self' 'nonce-{nonce}'",
            "style-src 'self' 'unsafe-inline'",
            "img-src 'self' data:",
            "font-src 'self' data:",
            "connect-src 'self'",
            "object-src 'none'",
            "base-uri 'none'",
            "frame-ancestors 'none'",
            "form-action 'self'",
        ]
    )

    return HTMLResponse(
        content=contenido,
        headers={
            "Content-Security-Policy": politica,
            "Cache-Control": "no-store",
        },
    )


def configurar_documentacion_segura(
    aplicacion: FastAPI,
) -> None:
    """Conservar Swagger sin depender de recursos externos."""

    aplicacion.mount(
        "/static/swagger",
        StaticFiles(directory=DIRECTORIO_SWAGGER),
        name="swagger_static",
    )

    @aplicacion.get(
        "/docs",
        include_in_schema=False,
        response_class=HTMLResponse,
    )
    async def swagger_seguro(request: Request):
        prefijo = request.scope.get("root_path", "").rstrip("/")
        base = f"{prefijo}/static/swagger"

        respuesta = get_swagger_ui_html(
            openapi_url=f"{prefijo}{aplicacion.openapi_url}",
            title=f"{aplicacion.title} - Swagger UI",
            swagger_js_url=f"{base}/swagger-ui-bundle.js",
            swagger_css_url=f"{base}/swagger-ui.css",
            swagger_favicon_url=f"{base}/favicon-32x32.png",
            oauth2_redirect_url=f"{prefijo}/docs/oauth2-redirect",
            swagger_ui_parameters={
                "validatorUrl": None,
                "persistAuthorization": False,
            },
        )

        return proteger_html(respuesta)

    @aplicacion.get(
        "/docs/oauth2-redirect",
        include_in_schema=False,
        response_class=HTMLResponse,
    )
    async def swagger_oauth2_redirect():
        return proteger_html(
            get_swagger_ui_oauth2_redirect_html()
        )
