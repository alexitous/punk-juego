# Cómo se hace una fruta

Guía para quien desarrolla las cinco habilidades de una fruta. Léela entera antes de escribir código.

## Reglas
- **Mundo propio.** Nada de nombres, frases ni diseños de series, cómics o juegos que ya existan, ni en el código ni en pantalla. Al personaje no se le pone nombre.
- **Todo por código**, sin editor: GDScript, sombreadores y mallas construidas. Renderizador Compatibilidad (OpenGL ES 3).
- **Español** en código, comentarios y textos. Los comentarios van sin tildes y los textos de pantalla, con ellas. Los números de cada habilidad son constantes al principio de su clase.
- **Tus archivos:** `guiones/frutas/<fruta>/`, `sombreadores/<fruta>_*` y `pruebas/prueba_<habilidad>.gd`. Los datos de la fruta van en `fruta_<fruta>.gd`: `LISTA` (ponlo a `true` cuando las cinco se puedan jugar), `FICHA`, `PODER`, `ATAQUES` (las que chocan) y `PLAN` (cómo las usan los bots; los campos, en `guiones/bots/tacticas.gd`). Todo lo demás es común y otras personas trabajan a la vez: no lo toques. Si es imprescindible, que sea un cambio mínimo y dilo en el informe.
- Las clases con `class_name` son globales: pon nombres que no choquen con otra fruta (`TintaOla`, no `Ola`).

## Aspecto
- Dibujo de sombras planas con **contorno de tinta** oscuro sobre fondo claro. Los blancos y los brillos aditivos no se ven: usa mezcla normal y tonos oscuros o saturados.
- Que cada habilidad se reconozca por su **silueta** en un móvil: formas grandes y pocas, no nubes de partículas pequeñas.
- Tres tiempos: anuncio (algo cambia antes del golpe), golpe (forma grande, `camara.sacude`, chispas) y final (se rompe, se seca o se hunde; nada desaparece de golpe).
- Lo que está en el suelo lleva marca en el suelo, para que se vea dónde está.

## Piezas que ya existen
Mira cómo se usan en `guiones/frutas/panal/domo.gd` y `tecnica_domo.gd` (habilidad terminada) y en `pruebas/prueba_estados.gd` y `prueba_transforma.gd`.

**Habilidad** (`Tecnica`): `pulsa(quien)`, `suelta(quien)`, `sigue(quien, dt)` en cada paso de física aunque no esté activa (llama a `super`), `puede()`, `paso()` (multiplica la velocidad), `mueve(quien, v, dt)` (última palabra sobre la velocidad mientras está activa), `muestra(padre)` (dibuja una vez, diminuto, todo lo que saldrá: así se compilan los sombreadores), `icono(lienzo, c, r, col)` (dibuja su icono, legible a 30 px de radio, y devuelve `true`), `cara()` (solo si el icono cambia según cómo vaya la habilidad: devuelve algo que cambie a la vez, porque el botón se repinta cuando es distinto; mientras está activa ya se repinta diez veces por segundo).
- `activa` impide lanzar cualquier otra. `espera` es la recarga total y `recarga` lo que falta.
- `super("id", "Nombre")` deja el hueco abierto; con un `false` detrás sale con candado. Se listan en `fruta_<fruta>.gd`, en orden: el 0 es el botón grande.
- La botonera llama a `suelta` si la aplicación pierde el foco: nada puede quedarse a medias.
- Lo que deba seguir vivo cuando la habilidad ya no está activa (un charco, una torreta) es un nodo propio que se cuelga de `quien.get_parent()` y se borra solo.

