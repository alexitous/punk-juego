# Escenario que se rompe

Pedido por Alex el 24 de diciembre. Orden acordado: **primero se publica el pueblo de cinco barrios; después, la parte 1; después, la parte 2.** Entre una y otra se publica y se mide en su móvil.

## Parte 1: objetos, fachadas y suelo
- **Objetos** (barriles, cajas, puestos, vallas, farolas, bancos): saltan en pedazos y dejan el paso libre.
- **Fachadas:** grietas, boquetes y cascotes donde pega cada ataque. El edificio sigue en pie y su pared sigue parando lo mismo.
- **Suelo:** cráteres dibujados. El suelo sigue siendo plano y en y = 0: no hay agujeros de verdad, porque las habilidades, los enemigos y los caminos cuentan con ello.
- **El destrozo va con el nivel de la fruta:** una de nivel 1 rompe cajas; una de nivel 10 revienta fachadas.
- **Todo se recompone** pasado un rato y sin que se vea.

Por dónde entrar, sin tocar las habilidades una a una:
- **Paredes:** `Muralla` es una `Barrera`, y `Barrera.detiene(...)` llama a su `impacto(punto, fuerza)` cada vez que un ataque da en una casa (98 llamadas en 76 archivos). Falta la normal, que da `corta`.
- **Objetos:** cada ataque con ficha (`Choque.Ataque`) dice en cada paso por dónde acaba de pasar (tramo, frente, disco o arco) y con qué `poder`. Basta cruzarlo con los objetos cercanos. Las habilidades sin ficha no están en `Frutas.ATAQUES`: hay que ver cuáles deberían romper.
- **Suelo:** `Explosion.estalla()` y los discos de mucho poder.
- **Generador** (`/root/punk-escenario`): los objetos van hoy pegados a la malla de detalle. Hay que sacarlos como piezas sueltas, con su choque y su luz. Los edificios ya salen numerados (`casa` en `malla.npz`).
- Al romper algo con choque hay que quitarlo de `_cajas` o `_cilindros`, del cuerpo de física y de la cuadrícula de caminos, y ponerlo otra vez al recomponerse (nunca con alguien encima).

## Cómo está hecho: los objetos
- **Generador** (`/root/punk-escenario/objetos.py`): vuelve a colocar cada barrio apuntando qué triángulos pone cada función de su tabla `ROMPE` (barril, puesto, farola...), corta lo largo en tramos y reparte cada objeto en piezas. No cambia ni el dibujo ni la luz. `junta.py` escribe `guiones/escenario/villa_rompible.gd` y mete el número de pieza en la malla (`CUSTOM0.z = capa + 64 * (pieza + 1)`).
- **No hay nodos por objeto.** Todo sigue en la malla del pueblo. `Destrozos` guarda en una imagen pequeña cuándo y hacia dónde se rompió cada uno, y `villa_piezas.gdshaderinc` mueve sus piezas con una fórmula cerrada: vuelan, botan una vez y se quedan tumbadas. Ni una llamada de dibujo más.
- Solo los trozos con algo roto cambian a `villa_rota.gdshader`, que dibuja las piezas por los dos lados. Los demás no pagan nada.
- **Fuerza** (`Destrozos.fuerza`): `(1,5 + poder) * (0,35 + 0,45 * log10(puntuación))`. Un puñetazo de raso, 1; una fruta 10 en manos de un dios, 23. Cada objeto tiene su aguante: una maceta 1, un barril 2, un puesto 3,4, una farola 5, un cañón 8, el monumento 10. Los golpes se suman.
- **Avisan** `Choque` (lo que vuela, en cada paso; lo que hiere de golpe, en `ahora()`), `Muralla.encaja` (lo que da en una pared) y `Explosion`. Con 1,6 veces la fuerza justa, el ataque rompe lo que tiene delante y sigue.
- **Al romperse** se van su choque, su forma de física y sus celdas de los caminos, al acabar el paso. **Vuelve** a los 40 s si nadie lo mira ni está encima; a los 62, a la vista, con las piezas volviendo por donde se fueron.
- Lo que abriría el pueblo por donde no se anda no se rompe. Las vistas (`villa_vistas.gd`) se calculan como si lo rompible no tapase.
- Prueba: `pruebas/seco.sh romper`; con capturas, `ROMPE=fotos COSAS=barril,puesto pruebas/corre.sh romper <carpeta>`.

## Parte 2: edificios que se derrumban
Unos pocos, elegidos. Cada uno necesita su versión en ruinas. Al caer cambian las sombras, el paso y lo que se ve detrás: la tabla de `villa_vistas.gd` hay que calcularla también sin él. Es lo que más puede bajar los fps: medir en el móvil antes de hacer más.
