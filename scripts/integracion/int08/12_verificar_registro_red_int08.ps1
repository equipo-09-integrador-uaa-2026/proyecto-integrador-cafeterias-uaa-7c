# INT08 - Captura acotada de metadatos de la conexion real Ubuntu -> FastAPI.
$ErrorActionPreference = 'Stop'
Write-Host '===== INT08 P7: REGISTRO DE RED ====='
# The script is supplied through stdin, avoiding Windows/WSL path conversion.
$bash = @'
set -eu
command -v tcpdump >/dev/null
command -v curl >/dev/null
gateway=$(ip -4 route show default | awk 'NR==1 {print $3}')
iface=$(ip -4 route show default | awk 'NR==1 {print $5}')
[ -n "$gateway" ] && [ -n "$iface" ]
work=$(mktemp -d)
chmod 700 "$work"
trap 'rm -rf "$work"' EXIT
printf 'Interfaz: %s | Destino: %s:18001\n' "$iface" "$gateway"
# Capture only SYN/SYN-ACK metadata; no application payload or PCAP retained.
timeout 12 tcpdump -i "$iface" -nn -l -s 96 -c 2 "host $gateway and tcp port 18001 and (tcp[tcpflags] & tcp-syn != 0)" > "$work/meta" 2> "$work/status" &
cap=$!
sleep 2
if ! kill -0 "$cap" 2>/dev/null; then cat "$work/status"; exit 1; fi
http=$(curl --noproxy '*' -sS -o /dev/null -w '%{http_code}' --connect-timeout 3 --max-time 5 "http://$gateway:18001/health") || { wait "$cap" || true; exit 1; }
printf 'HTTP por puente autorizado: %s\n' "$http"
rc=0
wait "$cap" || rc=$?
cat "$work/meta"
cat "$work/status"
[ "$rc" -eq 0 ] && [ "$http" = 200 ]
[ "$(wc -l < "$work/meta")" -ge 2 ]
printf '\nRESULTADO: REGISTRO DE CONEXION REAL OK.\n'
if command -v suricata >/dev/null; then
  printf 'Suricata instalado: si\n'
  systemctl is-active suricata || true
else
  printf 'Suricata en Ubuntu: no detectado\n'
fi
printf 'IDS integrado: no acreditado por esta prueba. NFLOG no evaluado.\n'
printf 'Sin cambios en reglas, servicios o datos.\n'
'@
$bash = $bash -replace "`r", ''
$bash | wsl.exe -d Ubuntu -u root -- bash -s
if ($LASTEXITCODE -ne 0) { throw 'Registro de red no completado; revisar salida.' }
