class_name IdoloCamara
extends Node
## Retira la camara y la aparta a un lado mientras dura un golpe grande, para que quepa y el cuerpo no lo tape. La devuelve siempre: al
## pasar el rato o al cambiar de fruta. Si para entonces hay otra habilidad en marcha, espera a que acabe.

const LADEA := 1.0             ## metros
const LADEA_VERTICAL := 1.7    ## con la pantalla en vertical la camara solo aplica la tercera parte

var quien: Jugador
var queda := 0.0
var _aleja := 0.0
var _suelta := false


static func lado(j: Jugador) -> float:
	var v := j.get_viewport().get_visible_rect().size
	return LADEA if v.x >= v.y else LADEA_VERTICAL


static func sujeta(quien_: Jugador, aleja: float, dura: float) -> IdoloCamara:
	var g := IdoloCamara.new()
	g.quien = quien_
	g.queda = dura
	g._aleja = aleja
	quien_.fruta_cambiada.connect(g.suelta)
	quien_.add_child(g)
	g._manda()
	return g


## Todavia hay alguien sujetandola
static func ocupada(j: Jugador) -> bool:
	for n in j.get_children():
		if n is IdoloCamara and not (n as IdoloCamara)._suelta:
			return true
		if n is IdoloDespierto and (n as IdoloDespierto).fase == IdoloDespierto.Fase.DESPIERTO:
			return true
	return false


func _manda() -> void:
	quien.camara.aleja = maxf(quien.camara.aleja, _aleja)
	quien.camara.lado = lado(quien)


func _physics_process(dt: float) -> void:
	if _suelta:      # `queue_free` espera al final del cuadro: si le toca otro paso, la volveria a apartar y ya no quedaria quien la devolviera
		return
	queda -= dt
	if queda > 0.0:
		_manda()
	elif quien.repertorio.en_marcha() == null:
		suelta()


func suelta() -> void:
	if _suelta:
		return
	_suelta = true
	queue_free()
	if not ocupada(quien):
		quien.camara.aleja = 0.0
		quien.camara.lado = 0.0