**Jugador**: `blanco(alcance)` (el enemigo elegido o el que esté delante; `null` si no hay), `encara(alcance)`, `rumbo`, `apunta` (ángulo al que mira aunque ande hacia otro lado; `NAN` para soltarlo), `camara.guinada`, `empuje`, `esconde(si)`, `vuelta` y `vuelco` (giros del modelo), `entrada.vector` (joystick).
- Gestos de una vez, `gesto(...)` y `deja_gesto(...)`: `golpe1` (0,87 s), `golpe2` (1,0), `gancho` (0,47), `tajo1` (0,43), `tajo2` (0,53), `tajo3` (2,0), `mazazo` (1,53), `rueda` (1,47), `planta` (2,77), `salto` (1,33), `aterriza` (1,27); y solo de cintura para arriba: `lanza` (0,5), `tira` (1,33), `dispara` (0,63). Los largos se cortan con `deja_gesto`.
- Posturas de brazos que dejan andar, `postura(si, aleja, toma)`: `guardia` (las dos palmas al frente), `apunta` (un brazo extendido), `empuja` (las dos manos por delante a la altura de la cabeza), `alza` (una mano delante del cuerpo, como con un farol), `invoca` (los brazos en V hacia el cielo), `cruz`. `aleja` son los metros que se retira la cámara. Compruébalas en una captura antes de elegir.
- Poses de cuerpo entero, `en_aire(si, toma)`: `vuela`, `agacha`, `invoca`, `cruz`.
- `transforma.pon(hueso, pieza, encoge)` cuelga una pieza de un hueso y `transforma.quita(hueso, pieza)` la retira. Origen en la articulación y +Y a lo largo del hueso, hacia la mano. **Ojo:** viste la pieza con los metales de Forja; si la tuya lleva otros colores, llama a `Aspecto.viste` después de `pon`. Huesos: `hand_r`, `lowerarm_r`, `upperarm_r`, `clavicle_r`, `foot_r`, `calf_r` (y `_l`), `spine_03`, `Head`.
- `camara.sacude(fuerza, dura)`: 0,02 un golpe, 0,05 un remate, 0,12 una explosión cercana.

**Personajes** (`Luchador`; grupo `Luchador.GRUPO`): `recibe(dano, direccion, fuerza)`, `cura(n)`, `frena(factor, dura)`, `aturde(dura)`, `eleva(v)`, `preso`, `tempo` (0,25 a cámara lenta, 0 congelado), `oculto`, `intocable`, `encaja`, `aplomo`, `retiene` y `retenido`, señal `golpeado`, `pecho()`, `en_pie()`, `radio`, `alto`, `bando`. Solo se hiere a los de otro bando. Todo estado que pongas lo quitas tú, también si el enemigo cae a medias.
- Un señuelo es un `Luchador` de tu bando: pon `enemigo.objetivo = senuelo` y, cuando se borre, el enemigo vuelve solo al jugador.

**Barreras** (`Barrera`): todo ataque pregunta antes `Barrera.detiene(arbol, a, b, radio, quien)`; si devuelve una barrera, el golpe se queda en ella. Un obstáculo nuevo hereda de `Barrera`.

**Proyectiles** (grupo `Proyectil.GRUPO`): `rompe()`, `devuelve(nuevo_duenno, hacia)`, `tempo`.

**Efectos**: `Efectos.chispas(...)`, `Efectos.aro(...)` (onda en el suelo), `Efectos.humo(...)` (bolas de dibujo) y `Apunte.crea(jugador, radio, color, alcance)` (aro de puntería para «mantén para apuntar, suelta para lanzar»). `marcador.texto(donde, que, color)` para textos cortos.

**Mallas**: `Forjado.new().caja(...).torno(...).placa(...).suma(...).pieza()` construye piezas con cantos biselados y contorno limpio. `Aspecto.viste(pieza, {"nombre": color})` las pinta. Para algo translúcido o que se mueve, escribe tu sombreador.

## Los moldes
Las veinte de `docs/FRUTAS_NUEVAS_2.md` se montan con las piezas de `guiones/frutas/comun/`. Hacen lo que se repite (paredes, barreras, choque, lo que rompe, nodos borrados, cambiar de fruta y perder el foco) y dejan a la fruta la forma, los números y su gracia. Se hereda de ellos y se cambia lo que haga falta. **Que no se note el molde:** si dos frutas seguidas se sienten iguales, cambia el ritmo o la silueta, no solo el color.

