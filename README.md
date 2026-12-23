# Punk

Prototipo de juego Android en tercera persona hecho con Godot 4.7. De momento: un plano vacío, el personaje con
animaciones de reposo, paseo, trote y carrera, joystick en pantalla y cámara libre.

**Jugar en el navegador:** <https://alexitous.github.io/punk-juego/>

**Android:** [punk.apk](https://github.com/alexitous/punk-juego/releases/latest/download/punk.apk) (arm64)

## Controles
- **Mitad izquierda:** joystick. Un poco, anda; hasta el borde, trota; más allá del borde, corre.
- **Resto de la pantalla:** arrastra para girar la cámara. Con dos dedos, acerca o aleja.
- En ordenador: WASD y Mayúsculas para correr.

## Combate
- El selector cambia entre ataques **físicos** y de **fruta** (solo si el personaje ha comido una fruta prohibida).
- **Fruta Panal:** barreras de celdas de vidrio. Cinco habilidades: *Domo* y *Muro* (duran mientras se mantiene pulsado), *Muro lanzado* (se carga 2 s apuntando y sale disparado), *Domo aplastante* (encierra al enemigo elegido, encoge 3 s y lo aplasta) y *Sendero* (corre por el aire sobre baldosas y, al soltar, cae en picado).
- **Elegir enemigo:** tocándolo (o con F). Sin elegir, vale el que quede más centrado delante.
- Más adelante, **temple**: la energía de voluntad que refuerza los golpes.
- `guiones/combate/`: vida, golpes, enemigos y barreras. `guiones/frutas/`: una carpeta por fruta. `guiones/interfaz/`: botones y barras de vida.
- El mundo, los nombres y los personajes son propios.

## Fruta Forja
Partes del cuerpo que se vuelven armas de metal al rojo. En el entrenamiento se cambia de fruta con el botón «Fruta: …» (tecla E) o con `?fruta=forja` en la web.
- `guiones/frutas/frutas.gd`: registro de frutas (nombre, colores y habilidades).
- `guiones/frutas/forja/forjado.gd`: construye las armas por código (`caja`, `torno`, `placa`, `suma`).
- `guiones/frutas/forja/transforma.gd`: cambia un hueso por un arma: `jugador.transforma.pon("lowerarm_r", arma)` y `quita(...)`.
- `jugador.apunta`, `vuelta`, `blanco()`, `postura(si, aleja, toma)`, `en_aire(si, toma)`, `gesto()`; `camara.sacude()`.
- `pruebas/corre.sh transforma`: comprueba todo lo anterior y saca capturas.

## Frutas
Panal, Forja, Tinta, Zarza, Péndulo, Nimbo y Geoda (`guiones/frutas/frutas.gd`). Se eligen con el botón «Fruta: …», con la tecla E o con `?fruta=tinta` en la web. Para hacer o cambiar habilidades: `docs/HACER_UNA_FRUTA.md`. `pruebas/corre.sh estados` comprueba lo que comparten todas.

## Pendiente
- **Nombre del personaje:** no tiene uno fijo. Lo elegirá el jugador al crear una partida nueva; hasta entonces, no ponerle nombre en pantalla ni en los textos.

## Archivos
- `guiones/principal.gd`: monta la escena (suelo, luz, jugador, controles).
- `guiones/jugador.gd`: movimiento y mezcla de animaciones.
- `guiones/camara_tercera.gd`, `guiones/entrada_tactil.gd`: cámara y joystick.
- `guiones/aspecto.gd` y `sombreadores/`: sombreado de dibujo y contorno de tinta.
- `personaje/`: modelo, texturas y velocidad de cada animación. Cambiar el modelo es sustituir estos archivos.
- `exporta.sh`: genera los APK. `publica_web.sh`: exporta y publica la versión web. `pruebas/`: prueba automática en el servidor, en un navegador y en un emulador de Android.

## Créditos
- Animaciones: Universal Animation Library de Quaternius (CC0).
- Malla base generada con TRELLIS.2 a partir del diseño de Alex; accesorios modelados en Blender.
