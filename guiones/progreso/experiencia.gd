class_name Experiencia
extends RefCounted
## Cuanta experiencia da cada cosa y cuanta pide cada nivel. Con los marines del pueblo, que suben con quien juega (Escalafon): el primer talento, en un par
## de minutos; una decena, en la primera media hora, y cada nivel cuesta un poco mas que el anterior. Se mide con `equilibrio_cuerpos relevos`.

const RASO := 10.0             ## la de tumbar a un raso siendo novato
const PUNTOS_RASO := 7.0       ## la puntuacion del raso, para medir a los demas
const PUNTOS_NOVATO := 45.0    ## la de alguien que empieza, con una fruta de las de en medio
const VALE := 0.60             ## cuanto crece con la puntuacion del rival
const RELATIVA := 0.35         ## y con lo fuerte que sea comparado contigo
const FLOJO := 0.35            ## un rival mucho mas flojo da, como poco, esta parte
const FUERTE := 2.5            ## y uno mucho mas fuerte, como mucho, tantas veces mas
const POR_DANO := 0.6          ## parte que se gana hiriendo; el resto, al tumbarlo
const POR_CHOQUE := 0.25       ## por ganarle un choque de ataques, lo que valga el rival por esto
const DESCANSA := 1.5          ## segundos entre dos choques que cuentan

const PRIMERO := 170.0         ## la que pide pasar del nivel 1 al 2
const SUMA := 21.0             ## y lo que pide de mas cada nivel
const CURVA := 1.25


## Lo que vale entero un rival de esa puntuacion para alguien de esta otra
static func vale(rival: int, tuya: int) -> float:
	var relativa := (float(rival) / maxf(1.0, tuya)) / (PUNTOS_RASO / PUNTOS_NOVATO)
	return RASO * pow(maxf(1.0, rival) / PUNTOS_RASO, VALE) * clampf(pow(relativa, RELATIVA), FLOJO, FUERTE)


## La que hace falta para pasar de ese nivel al siguiente
static func pide(nivel: int) -> float:
	return roundf(PRIMERO + SUMA * pow(nivel - 1.0, CURVA))
