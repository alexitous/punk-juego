class_name Bisagra
extends Node3D
## La Bisagra: el paso entre el Mar de Nacar y el Mar de Cobre. Dos corrientes van juntas y al reves, una a cada lado de la raya donde se tocan los dos mares, y en la raya
## hay un remolino cada DIENTE metros. Se cruza dejandose llevar por la de tu lado y cambiando a la otra por un hueco entre dos remolinos.
## Todo se cuenta en dos medidas: u, los metros que se ha pasado de la raya (negativos en Nacar, positivos en Cobre), y v, los que se va a lo largo de ella (hacia el sur).
## La raya es un arco alrededor del centro del Mar de Cobre; mar_agua.gdshader hace la misma cuenta. Sus hijos van en metros del mundo, como los de IslasMar.

const ID := "bisagra"
const P := Vector2(7063.0, 5729.0)      ## mundo.json, pasos.bisagra: punto...
const MEDIO := 300.0                    ## ...y la mitad de lo ancho de su canal
const C := Vector2(11700.0, 5600.0)     ## el centro del Mar de Cobre
const RIO := 84.0              ## metros de ancho de cada corriente
const CORRE := 11.0            ## metros por segundo en su centro
const DIENTE := 84.0           ## de remolino a remolino
const REMOLINO := 20.0         ## radio de cada uno
const DIENTES := 3             ## a cada lado del hueco de en medio
const FIN := 225.0             ## metros a lo largo a los que la corriente se abre y te suelta en tu mar
const CERCA := 420.0           ## de P: mas lejos no hay corriente que valga
## Por donde lo lleva el barco cuando va solo, en (u, v), de Nacar a Cobre. De vuelta, el mismo girado media vuelta
const CAMINO := [Vector2(-210.0, -190.0), Vector2(-100.0, -172.0), Vector2(-52.0, -120.0), Vector2(-38.0, -52.0), Vector2(-20.0, -8.0), Vector2(0.0, 4.0), Vector2(26.0, 2.0), Vector2(42.0, -30.0), Vector2(52.0, -110.0), Vector2(100.0, -172.0), Vector2(210.0, -190.0)]

var abierta := false           ## tiene las tres llaves
var cadena := true             ## Fuerte Cerrojo la tiene echada

static var R := P.distance_to(C)
static var E := (C - P).normalized()          ## hacia el Mar de Cobre
static var N := Vector2(-E.y, E.x)            ## a lo largo de la raya


func _init(llaves: Array) -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	abierta = se_puede(llaves)
	cadena = not llaves.has("fuerte_cerrojo")


static func se_puede(llaves: Array) -> bool:
	return Carta.paso(ID)["llaves"].all(func(id: String) -> bool: return llaves.has(id))


# ---------------------------------------------------------------- medidas

static func uv(p: Vector2) -> Vector2:
	return Vector2(R - p.distance_to(C), (p - P).dot(N))


static func mundo(q: Vector2) -> Vector2:
	var r := R - q.x
	return C - E * sqrt(r * r - q.y * q.y) + N * q.y


static func cerca(p: Vector2, metros := CERCA) -> bool:
	return p.distance_squared_to(P) < metros * metros


## En el paso o a la puerta: desde ahi ya se sabe por donde ir (camino)
static func dentro(q: Vector2) -> bool:
	return absf(q.x) < 235.0 and absf(q.y) < MEDIO


## El trozo de canal que se navega desde ese mar. Cerrada, hasta la raya; abierta, un poco mas alla, que es donde se cambia de mar
func canal(zona: int) -> PackedVector2Array:
	var s := -1.0 if zona == 0 else 1.0
	var r := PackedVector2Array()
	var hasta := -30.0 if abierta else 6.0
	for q: Array in [[230.0, -1.0], [hasta, -1.0], [hasta, 0.0], [hasta, 1.0], [230.0, 1.0]]:
		r.append(mundo(Vector2(s * float(q[0]), float(q[1]) * (MEDIO - 50.0))))
	return r


# ---------------------------------------------------------------- el agua que empuja

