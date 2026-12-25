# Hacer un dueño

El que manda en una isla. Hay nueve hechos y de todos se puede copiar: la pregonera (miente con la palabra), el cabo (manda a su tropa), la encuadernadora (el trile), la comandante (las tres ramas de Temple), el sereno (la ronda del farol), la sastra (el hilo que se corta con sus tijeras), la herrera (al rojo es blanda, y corre al agua), el crupier (el dado que hay que tocar antes de que caiga) y el capitán de la mina (embiste sin mirar, y se estampa contra sus columnas). Todo lo suyo está en `guiones/duenos/`.

## La regla
**Se aprende a leerlo.** Quien pierde tiene que saber por qué, y quien lee los avisos tiene que ganar.
- Cada ataque se canta antes (`CabezaDueno.AVISA`: 0,85 s, 0,75 y 0,60 según la fase) con un bocadillo de su color. El color nunca miente. En blanco es charla.
- Una cosa suya y de nadie más, que se explique en una frase: el consejo que sale bajo su barra (`aconseja`).
- Hacerla bien se premia: lo deja vendido (`atonta(segundos, por_cuanto)`), que es cuando se le pega.
- Tres fases: la segunda cambia la regla y la tercera la aprieta. No añaden otra cosa que aprender.
- Lo que canta, duele: de un tercio a dos quintos de la vida de quien llega con su nivel. Nada mata de un golpe.

## Las piezas
- `Dueno` (es un `Bot`): nombre, `primera` (su fruta), `salud`, `pesa` (id de ataque → por cuánto se multiplica), `fases()`, lo que dice (`llama`, `empieza`, `lo_deja`, `gana`, `_cambia`, `consejo`), `tinte(t)`, `_grito(t)`, `atonta`, `a_su_sitio`, `_se_cae`. Sin fruta y con sable: `DuenoDeSable`.
- `CabezaDueno`: qué hace y cuándo. `_cuanto_apetece`, `_respiros`, `_sin_cantar`. Para que haga lo suyo ya: `manda(tecnica, presa)`, como `a_la_ronda`.
- Lo suyo, en una `Tecnica` propia que se pone en `_equipa` (en lugar de la que peor le vaya, las que curan sobre todo). Con `deja()`, que no deje nada por el suelo: ni si lo aturden, ni si quien juega se va, ni si lo tumban.
- Lo que lleve colgado siempre (un `Carril`, las pilas de la herrera), a `_propios` en `_ready`: al volver a su sitio se le borra todo lo demás, y el siguiente ataque que lo use cierra el juego. Lo vigila `PARTES=deja`, que repite después todos sus ataques.
- Por dónde va a pasar se pinta en el suelo con `Carril`: `sigue` (una estocada, hacia quien persigue) o `tiende` (hasta un sitio fijo y del color que se diga). Con `llega(metros)` acaba antes: donde va a topar con algo.
- Columnas, pilares y demás cosas suyas que tapen y corten el paso: una `Barrera` con `_fuera_del_pilar` y `_corta_el_pilar` (`Malaquita`), sin `duenno`: para a todos, a él también.
- Piezas con `Forjado.torno`: el perfil, de abajo arriba y por fuera. Al revés sale entero del color de la tinta.
- Si sus golpes no son de una fruta, su id va en `Autoria.SUELTOS`; cómo los usa, en `Tacticas.PLAN`.
- `muestra(padre)`: todo lo que pueda sacar y no sea de su fruta, para que los sombreadores se compilen durante la carga. En plena pelea no se compila nada.
- La clase, en `Duelo.CLASES`; su ropa, en `Uniforme.ROPA` (mientras no tenga malla propia, la de otro).
- Su voz, en `SonidoDirector.VOCES`, y lo que suene en sus habilidades propias, en `SonidoHabilidades.TODAS` (`docs/SONIDO.md`).
- Que Auto lo sepa leer, si no es mucho pedir: en `Piloto.paso`, `Farol.da_en` (el sereno), `Hebra.sujeta` (la sastra) y `Minero.refugio`. Sin nadie que embista no cuesta nada: se mira antes una lista vacía.

## Las pruebas
- `pruebas/prueba_<quien>.gd` sale de `duelo_comun.gd` (o de `prueba_duelo.gd`, si no canta con palabras): lo común ya está escrito. Lo suyo, en una parte propia: que funcione, que premie, que cambie en cada fase y que no deje restos.
- Fotos en vertical con `corre.sh`: cada aviso, lo suyo empezando y acabando, y caído.
- `QUIEN=<quien> NIVELES=<el suyo>,<dos menos> godot … -s pruebas/equilibrio_dueno.gd`: quien no lee nada ha de ganar tres de cada cuatro con su nivel, en 35 a 45 s, y cerca de la mitad con dos menos. Se ajusta con `pesa` y `salud`. Dice además cuántas veces lo han dejado vendido (`vendidas`): si quien no lee nada lo consigue a menudo, no hay nada que aprender.
- En el navegador, `ISLA=<id> node pruebas/duelo.mjs -`.

## Los que faltan
En `mundo.json`, `enemigos.mando`: quién es, con qué fruta y en qué isla. La idea de cada uno, antes de escribir nada, en una frase: «la ovillera te cose a la sombra; se corta pasando el hilo por su propia aguja».
