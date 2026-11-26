### Compatibilidad con datos reales

La implementación actual de MongoDB y Matplotlib se validó mediante 100,000 eventos sintéticos reproducibles. El generador contiene dos campus de demostración y tres tipos de evento.

Las agregaciones y gráficas admiten dinámicamente más campus presentes en los documentos, lo que permite representar los tres campus universitarios sin modificar la lógica de visualización.

Sin embargo, la incorporación de datos reales requerirá definir un contrato de eventos con el equipo. Será necesario admitir los UUID utilizados en PostgreSQL, incorporar nuevos tipos de evento de forma controlada, normalizar fechas y estados, y evitar colisiones entre identificadores procedentes de diferentes fuentes.

La captura de eventos reales desde Flutter y FastAPI todavía no está implementada. MongoDB se utiliza para el análisis de eventos y no sustituye PostgreSQL como fuente principal de productos, establecimientos y pedidos.

Los resultados actuales se consideran evidencia académica del procesamiento y análisis de datos sintéticos, no indicadores reales del uso de cafeterías universitarias.