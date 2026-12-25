extends RefCounted
## Que trozos de la malla se ven desde cada casilla, calculado con rayos. Lo escribe /root/punk-escenario/junta.py: no se toca a mano.

const LADO := 4.0
const ANCHO := 10
const FONDO := 16
## la tabla va por alturas de la camara: hasta la primera, hasta la segunda... por encima de la ultima se dibuja todo
const ALTURAS := [3.6, 5.5, 9.0]
const TROZOS := ["patrullera_suelo", "patrullera_agua", "patrullera_0", "patrullera_1", "patrullera_2", "patrullera_3_d", "patrullera_4_d", "patrullera_5_d", "patrullera_6_r"]
## octetos por casilla
const OCTETOS := 2
## el bit n de cada casilla es TROZOS[n]; si no se ha calculado, todo a uno. Comprimido
const VE := "eNr7/59iwAglGZFEEHDwiKG6GVPsPxYReoDR8BsNP7LDDwBxQxW+"
