#!/usr/bin/env bash
# Ejecutar con el servicio recién levantado y sin otras pestañas en el puerto 8080.
set -euo pipefail
cd "$(dirname "$0")/.."
web=agendaturnos-web
base=http://localhost:8080
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

muestra() {
  echo "$(date -u '+%H:%M:%S UTC')   $1"
  docker stats --no-stream "$web" --format '{{.ID}} | {{.CPUPerc}} | {{.MemUsage}} | {{.NetIO}} | {{.BlockIO}} | {{.PIDs}}'
}

# Las tres lecturas se toman en el mismo contenedor. No hay sondeos en el reposo.
echo 'ID | CPU | Memoria / límite | Red | Bloque | PIDs'
muestra 'Inicio'
for i in {1..25}; do
  codigo=$(curl -4 -sS --max-time 5 -A S8-carga -o "$tmp/index.html" -w '%{http_code}' "$base/")
  [[ "$codigo" == 200 ]]
  cmp site/index.html "$tmp/index.html"
done
muestra 'Después de 25 solicitudes'
sleep 15
muestra 'Tras 15 s de reposo'

# El 404 se provoca adrede una vez. Cualquier otro estado indica un fallo.
for ruta in / /verificacion.html /inexistente-s8.html; do
  codigo=$(curl -4 -sS --max-time 5 -A S8-rutas -o "$tmp/cuerpo" -w '%{http_code}' "$base$ruta")
  echo "GET $ruta HTTP $codigo"
  case "$ruta" in
    /) [[ "$codigo" == 200 ]] && cmp site/index.html "$tmp/cuerpo" || exit 1 ;;
    /verificacion.html)
      [[ "$codigo" == 200 ]]
      grep -F AGENDATURNOS_OK "$tmp/cuerpo"
      ;;
    *) [[ "$codigo" == 404 ]] ;;
  esac
done
docker inspect --format 'Activo={{.State.Running}} Reinicios={{.RestartCount}}' "$web"
docker logs "$web" 2>&1 | tee "$tmp/nginx.log"
test "$(grep -c 'GET / HTTP/.*" 200 .*"S8-carga"' "$tmp/nginx.log")" -eq 25
