# DAT-27 — Enmascarar o seudonimizar datos personales

**Materia:** Ingeniería de Datos I.  
**Fecha local de pruebas:** 29/11/2026.  
**Issue:** #106.  
**Rama:** `feature/dat27-enmascaramiento-datos`.

## Objetivo y alcance
Proteger datos personales usando datos sintéticos, vistas enmascaradas y mínimo privilegio. Se reutilizó PostgreSQL 18 en `cafeterias_uaa_dev` y MongoDB 8.0.38 en el contenedor `cafeterias-analitica-mongodb-1`. Se usaron el esquema independiente `dat27_lab` y la base `cafeterias_dat27_lab`. El modelo relacional revisado contiene nombre, correo, UUID y password_hash, pero no matrícula. No se añadió una matrícula ficticia al modelo. Los tres nombres y correos example.com de cada motor son sintéticos; los marcadores HASH_FICTICIO de PostgreSQL no son hashes de autenticación reales.

## Implementación
Las vistas `usuarios_protegidos` conservan la primera letra de nombre y correo, reemplazan el resto por asteriscos (incluido el dominio) y conservan campus. Se omiten UUID/_id y password_hash; MongoDB no contiene un campo de contraseña en los documentos sintéticos. Se eligió enmascaramiento, no generación de seudónimos ni anonimización irreversible. Ejemplo: Ana Prueba / ana.prueba@example.com → A***** / a*****@***** / Central.

En PostgreSQL se revocaron permisos de PUBLIC y de cafeterias_analitica sobre las tablas y vistas del esquema de prueba, y se otorgó USAGE del esquema y SELECT exclusivamente de la vista. Las pruebas utilizaron SET ROLE y RESET ROLE. El rol ya existía por DAT-24. En MongoDB se creó el rol lector_protegido_dat27 con acción find únicamente sobre la vista y una cuenta independiente cafeterias_dat27_lector con contraseña interactiva. Se utilizó autenticación real del lector. No se modificaron las cuentas existentes.

## Resultados
| ID | Resultado | Evidencias |
|---|---|---|
| P01 | Diagnóstico del esquema, conteo y privilegios; base analítica vacía según salida de terminal | 01–05, 20 |
| P02 | Tres filas y tres documentos sintéticos | 05–08, 21–23 |
| P03 | Vista PostgreSQL enmascarada, sin UUID ni hash | 24–25 |
| P04 | Permisos efectivos: true,true,false,false,false; lectura protegida autorizada; cuatro rechazos SQLSTATE 42501 | 26–32 |
| P05 | Vista MongoDB, rol y autenticación del lector, dos rechazos Unauthorized y agregación autorizada | 09–18 |
| P06 | Un registro por campus en ambos motores, hashes coincidentes y public.usuario permanece vacía | 08,18–19,23,33–36 |

### Integridad
- PostgreSQL: 3 filas antes y después; SHA-256 idéntico en evidencias 23 y 35. El hash incluye UUID aleatorios, por lo que puede variar en otra instalación.
- MongoDB: 3 documentos iniciales; hash de colección inicial/final `4499e4aaf753030dbdd8b96c322fdcba`; MD5 `917d4b56ec56d4ed2057074e4ac955e9`; UUID `42a03f5c-38dd-4ade-9317-c7dc565290d4` coincidente.
- public.usuario: 0 filas al inicio y al final. No se realizaron escrituras en esta tabla.
- Los hashes comprueban coincidencia de los datos de prueba, no anonimización ni cifrado.

## Evidencias y limitaciones
Se conservaron las 36 capturas originales en `docs/ingenieria/evidencias_ingenieria/issue_106/`, incluida la repetición del diagnóstico PostgreSQL (01 y 20). Las capturas de diagnóstico PostgreSQL muestran el resultado del último SELECT, no las salidas individuales de columnas y atributos de roles. La ausencia de colecciones en la base analítica original se constató en la salida de terminal compartida, no en una captura específica del ZIP. La evidencia 10 muestra find de la vista con administrador; no hay captura específica de find con lector, aunque su agregación autorizada sí está documentada (18). Los dos intentos iniciales de autenticación administrativa MongoDB fallaron y se resolvieron utilizando las variables de entorno existentes sin cambiar credenciales; no publicar dichas variables ni inspecciones completas del contenedor.

- Protección aplicada a estructuras sintéticas de laboratorio, no a todas las tablas, colecciones o nodos de producción.
- Enmascaramiento parcial: iniciales y campus pueden permitir inferencias; no es anonimización irreversible. No se implementaron seudónimos.
- PostgreSQL SET ROLE no demuestra autenticación independiente. MongoDB sí verificó autenticación del lector.
- No se comprobó la integración con FastAPI ni el acceso de todos los roles de aplicación. No se auditó exhaustivamente la exposición indirecta de metadatos.
- Las escrituras negativas usaron WHERE FALSE o un identificador inexistente para evitar cambios accidentales; ambas fueron rechazadas por permisos.
- Los cuatro scripts consolidados reproducen los bloques manuales y no se ejecutaron como archivos independientes. No repetir la instalación sobre un laboratorio existente. Las pruebas negativas deben ejecutarse por separado.
- No se acredita revisión independiente.

## Conclusión
Se obtuvieron seis grupos de pruebas satisfactorios dentro del alcance de laboratorio, con seis datos sintéticos, vistas enmascaradas, seis operaciones denegadas y coincidencia de los hashes iniciales y finales. La tabla original de usuarios permaneció vacía.
