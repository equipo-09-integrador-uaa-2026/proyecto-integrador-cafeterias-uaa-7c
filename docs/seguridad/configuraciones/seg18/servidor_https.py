from functools import partial
from http.server import HTTPServer, SimpleHTTPRequestHandler
import ssl

BASE = "/tmp/seg18-lab"

handler = partial(
    SimpleHTTPRequestHandler,
    directory=f"{BASE}/servicios"
)

server = HTTPServer(("10.218.2.2", 443), handler)

context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
context.minimum_version = ssl.TLSVersion.TLSv1_3

context.load_cert_chain(
    certfile=f"{BASE}/tls/seg18.crt",
    keyfile=f"{BASE}/tls/seg18.key"
)

server.socket = context.wrap_socket(
    server.socket,
    server_side=True
)

print("SEG18 - Servidor HTTPS en 10.218.2.2:443", flush=True)

try:
    server.serve_forever()
except KeyboardInterrupt:
    print("Servidor HTTPS detenido")
finally:
    server.server_close()
