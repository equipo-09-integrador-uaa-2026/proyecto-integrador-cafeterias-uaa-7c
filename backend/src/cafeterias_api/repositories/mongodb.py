
"""Repositorio para eventos analiticos en MongoDB."""

from pymongo import ASCENDING, MongoClient, UpdateOne

from cafeterias_api.schemas.eventos import EventoConsultaDocumento


class RepositorioEventosMongo:
    """Acceso desacoplado a la coleccion de eventos."""

    def __init__(
        self,
        uri: str,
        nombre_base: str = "cafeterias_uaa_analitica",
    ) -> None:
        if not uri.strip():
            raise ValueError("La URI de MongoDB es obligatoria")

        self._cliente = MongoClient(
            uri,
            serverSelectionTimeoutMS=5000,
        )

        self._coleccion = (
            self._cliente[nombre_base]["eventos_consulta"]
        )

    def verificar_conexion(self) -> None:
        """Comprobar que MongoDB responde."""
        self._cliente.admin.command("ping")

    def crear_indices(self) -> None:
        """Crear indices para identificacion y consultas."""

        self._coleccion.create_index(
            [("id_evento", ASCENDING)],
            unique=True,
            name="id_evento_unico",
        )

        self._coleccion.create_index(
            [
                ("id_campus", ASCENDING),
                ("tipo_evento", ASCENDING),
            ],
            name="campus_tipo_evento",
        )

    def cerrar(self) -> None:
        """Liberar los recursos del cliente."""
        self._cliente.close()

    def guardar_lote(
        self,
        documentos: list[dict],
    ) -> tuple[int, int]:
        """Validar documentos y guardarlos sin duplicar eventos."""

        if not documentos:
            return 0, 0

        # Validar TODO el lote antes de ejecutar escrituras.
        documentos_validados = [
            EventoConsultaDocumento.model_validate(
                documento
            ).model_dump()
            for documento in documentos
        ]

        operaciones = [
            UpdateOne(
                {"id_evento": documento["id_evento"]},
                {"$set": documento},
                upsert=True,
            )
            for documento in documentos_validados
        ]

        resultado = self._coleccion.bulk_write(
            operaciones,
            ordered=True,
        )

        return (
            resultado.upserted_count,
            resultado.matched_count,
        )

    def contar_eventos(self) -> int:
        """Contar los documentos de la coleccion."""
        return self._coleccion.count_documents({})

    def eventos_por_tipo(self) -> list[dict]:
        """Total de consultas agrupadas por tipo de evento."""

        pipeline = [
            {
                "$group": {
                    "_id": "$tipo_evento",
                    "total": {"$sum": 1},
                }
            },
            {"$sort": {"_id": 1}},
        ]

        return list(self._coleccion.aggregate(pipeline))

    def resultados_por_campus(self) -> list[dict]:
        """Calcular eventos totales y exitosos por campus."""

        pipeline = [
            {
                "$group": {
                    "_id": "$id_campus",
                    "total": {"$sum": 1},
                    "exitos": {
                        "$sum": {
                            "$cond": [
                                {"$eq": ["$resultado", "ok"]},
                                1,
                                0,
                            ]
                        }
                    },
                }
            },
            {"$sort": {"_id": 1}},
        ]

        return list(self._coleccion.aggregate(pipeline))

    def duracion_promedio_por_tipo(self) -> list[dict]:
        """Calcular tiempo promedio de consulta en milisegundos."""

        pipeline = [
            {
                "$group": {
                    "_id": "$tipo_evento",
                    "promedio_ms": {
                        "$avg": "$duracion_ms"
                    },
                }
            },
            {"$sort": {"_id": 1}},
        ]

        return list(self._coleccion.aggregate(pipeline))
