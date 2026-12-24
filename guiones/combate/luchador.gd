class_name Luchador
extends CharacterBody3D
## Cualquier personaje que pelea: vida, dano recibido y empujones.

signal golpeado(cantidad: float, direccion: Vector3)   ## acaba de recibir un golpe, ya con `encaja` aplicado

const GRUPO := "luchadores"
const GRAVEDAD := 18.0

var vida_maxima := 100.0
var vida := 100.0
var bando := 0                 ## los del mismo bando no se hacen dano
var radio := 0.34
var alto := 1.83
var empuje := Vector3.ZERO     ## velocidad anadida por los golpes; se frena sola
var marcador: Marcador         ## donde se escriben los numeros de dano
var techo := INF               ## altura libre sobre un preso: si no cabe de pie, se agacha
var preso := false:            ## encerrado por una habilidad: ni anda, ni ataca, ni lo mueven
	set(v):
		if v != preso:
			preso = v
			_al_encerrar()

# estados que ponen y quitan las habilidades
var intocable := false         ## no recibe dano ni empujones: bajo el suelo, convertido en rayo...
var encaja := 1.0              ## multiplica el dano que recibe: 0.3 con una coraza
var aplomo := 1.0              ## multiplica los empujones que recibe: 0 no lo mueve nada
var oculto := false            ## los enemigos no lo ven: van a donde lo vieron por ultima vez y se quedan mirando
var tempo := 1.0               ## velocidad de su tiempo: 0.25 a camara lenta, 0 congelado
var retiene := false           ## guarda el dano en `retenido` en vez de perder vida
var retenido := 0.0
var temple := 0                ## de 0 a 10: energia de voluntad con que refuerza los golpes. Con 0 un golpe es corriente y no choca con nada
var puntos_fijos := 0          ## para probar (en la web, ?puntos=900): su puntuacion de poder es esta y no la que le toca
var _freno := 1.0
var _freno_t := 0.0


func _enter_tree() -> void:
	add_to_group(GRUPO)


func pecho() -> Vector3:
	return global_position + Vector3.UP * alto * 0.68


func en_pie() -> bool:
	return vida > 0.0


## Puntuacion de poder del personaje, de 1 a 1000: un soldado raso, 5-10; un almirante, 700-800; un emperador pirata, 800-950; un dios, 950-1000.
## Resume lo que sabe hacer (cuerpo, temple, espada, armas de fuego y fruta). Con el nivel de la habilidad decide cuanto rompe el escenario
func poderio() -> int:
	return puntos_fijos if puntos_fijos > 0 else 10


func recibe(cantidad: float, direccion: Vector3, fuerza := 3.0) -> void:
	if not en_pie() or intocable:
		return
	cantidad *= encaja
	golpeado.emit(cantidad, direccion)
	if retiene:
		retenido += cantidad
		if marcador:
			marcador.texto(global_position + Vector3.UP * (alto + 0.15), "+%d" % roundi(retenido), Color(0.80, 0.52, 0.08))
		return
	vida = maxf(0.0, vida - cantidad)
	direccion.y = 0.0
	empuje += direccion.normalized() * fuerza * aplomo
	if marcador:
		marcador.texto(global_position + Vector3.UP * (alto + 0.15), "-%d" % roundi(cantidad), Color(0.93, 0.27, 0.2))
	_al_recibir(cantidad)


func _al_recibir(_cantidad: float) -> void:
	pass


## Recupera vida sin pasar del maximo
func cura(cantidad: float) -> void:
	if not en_pie():
		return
	var antes := vida
	vida = minf(vida_maxima, vida + cantidad)
	if marcador and vida - antes >= 0.5:
		marcador.texto(global_position + Vector3.UP * (alto + 0.15), "+%d" % roundi(vida - antes), Color(0.22, 0.52, 0.14))


## Anda mas despacio (0.4: al 40 %) durante `dura` segundos. Manda el freno mas fuerte; para que siga hay que renovarlo
func frena(factor: float, dura := 0.25) -> void:
	if _freno_t <= 0.0 or factor <= _freno:
		_freno = factor
		_freno_t = dura


func freno() -> float:
	return _freno if _freno_t > 0.0 else 1.0


## Lo deja sin moverse ni atacar esos segundos
func aturde(_dura: float) -> void:
	pass


## Sale despedido hacia arriba a esa velocidad (6 m/s: un metro de alto)
func eleva(_v: float) -> void:
	pass


## Acaba de quedar preso, o de salir
func _al_encerrar() -> void:
	pass


## Lo deja aplastado, con esa talla en sus propios ejes. Recupera la forma solo al cabo de `dura` segundos
func chafa(_talla: Vector3, _dura: float) -> void:
	pass


## Un senuelo de `de` lo llama: si iba a por `de`, ataca al senuelo mientras exista
func distrae(_senuelo: Luchador, _de: Luchador) -> void:
	pass


## La barrera lo aparta: `direccion` hacia fuera
func apartado(_barrera: Barrera, _direccion: Vector3, _de_golpe: bool) -> void:
	pass


func _frena_empuje(dt: float) -> void:
	empuje = empuje.move_toward(Vector3.ZERO, 16.0 * dt)
	_freno_t = maxf(0.0, _freno_t - dt)
