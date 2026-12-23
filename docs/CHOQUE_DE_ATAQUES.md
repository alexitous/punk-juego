# Choque de ataques

Regla pedida por el autor del juego: **los ataques chocan con los ataques del enemigo.** El más poderoso anula al otro y sigue adelante. Si tienen un poder parecido, se anulan los dos. Vale para habilidades de fruta, disparos y golpes con temple.

Las frutas **no están equilibradas** a propósito: cada una lleva un ranking del 1 al 10 según lo fuerte que es.

## Poder
- `Frutas.PODER`: ranking de cada fruta, de 1 a 10. Una sola tabla, fácil de cambiar a mano.
- Cada habilidad ajusta ese número: `-1` el ataque básico que se repite, `0` lo normal, `+1` lo que tiene recarga larga, `+2` lo más fuerte de la fruta.
- Golpe con **temple**: su poder es el nivel de temple del personaje (`Luchador.temple`, de 0 a 10). Con 0 es un golpe corriente: ni para un ataque ni lo paran. El temple todavía no se puede conseguir jugando; solo queda el enganche.
- Disparo suelto, sin fruta ni temple: 2.
- `PAREJO := 1`: con una diferencia de 1 o menos se anulan los dos. Con más, gana el mayor y sigue **intacto**.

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

## Cómo se ve
Una estrella de tinta en el punto del choque con los colores de las dos frutas, una onda y una sacudida según el poder. Tiene que entenderse quién ha ganado. El ranking sale junto al nombre de la fruta, en el botón y encima de los bots.
