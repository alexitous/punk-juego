# Choque de ataques

Regla pedida por el autor del juego: **los ataques chocan con los ataques del enemigo.** El más poderoso anula al otro y sigue adelante. Si tienen un poder parecido, se anulan los dos. Vale para habilidades de fruta, disparos y golpes con temple.

Las frutas **no están equilibradas** a propósito: cada una lleva un ranking del 1 al 10 según lo fuerte que es.

## Poder
- `Frutas.PODER`: ranking de cada fruta, de 1 a 10. Una sola tabla, fácil de cambiar a mano.
- Cada habilidad ajusta ese número: `-1` el ataque básico que se repite, `0` lo normal, `+1` lo que tiene recarga larga, `+2` lo más fuerte de la fruta.
- Golpe con **temple**: su poder es el nivel de temple del personaje (`Luchador.temple`, de 0 a 10). Con 0 es un golpe corriente: ni para un ataque ni lo paran. Se consigue con los talentos de la rama Temple.
- Disparo suelto, sin fruta ni temple: 2.
- **Puntuación de poder** de quien lanza (`Choque.ventaja`): entre iguales no cambia nada. Doblar en puntuación al otro vale tres niveles de fruta; por debajo de 70 puntos no cuenta. Detalles en `docs/TALENTOS.md`.
- `PAREJO := 1`: con una diferencia de 1 o menos se anulan los dos. Con más, gana el mayor y sigue **intacto**.

### Ranking
Ídolo 10, Panal 10, Eclipse 9, Péndulo 9, Abismo 8, Tinta 8, Nimbo 7, Órbita 7, Zarza 7, Gambito 6, Geoda 6, Azar 5, Forja 5, Hilván 4, Pliego 3, Siesta 2, Verbena 1.

Las diez últimas en llegar tienen el nivel por diseño; las siete primeras, por el torneo. `pruebas/torneo.sh` enfrenta bot contra bot a todas las parejas con el choque apagado, para que el ranking no se alimente a sí mismo. Con las 17 juntas (136 parejas, tres duelos cada una, unos 7 puntos de margen) ganan: Péndulo 83 %, Ídolo 79 %, Panal 75 %, Nimbo 71 %, Abismo 70 %, Eclipse 69 %, Tinta 68 %, Zarza 59 %, Órbita 55 %, Gambito 54 %, Geoda 51 %, Forja 39 %, Azar 30 %, Hilván 28 %, Pliego 9 %, Siesta 9 % y Verbena 0 %.
- **Zarza, Geoda y Forja subieron** a 7, 6 y 5: entre siete parecían flojas, pero ganan lo mismo que las nuevas de esos niveles.
- **Panal por delante de Péndulo.** Para una persona es más fácil aguantar un botón de escudo que medir los tiempos del Péndulo.

El ajuste de cada habilidad está en `Frutas.ATAQUES`. El **Filo** va a 0 y no a -1: con 4 empataría con un disparo suelto, y partirlo es su gracia.

## Qué choca
Lo que viaja o golpea. No lo que defiende, cura, esconde o cambia un estado.

- **Panal:** Muro lanzado y Tenaza. *Domo, Muro y Domo aplastante siguen siendo impenetrables: paran cualquier ataque, sea cual sea su poder.*
- **Forja:** Filo, Ráfaga (cada bala por su cuenta), Bombarda, Torbellino y Arpón.
- **Tinta:** Trazo, Marea y el golpe con que se sale del Buceo. No Charco ni Doble.
- **Zarza:** Látigo, espinas de Vaina, raíces de Cepo mientras avanzan y Fauces. No Jardín.
- **Péndulo:** Aguja y Campanada. No Remanso, Rebobina ni Pausa.
- **Nimbo:** Chispazo, Vendaval, Centella, rayos de Nube y Tormenta.
- **Geoda:** Puños, Grieta, Prisma y Menhir. No Coraza.
- **Sin fruta:** golpes con temple y la bola del muñeco de entrenamiento.

## Qué le pasa al que pierde
- **Algo que viaja** (bala, ola, grieta, obús): se rompe donde choca y no hace daño más allá.
- **Un golpe cuerpo a cuerpo:** no llega a dar y quien lo daba retrocede un poco.
- **Un rayo:** se corta en el punto del choque.
- **Algo que se mantiene** (Torbellino, Vendaval, Prisma, Tormenta): se corta y empieza su recarga.

Los golpes que hacen daño en un solo instante cuentan como ataque durante un rato antes del impacto; si no, casi nunca coincidirían con nada.

La Marea va por carriles: lo que choca con ella abre un hueco y el resto de la ola sigue. De la Campanada se rompe la onda que choca, y las demás suenan. De la Tormenta basta con que pierda un rayo para que se deshaga entera; de la Nube solo se corta ese rayo.

## Cómo se engancha una habilidad nueva
1. Añádela a `Frutas.ATAQUES` con su fruta y su ajuste.
2. Al lanzarla: `ficha = Choque.nuevo(quien, "id", _anula)`. Si golpea cuerpo a cuerpo, con `Choque.GOLPE`; si es un rayo de un instante, con `Choque.RAYO`.
3. En cada paso: `ficha.tramo(antes, ahora, radio)`, o `frente`, `disco` o `arco`. Lo que hiere en un instante empieza a decirlo unos 0,15 s antes.
4. Pásale la ficha a `Barrera.detiene(..., fuerza, ficha)`.
5. Justo antes de cada `recibe(...)`: `if not ficha.ahora(): return`. Sin esto, un golpe que pierde en ese mismo paso llega igual.
6. `_anula(punto, por)` deshace el ataque y no deja nada puesto.
7. Añádela a `TABLA` en `pruebas/prueba_choque.gd`: la prueba falla si falta alguna.

## Cómo se ve
Una estrella de tinta en el punto del choque con los colores de las dos frutas, una onda y una sacudida según el poder. Tiene que entenderse quién ha ganado. El ranking sale junto al nombre de la fruta, en el botón y encima de los bots.
