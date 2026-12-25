#!/bin/bash
# Arranca el juego como lo hace quien juega (las demas pruebas entran entrenando, y por ahi no se ve lo que falla en la carga) en cada isla y con cada cosa que se
# puede pedir en la direccion. Mira que no haya errores y que salgan los enemigos que tocan. uso: pruebas/arranca.sh [solo los que contengan esto]
cd "$(dirname "$0")/.." || exit 1; MAL=0; T=$(mktemp -d)
while IFS='|' read -r PIDE TOCAN; do
  [ -n "$TOCAN" ] || continue
  [ -z "$1" ] || [[ "$PIDE" == *$1* ]] || continue
  L="$T/log.txt"; D=$(mktemp -d)
  XDG_DATA_HOME="$D" PIDE="$PIDE" timeout ${TOPE:-400} nice -n 5 godot --headless --path . --fixed-fps 60 --quit-after "${CUADROS:-1500}" 2>&1 < /dev/null | head -c ${TOPE_LOG:-200000000} > "$L"
  E=$(grep -E "^(SCRIPT )?ERROR|^USER ERROR" "$L" | grep -vE "leaked|never freed|still in use|Pages in use|Unreferenced static string|ALSA|audio|shutdown_adb" | sort -u | head -3 | cut -c1-160)
  python3 pruebas/arranca.py "$L" "$PIDE" "$TOCAN" "$E" || MAL=$((MAL + 1))
done <<'FIN'
|10
nivel=100&velocidad=10|10
abordaje=1|10
bots=2&marines=1&frutas=idolo,azar|3
sitio=casa&puntos=900|10
marines=3|3
piratas=0|0
isla=socaire|3
isla=migas|7
isla=migas&nivel=3&sitio=cofre|7
isla=cascabel|9
isla=cascabel&nivel=7&sitio=cofre|9
isla=cascabel&nivel=7&sitio=plaza|9
isla=faro_tuerto|6
isla=faro_tuerto&nivel=5&sitio=cofre|6
isla=faro_tuerto&nivel=5&sitio=faro|6
isla=luna_nacar|10
isla=luna_nacar&nivel=11&sitio=cofre|10
isla=luna_nacar&nivel=11&sitio=plaza|10
isla=luna_nacar&nivel=11&sitio=carta|10
isla=cuartilla|9
isla=cuartilla&nivel=14&sitio=cofre|9
isla=cuartilla&nivel=14&sitio=plaza|9
isla=modorra|8
isla=modorra&nivel=10&sitio=cofre|8
isla=quilla_vieja|10
isla=quilla_vieja&nivel=15&sitio=cofre|10
isla=quilla_vieja&nivel=15&sitio=plaza|10
isla=quilla_vieja&nivel=15&sitio=quilla|10
isla=fuerte_cerrojo|12
isla=fuerte_cerrojo&nivel=20&sitio=cofre|12
isla=fuerte_cerrojo&nivel=20&sitio=plaza|12
isla=fuerte_cerrojo&nivel=20&sitio=cadena|12
isla=candil|5
isla=candil&nivel=27&sitio=cofre|5
isla=ovillo|12
isla=ovillo&nivel=31&sitio=cofre|12
isla=ovillo&nivel=31&sitio=plaza|12
isla=cubilete|12
isla=cubilete&nivel=34&sitio=cofre|12
isla=cubilete&nivel=34&sitio=plaza|12
isla=yunque|12
isla=yunque&nivel=36&sitio=cofre|12
isla=yunque&nivel=36&sitio=plaza|12
isla=yunque&nivel=36&sitio=forro|12
isla=luna_cobre|12
isla=luna_cobre&nivel=43&sitio=cofre|12
isla=luna_cobre&nivel=43&sitio=plaza|12
isla=luna_cobre&nivel=43&sitio=cobre|12
isla=fuerte_aldaba|12
isla=fuerte_aldaba&nivel=49&sitio=cofre|12
isla=fuerte_aldaba&nivel=49&sitio=plaza|12
isla=fuerte_aldaba&nivel=49&sitio=aldaba|12
isla=sirga|11
isla=sirga&nivel=50&sitio=cofre|11
isla=sirga&nivel=50&sitio=plaza|11
isla=sirga&nivel=50&sitio=marcha|11
FIN
# y al zarpar de la isla en la que se abre la partida no se queda nada suyo en la siguiente
for i in $(sed -nE 's/^\t"([a-z_]+)": \{"nombre".*/\1/p' guiones/mundo/islas.gd); do
  [ -z "$1" ] || [[ "isla=$i" == *$1* ]] || continue
  L=$(XDG_DATA_HOME="$(mktemp -d)" PIDE="isla=$i" timeout 100 nice -n 5 godot --headless --path . --fixed-fps 60 -s pruebas/zarpa.gd 2>&1 < /dev/null | grep -E '^(OK|FALLO)' | head -1)
  echo "${L:-FALLO al irse de $i: no acaba}"; [[ "$L" == OK* ]] || MAL=$((MAL + 1))
done
[ "$MAL" = 0 ] && echo "RESULTADO TODO BIEN" || { echo "RESULTADO $MAL FALLOS"; exit 1; }