## A que v cae el remolino mas cercano
static func remolino(v: float) -> float:
	return clampf((floorf(v / DIENTE) + 0.5) * DIENTE, -(DIENTES - 0.5) * DIENTE, (DIENTES - 0.5) * DIENTE)


## [a donde lleva el agua en ese punto, en metros por segundo, y cuanto zarandea, de 0 a 1]
func corriente(p: Vector2) -> Array:
	if not cerca(p):
		return [Vector2.ZERO, 0.0]
	var q := uv(p)
	var a := absf(q.x)
	var s := signf(q.x) if q.x != 0.0 else 1.0
	var e := (C - p).normalized()
	var n := Vector2(-e.y, e.x)
	var abajo := -s * q.y      # lo que lleva recorrido con la corriente: crece aguas abajo
	var largo := 1.0 - smoothstep(FIN - 60.0, FIN + 60.0, absf(q.y))
	# el rio: mas fuerte en su centro, quieto en la raya y en su orilla
	var w := smoothstep(2.0, 20.0, a) * (1.0 - smoothstep(RIO * 0.72, RIO, a)) * largo
	var r := n * (-s * CORRE * w)
	# aguas abajo del todo se abre y devuelve a quien no ha cambiado
	r += e * (s * 9.0 * smoothstep(FIN - 90.0, FIN - 10.0, abajo) * (1.0 - smoothstep(RIO, RIO * 1.7, a)))
	var zarandea := 0.0
	# los remolinos: dan la vuelta con las dos corrientes y echan a quien se les arrima por donde ha venido
	var c := Vector2(0.0, remolino(q.y))
	var d := q - c
	var lejos := d.length()
	if lejos < REMOLINO * 1.5:
		var k := 1.0 - smoothstep(REMOLINO * 0.55, REMOLINO * 1.5, lejos)
		var va := d / maxf(lejos, 0.1)
		r += (e * va.y - n * va.x) * (7.0 * k)      # gira como las corrientes que lo rozan: por Nacar baja y por Cobre sube
		r += (e * (va.x + s * 0.7) + n * va.y * 0.6) * (30.0 * pow(1.0 - minf(lejos / (REMOLINO * 1.25), 1.0), 0.8))
		zarandea = k
	# cerrada, la raya entera devuelve
	if not abierta:
		var k := 1.0 - smoothstep(8.0, 40.0, a)
		r += e * (s * 32.0 * k * k)
		zarandea = maxf(zarandea, k)
	return [r, zarandea]


# ---------------------------------------------------------------- por donde se cruza solo

## Los puntos que quedan para cruzar desde ahi hasta el otro mar, en metros del mundo. hacia: a que mar va
static func camino(p: Vector2, hacia: int) -> PackedVector2Array:
	var gira := 1.0 if hacia == 1 else -1.0      # de vuelta es el mismo camino con las dos medidas cambiadas de signo
	var q := uv(p) * gira
	var r := PackedVector2Array([p])
	var desde := 0
	if q.x > 0.0:      # ya ha cambiado de corriente
		desde = 6
		while desde < CAMINO.size() - 1 and (CAMINO[desde].x < q.x + 5.0 or CAMINO[desde].y > q.y + 12.0):
			desde += 1
	elif q.y > -8.0:      # se le ha pasado el hueco: se sale de la corriente y vuelve a empezar
		if q.x > -RIO - 25.0:
			r.append(mundo(Vector2(-RIO - 40.0, q.y) * gira))
		r.append(mundo(Vector2(-RIO - 40.0, -120.0) * gira))
		desde = 2
	else:      # aun llega al hueco
		desde = 1
		while desde < 4 and (CAMINO[desde].y < q.y + 14.0 or CAMINO[desde].x < q.x - 30.0):
			desde += 1
	for i in range(desde, CAMINO.size()):
		r.append(mundo(CAMINO[i] * gira))
	return r


## Donde empieza (o donde acaba) el paso visto desde ese mar
static func puerta(zona: int, entrando := true) -> Vector2:
	if zona == 0:
		return mundo(CAMINO[0] if entrando else -CAMINO[-1])
	return mundo(-CAMINO[0] if entrando else CAMINO[-1])
