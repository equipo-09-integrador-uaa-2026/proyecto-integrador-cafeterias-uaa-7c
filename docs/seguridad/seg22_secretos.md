# GEN-20 y SEG-22: Secretos fuera del repositorio

## Política

- No se suben al repositorio contraseñas, tokens, llaves privadas, certificados, archivos `.env` ni datos personales reales.
- La configuración que cambia en cada equipo o que es secreta se guarda en un archivo `.env` local, que está ignorado por Git.
- El archivo `.env.example` contiene solo los nombres de las variables con valores de ejemplo. Para usarlo: `cp .env.example .env` y completar los valores reales.
- Los certificados TLS y las llaves SSH se generan localmente y no se versionan.
- No se comparten secretos con herramientas de IA, según la carta de acuerdo del equipo.

## Protección en `.gitignore`

El `.gitignore` excluye `.env*`, `*.pem`, `*.key`, `*.crt`, `*.jks` y `*.keystore`. Se agregó la excepción `!.env.example` para que la plantilla sí se versione.

## Revisión realizada (18/11/2026)

| Revisión | Comando | Resultado |
|---|---|---|
| Archivos de llaves, certificados o `.env` versionados actualmente | `git ls-files \| grep -i -E "\.pem$\|\.key$\|\.crt$\|id_rsa\|id_ed25519\|\.env$"` | Ninguno |
| Archivos de llaves, certificados o `.env` en todo el historial | `git log --all --name-only --format="" \| grep -i -E "\.pem$\|\.key$\|\.crt$\|\.env$\|id_rsa\|id_ed25519" \| sort -u` | Ninguno |
| Commits que agregaron o quitaron una llave privada | `git log --all --oneline -G "-----BEGIN [A-Z ]*PRIVATE KEY-----"` | Ninguno. La búsqueda simple `-S "PRIVATE KEY"` solo encuentra este documento, porque menciona el texto en la descripción del comando. |
| Variables de entorno leídas por el backend | `git grep -n -i -E "getenv\|environ" -- backend` | Ninguna; el backend aún no usa configuración externa |
| Archivos que mencionan contraseñas, secretos o tokens | `git grep -l -i -E "password\|secret\|token\|private key"` | 13 archivos revisados manualmente |

### Resultado de la revisión manual

- Los documentos de seguridad solo describen configuraciones (por ejemplo, `PasswordAuthentication=no`) y contienen nombres de usuario y llaves públicas, que no son secretos.
- Los scripts SQL de pruebas usan el valor `hash_ficticio` en lugar de contraseñas reales.
- No se encontraron contraseñas, tokens ni llaves privadas reales.

## Pendientes

- Cuando el backend se conecte a PostgreSQL y se configure Docker (GEN-42), las credenciales deberán leerse desde `.env` y nunca escribirse en el código.
- Repetir esta revisión antes de cada entrega.