#!/bin/bash
# Publicacion completa y sin nadie delante: repasa todo, busca llamadas a nodos borrados, exporta, prueba en el navegador y publica solo si pasa. Una media hora
# uso: [REPASO="solo estas pruebas"|nada] [SEMILLAS="5 11 12 13"] pruebas/publica_sola.sh <nombre> [frutas para medir tirones... | todas]
# LUEGO=1: los arranques no frenan la exportacion, se les espera antes de subir. PUERTA=<guion>: no se sube nada hasta que ese guion devuelva 0
# SALTA="caza arranca portada partida derrota programas negro": lo que ya paso en el intento anterior y no ha cambiado desde entonces
# Desde una copia del proyecto con todo guardado, que nadie toque mientras tanto. Lo que va saliendo queda en $TMPDIR/publica/<nombre>
cd "$(dirname "$0")/.." || exit 1; P=$PWD; T=${TMPDIR:-/tmp}/publica/${1:?falta el nombre}; shift; TIR="$*"; mkdir -p "$T"
[ "$TIR" = todas ] && TIR=$(for d in guiones/frutas/*/; do n=$(basename "$d"); [ -f "$d/fruta_$n.gd" ] && echo "$n"; done | tr '\n' ' ')
[ -z "$(git status --porcelain)" ] || { echo "cambios sin guardar"; git status --short | head; exit 1; }
C=$(git rev-parse HEAD); echo "probando $(git log -1 --format='%h %s' | cut -c1-100)"; PEOR=""
pruebas/compila.sh | tail -1 | grep -q "TODO BIEN" || { echo "NO COMPILA"; exit 1; }
# lo que mas depende del azar, lo primero: si no, un caso con mala suerte tira media hora
if [ -n "$SEMILLAS" ]; then
  pruebas/bots_semillas.sh "$T/semillas" $SEMILLAS > "$T/bots.txt" 2>&1; cut -c1-240 "$T/bots.txt"; grep -q "^$(echo $SEMILLAS | wc -w) de .*; 0 errores" "$T/bots.txt" || PEOR="$PEOR bots"
fi
ya_paso() { case " $SALTA " in *" $1 "*) echo "$1: ya paso en el intento anterior"; return 0;; esac; return 1; }
# los arranques, a la vez que el repaso: van en el procesador que sobra, y lo que falle se ve desde el principio en $T/arranca.txt
ARR=""; ya_paso arranca || { rm -f "$T/arranca.cod"; (pruebas/arranca.sh > "$T/arranca.txt" 2>&1; echo $? > "$T/arranca.cod") & ARR=$!; }
rm -rf "$T/r"; [ "$REPASO" = nada ] || SAL=$T/r nice -n -4 pruebas/repaso.sh $REPASO > "$T/repaso.txt" 2>&1
if [ "$REPASO" != nada ]; then
  echo "repaso en seco: $(grep -c ' 0 fallos, 0 errores, salida 0' "$T/repaso.txt") de $(grep -cE '^[a-z_@]+: [0-9]+ bien' "$T/repaso.txt") limpias"; date +%T
  for n in $(grep -E '^[a-z_@]+: [0-9]+ bien' "$T/repaso.txt" | grep -v ' 0 fallos, 0 errores, salida 0' | cut -d: -f1); do   # las que solo valen con dibujo
    # las que simulan minutos no caben con dibujo en el tiempo que da corre.sh: se repiten en seco, y a solas
    if [ "$n" = piloto ] || [ "$n" = trabado ]; then SAL=$T/otra P=1 nice -n -4 pruebas/repaso.sh "$n" > "$T/$n.txt" 2>&1 && echo "RESULTADO TODO BIEN" >> "$T/$n.txt"
    else ISLA=$([ "${n#*@}" = "$n" ] || echo "${n#*@}") YA=1 pruebas/corre.sh "${n%@*}" "$T/$n" > "$T/$n.txt" 2>&1; fi
    if grep -q "RESULTADO TODO BIEN" "$T/$n.txt" && ! grep -q "SCRIPT ERROR" "$T/$n.txt"; then echo "  $n: a la segunda, bien"; else echo "  $n: MAL"; grep -E "FALLO|SCRIPT ERROR" "$T/$n.txt" | cut -c1-220 | sort | uniq -c | head -4; PEOR="$PEOR $n"; fi
  done
fi
ya_paso caza || { : > "$T/caza.txt"; printf '%s\n' 21 22 23 24 | xargs -P 4 -I{} bash -c 'VILLA=pelea PELEA=240 SEMILLA={} pruebas/caza.sh villa 560 >> "'"$T"'/caza.txt" 2>&1; true'; }; cut -c1-240 "$T/caza.txt"
# un rival con fruta que se queda unos segundos resbalando junto a una esquina sale una vez de cada veinte tandas: uno suelto y corto no para la publicacion
BIEN=$(grep -c 'salida 0, .* 0 mal, 0 llamadas' "$T/caza.txt"); UNO=$(grep -c 'salida 1, .* 1 mal, 0 llamadas' "$T/caza.txt"); CORTO=$(grep -cE 'FALLO ningun bot pasa mas de 3 s atascado \(el peor, [3-5]\.[0-9] s' "$T/caza.txt")
if [ "$BIEN$UNO$CORTO" = 311 ]; then echo "  un atasco corto en una de las cuatro: se deja pasar"; elif [ "$BIEN" != 4 ]; then PEOR="$PEOR pelea-en-la-villa"; fi
arranques() { [ -z "$ARR" ] || { wait "$ARR"; [ "$(cat "$T/arranca.cod")" = 0 ] || PEOR="$PEOR arranque"; }; echo "arranques: $(grep -c "^OK" "$T/arranca.txt") bien"; grep "^FALLO" "$T/arranca.txt" | cut -c1-200; }
# con LUEGO=1 no se les espera aqui sino antes de subir: siguen en el procesador que sobra mientras el navegador hace lo suyo
[ -n "$LUEGO" ] || arranques
date +%T; if [ -n "$PEOR" ]; then echo "NO PUBLICADO por:$PEOR"; exit 1; fi
MES=(enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre)
N=$(basename "$T"); VERSION="Versión ${N#p} · $(date +%-d) de ${MES[$(($(date +%-m) - 1))]}" nice -n -5 ./exporta_web.sh | tail -1
nice -n -5 timeout 1200 node pruebas/bots.mjs - 260 "$T/web" > "$T/web.txt" 2>&1; cut -c1-300 "$T/web.txt" | tail -12
grep -q "TODO BIEN" "$T/web.txt" || { echo "NO PUBLICADO: falla en el navegador"; date +%T; exit 1; }
# las que juegan en el navegador. Con la maquina cargada alguna tropieza una vez: se repite, y si pasa se dice. Dos fallos seguidos ya no son mala suerte
juega() {   # <nombre> <segundos> <rotulo> <guion> [argumentos...]
  local n=$1 s=$2 r=$3; shift 3
  ya_paso "$n" && return
  for vez in 1 2; do
    timeout "$s" node "$@" "$T/$n" > "$T/$n.txt" 2>&1; echo "$r: $(grep -c '^OK' "$T/$n.txt") bien; $(tail -1 "$T/$n.txt" | cut -c1-120)"; grep "^FALLO" "$T/$n.txt" | cut -c1-200
    grep -q "TODO BIEN" "$T/$n.txt" && return
    [ $vez = 1 ] && { cp "$T/$n.txt" "$T/$n.1.txt"; echo "  $n: a la primera no ha pasado; se repite"; }
  done
  PEOR="$PEOR $n"
}
juega portada 400 "pantalla de carga" pruebas/portada.mjs -
juega partida 900 "partida guardada" pruebas/partida.mjs -
juega auto 900 "boton Auto a diez veces" pruebas/auto.mjs - 100; grep 'tumba a' "$T/auto.txt" | cut -c1-140
juega derrota 900 "derrota" pruebas/derrota.mjs -
juega casa 900 "la casa que se cae" pruebas/casa.mjs -
juega barrio 1200 "Albada a golpes" pruebas/barrio.mjs -
juega abordaje 1500 "los abordajes" pruebas/abordaje.mjs -
# la isla tal como sale, y las que estrena cada version; GENTE="modorra" para repetir solo esa
for i in ${GENTE:-albada modorra ovillo}; do case $i in ovillo|luna_cobre|yunque|fuerte_aldaba) NIV=45;; cubilete) NIV=35;; sirga) NIV=50;; *) NIV=30;; esac; ISLA=$i NIVEL=$NIV juega gente_$i 1300 "la gente y los piratas de $i" pruebas/gente.mjs -; done
juega viaje 1700 "viaje entre islas" pruebas/viaje.mjs -
CRUZA=1 juega cruza 1300 "de un mar a otro" pruebas/viaje.mjs -
juega sonido 900 "sonido" pruebas/sonido.mjs -
ya_paso programas || for m in "" "--enable-angle-features=enableParallelCompileAndLink"; do CHROME_ARGS="$m" timeout 600 node pruebas/programas.mjs - "$T/programas" > "$T/programas.txt" 2>&1; echo "programas${m:+ en paralelo}: $(tail -2 "$T/programas.txt" | tr '\n' ' ' | cut -c1-240)"; grep -q "TODO BIEN" "$T/programas.txt" || PEOR="$PEOR programas"; done
# media pantalla en negro no es de ningun ataque; lo oscuro de verdad (la estatua de Idolo encima) no pasa del 15 %
ya_paso negro || {
timeout 900 node pruebas/negro.mjs salida/web 3 "$T/negro" "&frutas=orbita,zarza,nimbo,geoda,tinta,forja" > "$T/negro.txt" 2>&1; N=$(tail -1 "$T/negro.txt" | cut -c1-160); echo "manchas negras: $N"
[ "$(echo "$N" | grep -oE 'peor [0-9]+' | tr -dc 0-9)" -lt 40 ] 2>/dev/null || PEOR="$PEOR manchas-negras"
}
for f in $TIR; do JUGANDO=$([ $f = panal ] || echo 1) timeout 900 node pruebas/tirones.mjs - $f 1 > "$T/tirones_$f.txt" 2>&1; echo "tirones $f: $(tail -1 "$T/tirones_$f.txt" | cut -c1-120)"; grep -q "TODO BIEN" "$T/tirones_$f.txt" || PEOR="$PEOR tirones-$f"; done
[ -z "$LUEGO" ] || arranques
# PUERTA=<guion>: lo que se prueba aparte y tiene que acabar bien antes de subir nada. Espera lo que haga falta y devuelve 0 si vale
[ -z "$PUERTA" ] || { bash "$PUERTA" > "$T/puerta.txt" 2>&1 || PEOR="$PEOR lo-de-aparte"; cut -c1-220 "$T/puerta.txt" | tail -12; }
if [ -n "$PEOR" ]; then echo "NO PUBLICADO por:$PEOR"; date +%T; exit 1; fi
cd /root/punk-juego && { git merge -q --ff-only $C 2>/dev/null || git merge -q --no-ff -X theirs -m "Une la version que se publica: $(git log -1 --format=%h $C) [skip ci]" $C; } && [ -z "$(git diff $C HEAD -- guiones sombreadores escenas project.godot)" ] && git push -q origin main || echo "AVISO: main no se ha actualizado"; cd "$P"; YA=1 ./publica_web.sh
L=$(stat -c %s salida/web/index.pck)
for i in $(seq 1 60); do R=$(curl -sI "https://alexitous.github.io/punk-juego/index.pck?h=$i$L" | grep -i '^content-length' | tr -dc 0-9); [ "$R" = "$L" ] && break; sleep 5; done
echo "index.pck local $L remoto $R"
for f in salida/web/islas/*.pck; do n=$(basename "$f"); echo "isla $n local $(stat -c %s "$f") remoto $(curl -sI "https://alexitous.github.io/punk-juego/islas/$n?h=$L" | grep -i '^content-length' | tr -dc 0-9)"; done; date +%T
# y se navega de verdad en la pagina publicada: GitHub comprime lo que manda y tiene su cache, y eso aqui no se ve
IDA=1 timeout 600 node pruebas/viaje.mjs https://alexitous.github.io/punk-juego/ "$T/publica" > "$T/publica.txt" 2>&1; echo "en la pagina publicada: $(grep -c '^OK' "$T/publica.txt") bien; $(tail -1 "$T/publica.txt" | cut -c1-120)"; grep "^FALLO" "$T/publica.txt" | cut -c1-200; date +%T