| Molde | Qué es | Lo que pones tú |
|---|---|---|
| `MoldeCorre` | corre por el suelo y da una vez a cada uno, o solo al primero | `_forma`, `_anda`, `_da`, `_topa` (rebotar), `_llega`, `_rompe` |
| `MoldeCae` | cae del cielo con su marca, da en redondo, se queda y se va | `_forma` (deja `pieza`), `_golpea`, `_esta`, `_se_va` |
| `MoldeBrota` | una pieza grande que sale del suelo y se vuelve a hundir | `_forma` (deja `pieza`), `_sale_ya`, `_esta` |
| `MoldeParabola` | lanzado por el aire; `tiro(de, a, tarda, gravedad)` da la velocidad | `_forma`, `_da`, `_cae`, `_topa` |
| `MoldeTrampa` | se queda y salta al pisarla; `tope(quien, id, cuantas)` | `_forma`, `_salta`, `_vence` |
| `MoldeCharcos` | charcos que se funden en una mancha; `vierte`, `pisa` | color, `frena`, `_moja` |
| `MoldeEscudo` | barrera que se mantiene, entera o de frente, y aguanta unos golpes | `_forma`, `_encaja`, `_se_rompe`, `_se_quita` |

Las habilidades también tienen el suyo: `MoldeToque` (un toque, o toques seguidos con `en_serie`: `_sale`), `MoldeApunta` (`_lanza`), `MoldeManten` (`_empieza`, `_mantiene`, `_suelta`) y `MoldeGolpes` (golpes de cerca encadenados, con su tabla).
- **Dibujo:** `ComunMalla` construye (cajas, bolas, tornos, gajos de colores, tubos, siluetas hinchadas) y `ComunSuelo` pone marcas, carriles, sombras, grietas y hoyos. Dos sombreadores para las veinte: no hagas otro sin haber probado con estos. Los pedazos, `ComunTrozos.revienta`. Quien resbala, `ComunTumbo.tira`.
- **`ComunPegada`:** una pieza pegada a un hueso (`pon`, `quita`): un cazo en el brazo, una concha a la espalda. No toca el cuerpo, así que no hay nada que deshacer.
- **`Comun`:** `rivales`, `cercano`, `hacia`, `libre`, `sacude`, `hiere` (un golpe sin ficha, firmado), `hunde` (cráter) y `mira`/`deja_de_mirar` (aparta la cámara mientras dura un efecto).
- `muestra(padre)`: llama a `Comun.muestra(padre)` y cuelga además tus mallas, para que se construyan al cargar y no al lanzar.
- **La prueba de la fruta entera:** `pruebas/fruta.sh <fruta>` pasa las cinco suyas y las comunes y escribe solo los fallos. Las suyas heredan de `pruebas/base_frutas2.gd`. No toques ningún `.gd` mientras corre.
- **Verla:** `pruebas/mallas.sh <fruta>` dibuja las siluetas de sus piezas sin pantalla, en segundos, y dice los triángulos de cada una: míralas antes de seguir. `pruebas/lamina.sh <fruta>` juega las cinco con dibujo y monta su lámina; los momentos de cada foto, en `CUANDO` de `pruebas/prueba_lamina.gd`. Con `VILLA=1`, en el pueblo.
- **Los topes:** `FRUTA=<fruta> pruebas/seco.sh topes` cuenta los dibujos y triángulos que añade cada habilidad en su peor momento (va dentro de `fruta.sh`). Lo que dice el motor no sirve para esto: cambia con la distancia al rival y con lo que se esconde.
- **Tropiezos ya vistos:**
  - Una fruta de nivel 1 lleva sus ataques a +2 en `ATAQUES`: con +1 queda en tablas hasta con lo más flojo.
  - Lo que acompaña a la fruta (el cascote, la baba) mira él mismo `repertorio.id_fruta` y se quita: `deja()` solo limpia lo que esa habilidad llegó a usar.
  - Un empujón de `v` metros por segundo manda a `v²/32` metros: para seis, 13,6.
  - Mírala como se juega, desde detrás y desde arriba: una concha de canto era una judía, un martillo entre las manos no se veía y el cascote a los hombros tapaba la cabeza. Lo ancho asoma; lo que está justo delante, no.
  - Lo que le pasa al rival debajo de algo grande no lo ve nadie: que dure hasta que se aparte. `chafa` puede durar más que `aturde`, que solo cambia la forma.
  - Antes de escribir `pruebas/prueba_<algo>.gd`, mira que no exista ya.
  - En las pruebas, el joystick se mueve con `_joystick(...)`. Escribir en `entrada.vector` no hace nada, y «anda despacio» sale bien porque no anda.

