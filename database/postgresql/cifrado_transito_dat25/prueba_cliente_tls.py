"""DAT-25: cliente de prueba en la red Docker DAT-17. No almacena credenciales."""
from getpass import getpass
import psycopg


def main():
    with psycopg.connect(host="n1", port=5432, dbname="dat17_lab", user="dat17",
                         password=getpass("Contrasena PostgreSQL: "),
                         sslmode="verify-full", sslrootcert="/tmp/root.crt",
                         gssencmode="disable") as conexion:
        resultado = conexion.execute(
            "SELECT ssl, version, cipher, bits FROM pg_stat_ssl WHERE pid = pg_backend_pid()"
        ).fetchone()
        print(resultado)
        if not resultado or not resultado[0]:
            raise RuntimeError("Conexion no cifrada")


if __name__ == "__main__":
    main()
