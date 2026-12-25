#!/bin/bash
# Una fruta entera, en seco y en una sola orden: sus cinco habilidades y las comunes. Escribe solo lo que falla, y al final si ha salido limpia.
# uso: [CARPETA=<donde>] pruebas/fruta.sh <fruta> [prueba ...]      sin pruebas, todas: las suyas, bots, choque, relevo, costes, tapias, rompen, sonido, topes y derrumbe
# LARGO=1 pasa ademas caza.sh (llamadas a algo ya borrado) con las suyas y con bots.
cd "$(dirname "$0")/.." || exit 1
F=$1; shift
D=guiones/frutas/$F
[ -d "$D" ] || { echo "no hay fruta $F"; exit 1; }
export TMPDIR=${CARPETA:-${TMPDIR:-/tmp}}; mkdir -p "$TMPDIR"
# en el orden de sus botones: el de fruta_<fruta>.gd
SUYAS=$(for c in $(sed -n '/func tecnicas/,$p' "$D/fruta_$F.gd" | grep -oE '[A-Z][A-Za-z]+\.new\(\)' | sed 's/\.new()//'); do grep -rlE "^class_name $c\$" "$D" | head -1 | xargs grep -hoE 'super\("[a-z]+"' | head -1 | sed 's/super("//; s/"//'; done)
TODAS="$* "; [ $# -gt 0 ] || TODAS="$SUYAS bots choque relevo costes tapias rompen sonido topes derrumbe"
MAL=0; T0=$(date +%s)
C=$(pruebas/compila.sh | grep -E "ERROR|NO COMPILA|REPETIDA|MAL"); [ -z "$C" ] || { echo "$C" | cut -c1-220; exit 1; }
for p in $TODAS; do
	t=$(date +%s)
	if [ ! -f "pruebas/prueba_$p.gd" ]; then echo "FALTA   $p: no tiene prueba"; MAL=$((MAL + 1)); continue; fi
	S=$(FRUTA=$F PARTES=$([ "$p" = derrumbe ] && echo toque) pruebas/seco.sh "$p" 2>&1)
	L=$TMPDIR/seco-$(basename "$PWD")-$p.log
	E=$(grep -c "SCRIPT ERROR" "$L"); B=$(grep -c "^OK" "$L"); X=$(grep -c "^FALLO" "$L"); R=$(grep -c "^RESULTADO TODO BIEN" "$L")
	if [ "$R" = 1 ] && [ "$E" = 0 ] && [ "$X" = 0 ]; then
		printf 'bien    %-13s %3d comprobaciones, %3d s\n' "$p" "$B" $(($(date +%s) - t))
	else
		MAL=$((MAL + 1))
		printf 'MAL     %-13s %d fallos, %d errores de guion, %s, %d s   %s\n' "$p" "$X" "$E" "$([ "$(grep -c '^RESULTADO' "$L")" = 0 ] && echo "no llega al final" || echo "acaba")" $(($(date +%s) - t)) "$L"
		grep -E "^FALLO" "$L" | cut -c1-330 | head -12
		grep -A2 "SCRIPT ERROR" "$L" | grep -vE '^--|GDScript backtrace' | awk '!v[$0]++' | cut -c1-200 | head -8
	fi
done
if [ -n "$LARGO" ]; then
	for p in $SUYAS bots; do FRUTA=$F pruebas/caza.sh "$p" || MAL=$((MAL + 1)); done
fi
echo "$F: $([ $MAL = 0 ] && echo LIMPIA || echo "$MAL MAL") ($(($(date +%s) - T0)) s)"
[ $MAL = 0 ]
