#!/bin/bash
# Arranca el juego como lo hace quien juega (las demas pruebas entran entrenando, y por ahi no se ve lo que falla en la carga) en cada isla y con cada cosa que se
# puede pedir en la direccion. Mira que no haya errores y que salgan los enemigos que tocan. uso: pruebas/arranca.sh [solo los que contengan esto]
cd "$(dirname "$0")/.." || exit 1; MAL=0; T=$(mktemp -d)
while IFS='|' read -r PIDE TOCAN; do
  [ -n "$TOCAN" ] || continue
  [ -z "$1" ] || [[ "$PIDE" == *$1* ]] || continue
  L="$T/log.txt"; D=$(mktemp -d)
  XDG_DATA_HOME="$D" PIDE="$PIDE" timeout 200 nice -n 5 godot --headless --path . --fixed-fps 60 --quit-after "${CUADROS:-1500}" 2>&1 < /dev/null | head -c ${TOPE_LOG:-200000000} > "$L"
  E=$(grep -E "^(SCRIPT )?ERROR|^USER ERROR" "$L" | grep -vE "leaked|never freed|still in use|Pages in use|ALSA|audio|shutdown_adb" | sort -u | head -3 | cut -c1-160)
  python3 pruebas/arranca.py "$L" "$PIDE" "$TOCAN" "$E" || MAL=$((MAL + 1))
done <<'FIN'
|3
nivel=100&velocidad=10|3
bots=2&marines=1&frutas=idolo,azar|3
isla=socaire|0
isla=migas|0
isla=migas&sitio=cofre|2
isla=cascabel|0
isla=cascabel&nivel=7&sitio=dueno|4
isla=cascabel&nivel=7&sitio=dueno&dueno=0|3
isla=cascabel&sitio=cofre|4
isla=faro_tuerto|0
isla=faro_tuerto&sitio=cofre|2
isla=faro_tuerto&sitio=faro|2
isla=luna_nacar|0
isla=luna_nacar&sitio=cofre|4
isla=luna_nacar&nivel=10&sitio=dueno|4
isla=luna_nacar&nivel=10&sitio=carta|4
isla=cuartilla|0
isla=cuartilla&sitio=cofre|4
isla=cuartilla&nivel=14&sitio=dueno|4
isla=cuartilla&nivel=14&sitio=dueno&dueno=0|3
isla=modorra|0
isla=modorra&sitio=cofre|3
isla=modorra&nivel=10|0
isla=quilla_vieja|0
isla=quilla_vieja&sitio=cofre|4
isla=quilla_vieja&nivel=15&sitio=dueno|4
isla=quilla_vieja&nivel=15&sitio=quilla|4
isla=quilla_vieja&nivel=15&sitio=dueno&dueno=0|3
isla=fuerte_cerrojo|0
isla=fuerte_cerrojo&sitio=cofre|5
isla=fuerte_cerrojo&nivel=20&sitio=dueno|5
isla=fuerte_cerrojo&nivel=20&sitio=cadena|5
isla=candil|0
isla=candil&sitio=cofre|0
isla=ovillo|0
isla=ovillo&sitio=cofre|5
isla=ovillo&nivel=31&sitio=dueno|5
isla=ovillo&nivel=31&sitio=dueno&dueno=0|4
isla=yunque|0
isla=yunque&sitio=cofre|4
isla=yunque&nivel=36&sitio=-9,-22|4
isla=yunque&nivel=36&sitio=forro|4
FIN
# y al zarpar de la isla en la que se abre la partida no se queda nada suyo en la siguiente
for i in $(sed -nE 's/^\t"([a-z_]+)": \{"nombre".*/\1/p' guiones/mundo/islas.gd); do
  [ -z "$1" ] || [[ "isla=$i" == *$1* ]] || continue
  L=$(XDG_DATA_HOME="$(mktemp -d)" PIDE="isla=$i" timeout 100 nice -n 5 godot --headless --path . --fixed-fps 60 -s pruebas/zarpa.gd 2>&1 < /dev/null | grep -E '^(OK|FALLO)' | head -1)
  echo "${L:-FALLO al irse de $i: no acaba}"; [[ "$L" == OK* ]] || MAL=$((MAL + 1))
done
[ "$MAL" = 0 ] && echo "RESULTADO TODO BIEN" || { echo "RESULTADO $MAL FALLOS"; exit 1; }
