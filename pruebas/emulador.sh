#!/bin/bash
# instala el APK en el emulador, mueve el joystick con el dedo y comprueba en el registro que el personaje anda y se para
mkdir -p out; P=com.alexitous.punk; F=0
foto() { adb exec-out screencap -p > "out/$1.png"; }
estado() { adb logcat -d -s godot:* | grep -o 'ESTADO {.*}' | tail -1 | sed 's/ESTADO //'; }
dato() { estado | python3 -c "import sys,json; print(json.loads(sys.stdin.read() or '{}').get('$1','nada'))"; }
mira() { if python3 -c "import sys; sys.exit(0 if ($2) else 1)" 2>/dev/null; then echo "OK    $1"; else echo "FALLO $1"; F=1; fi; }
adb shell wm size 540x1200; adb shell wm density 200
adb shell settings put secure immersive_mode_confirmations confirmed   # sin el aviso de pantalla completa del sistema
adb install -r salida/punk-emulador.apk || exit 1
adb logcat -G 16M; adb logcat -c; adb shell monkey -p $P -c android.intent.category.LAUNCHER 1 | tail -1
for i in $(seq 1 30); do sleep 3; [ "$(dato rapidez)" != nada ] && break; done
sleep 6; foto 1_quieto; echo "quieto: $(estado)"; Z0=$(dato z); R0=$(dato rapidez); mira "arranca y espera parado" "'$R0' != 'nada' and float('$R0') == 0"
adb shell dumpsys window displays | grep -E "cur=" | head -1
# dedo en el joystick (abajo a la izquierda), empuja hacia arriba y mantiene
adb shell input swipe 160 400 160 300 14000 & sleep 12; foto 2_anda; R1=$(dato rapidez); echo "con joystick: $(estado)"; mira "el joystick mueve al personaje ($R1 m/s)" "float('$R1') > 0.8"
wait; sleep 4; Z1=$(dato z); R2=$(dato rapidez); foto 3_suelta; echo "suelto: $(estado)"; mira "ha avanzado ($Z0 -> $Z1)" "float('$Z0') - float('$Z1') > 0.8"; mira "al soltar se para" "float('$R2') == 0"
# camara: arrastra a la derecha
G0=$(dato guinada); adb shell input swipe 900 250 600 250 2500; sleep 3; G1=$(dato guinada); foto 4_camara; mira "la camara gira ($G0 -> $G1)" "abs(float('$G1') - float('$G0')) > 0.4"
adb logcat -d | grep -vE 'InputDispatcher|InputManager' > out/logcat.txt
if grep -E "FATAL EXCEPTION|SCRIPT ERROR|SHADER ERROR|linking failed|failed to compile|signal 11|Fatal signal" out/logcat.txt > out/errores.txt; then echo "FALLO errores en el registro"; head -5 out/errores.txt; F=1; fi
adb shell pidof $P > /dev/null || { echo "FALLO el proceso ha muerto"; F=1; }
grep -E "OpenGL API|godot.*fps" out/logcat.txt | head -3
[ $F = 0 ] && echo "RESULTADO TODO BIEN" || echo "RESULTADO CON FALLOS"; exit $F
