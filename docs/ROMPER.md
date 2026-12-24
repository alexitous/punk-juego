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

## Parte 2: edificios que se derrumban
Unos pocos, elegidos. Cada uno necesita su versión en ruinas. Al caer cambian las sombras, el paso y lo que se ve detrás: la tabla de `villa_vistas.gd` hay que calcularla también sin él. Es lo que más puede bajar los fps: medir en el móvil antes de hacer más.
