#!/bin/bash
# todas las pruebas sin pantalla, de tres en tres (P=2, de dos en dos): unos diez minutos. uso: [P=n] pruebas/repaso.sh [nombres...]
# isla@migas: la prueba `isla` con ISLA=migas. Sin nombres pasa una por cada isla hecha
# Las de los jefes (guiones/duenos/) no pasan: ya no salen en ninguna isla
# Unas pocas comprueban cosas que solo existen al dibujar y fallan aqui aunque todo este bien: repitelas con pruebas/corre.sh
cd "$(dirname "$0")/.." || exit 1
export S=${SAL:-${TMPDIR:-/tmp}/repaso-$(basename "$PWD")}; mkdir -p "$S"
L=("$@"); [ ${#L[@]} = 0 ] && L=($(ls pruebas/prueba_*.gd | sed 's#pruebas/prueba_##; s#\.gd##' | grep -vE '^(muerte|bots|pendulo|pendulo_fotos|costes|gasto|tapias|relevo|sitios|portada|ritmo|alcaide|cabo|capitana|comandante|crupier|duelo|encuadernadora|herrera|minero|puerta|sastra|sereno)$') )
[ $# = 0 ] && L=(tapias relevo $(for i in islas/*/datos.gd; do echo "isla@$(basename "$(dirname "$i")")"; done) $(printf '%s\n' "${L[@]}" | grep -vx isla))   # las que pasan por las 17 frutas tardan minutos: primero, para que vayan a la vez que las demas
printf '%s\n' "${L[@]}" | xargs -P "${P:-3}" -I{} bash -c 'N={}; [ "${N#*@}" = "$N" ] || export ISLA=${N#*@}; timeout ${TOPE:-1700} godot --headless --path . --fixed-fps 60 -- --escenario ${N%@*} $S/{} 2>&1 | head -c ${TOPE_LOG:-200000000} > $S/{}.log; echo "${PIPESTATUS[0]}" > $S/{}.cod'
mal=0
for n in "${L[@]}"; do
  b=$(grep -c '^OK' $S/$n.log); f=$(grep -c '^FALLO' $S/$n.log); e=$(grep -c 'SCRIPT ERROR' $S/$n.log)
  echo "$n: $b bien, $f fallos, $e errores, salida $(cat $S/$n.cod)"
  [ "$f$e" != 00 ] && { mal=1; grep '^FALLO' $S/$n.log | cut -c1-230; grep -A2 'SCRIPT ERROR' $S/$n.log | cut -c1-200 | sort | uniq -c | sort -rn | sed -n 1,4p; }
done
exit $mal