## Móvil
- Objetivo: 60 fps en un teléfono corriente. Cada habilidad, como mucho unas 10 llamadas de dibujo y 8000 triángulos a la vez.
- Mallas y curvas compartidas en variables `static`; lo repetido, en un `MultiMesh`. Nada de crear nodos en cada disparo si se dispara rápido.
- Sombreadores cortos, y como mucho cuatro propios por fruta: cada uno alarga la carga del juego en el móvil. Nada de leer la pantalla ni la profundidad.

## Sitios con paredes
El escenario es un pueblo con casas, calles, plazas y canales. Las paredes están en la capa de choque 1 (los personajes chocan solos al andar).
- **Los ataques no atraviesan las casas.** `Muralla` es una barrera más, sin dueño: si preguntas con `Barrera.detiene(...)` o con `Barrera.tapado(quien, a, b)` (solo mira), ya las respetas. Las paredes solo paran el centro del ataque, no su borde.
- Si tu ataque es ancho y miras varios puntos, pasa `borde = true` en los que no son el centro: pegado a una casa se perdería.
- Pasa la prueba `FRUTA=<fruta> pruebas/seco.sh tapias`: lanza cada habilidad a la vista, tras una tapia y pegada a una pared.
- Si llevas a alguien de un sitio a otro asignando `global_position` (lanzarlo, cambiarlo de sitio, tirar de él), mira antes con un rayo contra la capa 1 y para medio metro antes de la pared. Que nadie acabe dentro de una casa.
- **Agua:** no se entra en ella, la orilla frena a los personajes, pero los ataques pasan por encima. Lo que dibujes en el suelo va a y = 0 y sobre un canal quedaría en el aire: si es grande, mira `libre(p, 0.0)` en los bordes.
- Lo que cae del cielo o brota a los pies del rival puede dar al otro lado: apúntalo en `SALTAN`, en `pruebas/prueba_tapias.gd`, con su porqué.

## Lo que rompe
Los barriles, puestos, farolas y árboles saltan en pedazos, y las paredes y el suelo quedan heridos (`docs/ROMPER.md`). Casi nada de eso se programa en la habilidad:
- Si tu ataque lleva ficha (`Choque.nuevo` o `Choque.suelto`) y la pasa a `Barrera.detiene(..., ficha)`, ya rompe lo que toca, según su nivel y la puntuación de quien lo lanza. Una `Explosion`, también. **Quien solo mira** si el rival está tapado no pasa la ficha: mirar no hace boquetes.
- Si cae o revienta en el suelo, apúntala en `Destrozos.HUNDE` con cuánto lo hunde (1, lo que le toca; 0,5, la mitad). Cortes, viento, luz y sonido no van ahí.
- Si hiere sin ficha, avisa en el momento del golpe: `Destrozos.sacude(punto, radio, quien, "<habilidad>", hunde)`.
- Si busca la pared por su cuenta, con un rayo, avisa al dar en ella: `Destrozos.topa(desde, hasta, quien, ficha)`. Si no, rebota en un barril sin tocarlo.
- Pasa `FRUTA=<fruta> pruebas/seco.sh rompen`: dice qué rompe cada una. La que no tenga por qué romper va en su lista `NADA`, con el porqué.

## Lo que suena
Una línea por habilidad en `SonidoHabilidades.TODAS`, con un timbre que sea solo de tu fruta (`docs/SONIDO.md`). `FRUTA=<fruta> pruebas/seco.sh momentos` escribe qué pasa y qué suena en cada una, con sus segundos.

