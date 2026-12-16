#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
base="http://localhost:8080"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Se tolera una espera corta si Nginx aún no acepta conexiones.
comprobar() {
  local ruta=$1 archivo=$2 codigo
  codigo=$(curl -4 -sS --max-time 5 --retry 5 --retry-delay 1 --retry-connrefused \
    -o "$tmp/$archivo" -w '%{http_code}' "$base$ruta")
  echo "GET $base$ruta -> HTTP $codigo"
  [[ "$codigo" == 200 ]] || return 1

  # Un 200 también puede devolver una versión antigua o una página genérica.
  if ! cmp -s "site/$archivo" "$tmp/$archivo"; then
    echo "El contenido servido difiere de site/$archivo" >&2
    return 1
  fi
  test -s "$tmp/$archivo" || { echo "$archivo está vacío" >&2; return 1; }
}

comprobar / index.html
for texto in AgendaTurnos Especialidades Horarios 'Solicitar hora' 'verificacion.html'; do
  grep -Fqi "$texto" "$tmp/index.html" || { echo "Falta $texto" >&2; exit 1; }
done
comprobar /estilos.css estilos.css
comprobar /verificacion.html verificacion.html
grep -F 'AGENDATURNOS_OK' "$tmp/verificacion.html" || {
  echo 'Falta AGENDATURNOS_OK en verificacion.html' >&2
  exit 1
}
echo 'Los tres recursos corresponden a la versión del proyecto.'