## Trampas conocidas
- Una habilidad guarda en variables cosas que pueden borrarse antes de que acabe (el rival, tu propio efecto, una barrera): pregunta `is_instance_valid(...)` antes de usarlas.
- El tiempo se cuenta con `dt` o con `Engine.get_physics_frames()`, nunca con el reloj: las pruebas corren aceleradas.
- `for` con tope en vez de `while` cuando recorras o rellenes algo: un `while` que no acaba congela el juego.
- Todo ataque choca con los del enemigo: cómo se engancha, en `docs/CHOQUE_DE_ATAQUES.md`.
- Lo que una habilidad deje puesto al cambiar de fruta se quita en `deja()`. Nunca en `NOTIFICATION_PREDELETE`: llamar desde ahí al personaje tumba el motor.
- Un `class_name` nuevo no existe hasta `godot --headless --import --path .`; después busca `SCRIPT ERROR|Parse Error|Compile Error`.
- Coloca los nodos **antes** de `add_child` (`position`), o llama a `reset_physics_interpolation()` después: si no, aparecen un instante en el origen del mundo.
- Lo que se mueva en `_process` necesita `physics_interpolation_mode = OFF`; lo que se mueva en `_physics_process`, no.
- `set_physics_process(false)` va después de `add_child`.
- Las partículas de `CPUParticles3D` heredan la escala del padre.
- Un sombreador que nadie usa se suelta y se vuelve a compilar al lanzar otra vez: un tirón en cada lanzamiento. `principal.gd` conserva los materiales de todo lo que ponga `muestra()`, así que ahí tiene que salir **todo**, visible y con su material final. `node pruebas/tirones.mjs - <fruta>` lo comprueba sobre la versión web: cada lanzamiento debe compilar 0. `pruebas/corre.sh costes` mide lo que tarda el código.

## Pruebas
**Primero en seco, luego con dibujo.** Hay hasta doce personas probando a la vez en cuatro núcleos.
- `pruebas/compila.sh`: apunta las clases nuevas y dice qué no compila. Cinco segundos; úsalo tras cada cambio en vez de `--import`. Haz una importación de verdad (`godot --headless --import --path .`) antes de guardar en git, porque escribe los `.uid`.
- `pruebas/seco.sh <habilidad>`: la prueba sin pantalla, unos diez segundos. Aquí se arregla la lógica.
- `pruebas/corre.sh <habilidad> <carpeta> 1600x720`: la misma con capturas. Solo cuando en seco esté todo bien. Al final, también `780x1688`, y una vez con `ES=1` delante si tienes sombreadores propios.
- Las tres esperan turno. Lánzalas en segundo plano y espera a que acaben, para que el límite de tiempo del terminal no las corte.
- Las comunes, solo para tu fruta: `FRUTA=<fruta> pruebas/seco.sh bots` (el bot usa las cinco y no deja nada puesto), `FRUTA=<fruta> pruebas/seco.sh choque` (las que chocan ganan y pierden como deben), `FRUTA=<fruta> pruebas/seco.sh relevo` (cambiar de fruta nada más acabar cada una) y `FRUTA=<fruta> pruebas/seco.sh costes` (lanzar cuesta menos de 2 ms).

- Una por habilidad, `pruebas/prueba_<habilidad>.gd`, que hereda de `res://pruebas/base_prueba.gd`: `_toca`, `_mueve`, `_espera`, `_foto`, `_comprueba`, `_enemigo(tipo, donde)`. Empieza con `await _come("<fruta>")` y pulsa en `juego.botonera.centro(i)`.
- Comprueba lo que promete la habilidad (daño, distancia, duración, a quién alcanza y a quién no), que una barrera la para, que no se lanza otra a la vez, que soltar nada más pulsar no rompe nada y que al acabar no queda ningún nodo ni estado puesto.
- **Mira las capturas a tamaño completo** (anuncio, golpe, final) y corrige lo que se vea mal. Un aviso `leaked` o `never freed` al cerrar no es un fallo.
- Los fps de aquí no dicen nada: no hay tarjeta gráfica.
- Usa `nice`, una sola prueba tuya a la vez, nada de Blender, y no mates procesos que no sean tuyos.
