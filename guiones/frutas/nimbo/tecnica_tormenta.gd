class_name TecnicaTormenta
extends Tecnica
## Mientras se mantiene, un anillo de nubes deja caer rayos avisados sobre los enemigos de dentro. Al soltar, uno enorme sobre el.

const DURA := 4.0
const ESPERA := 12.0
const ALTURA := 4.5           ## de la panza de las nubes; a 5,5 m se salian por arriba de la pantalla
const RADIO := 7.0
const PRIMERO := 0.35         ## cuando sale el primer aviso: el anillo ya se esta cerrando
const CADA := 0.35
const AVISA := 0.30
const DANO := 12.0
const ALCANZA := 1.2
const ANCHO := 0.42
const FINAL_AVISA := 0.30     ## del soltar al rayo enorme
const FINAL_DANO := 22.0
const FINAL_ALCANZA := 3.5
const FINAL_FUERZA := 10.0
const FINAL_ANCHO := 0.85
const FINAL_ALTO := 9.0
const ACABA := 0.40           ## lo que tarda en rehacerse despues del grande

enum Fase { MANTIENE, CARGA, REMATE }

var anillo: AnilloNimbo
var caidos := 0               ## rayos soltados
var fase := Fase.MANTIENE
var _t := 0.0
var _sigue := 0.0
var _turno := 0
var _avisos: Array[Dictionary] = []
var _grande: Choque.Ataque    ## el del final


func _init() -> void:
	super("tormenta", "Tormenta")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	fase = Fase.MANTIENE
	_t = 0.0
	_sigue = PRIMERO
	caidos = 0
	_avisos.clear()
	anillo = AnilloNimbo.crea(j, ALTURA, RADIO)
	j.postura(true, 4.2, "invoca")


func suelta(quien: Luchador) -> void:
	if not activa or fase != Fase.MANTIENE:
		return
	fase = Fase.CARGA
	_t = 0.0
	_grande = Choque.nuevo(quien, "tormenta", _anula.bind(quien), Choque.GOLPE)
	if is_instance_valid(anillo):
		anillo.carga()
	MarcasNimbo.de(quien.get_parent()).marca(quien.global_position, FINAL_ALCANZA, FINAL_AVISA, 1.0)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	# lo avisado cae, aunque se suelte en medio
	for k in range(_avisos.size() - 1, -1, -1):
		var a := _avisos[k]
		a["falta"] -= dt
		(a["ficha"] as Choque.Ataque).disco(a["donde"], ANCHO, ALTURA)
		if a["falta"] <= 0.0:
			_avisos.remove_at(k)
			_cae(j, a["donde"], a["ficha"])
			if fase == Fase.REMATE:   # se la han roto
				break
	match fase:
		Fase.MANTIENE:
			_sigue -= dt
			if _sigue <= 0.0:
				_sigue += CADA
				_avisa(j)
			if _t >= DURA:
				suelta(j)
		Fase.CARGA:
			_grande.disco(j.global_position, FINAL_ALCANZA, 2.4)
			if _t >= FINAL_AVISA and _grande.ahora():
				_grande.vivo = false
				fase = Fase.REMATE
				_t = 0.0
				_remata(j)
		Fase.REMATE:
			if _t >= ACABA:
				activa = false
				anillo = null
				recarga = ESPERA
				j.en_aire(false)


## Un ataque mas fuerte puede con uno de sus rayos: se deshace entera y empieza la recarga
func _anula(_punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	if not activa or fase == Fase.REMATE:
		return
	fase = Fase.REMATE
	_t = 0.0
	_avisos.clear()
	if is_instance_valid(anillo):
		anillo.rompe()
	j.postura(false)


## Reparte los avisos entre los enemigos de dentro; sin nadie, caen al azar dentro del anillo
func _avisa(j: Jugador) -> void:
	var l := TrazosNimbo.cerca(j, j.global_position, RADIO)
	var p: Vector3
	if l.is_empty():
		var a := randf() * TAU
		p = j.global_position + Vector3(cos(a), 0.0, sin(a)) * randf_range(2.6, RADIO - 1.0)
	else:
		var e := l[_turno % l.size()]
		p = e.global_position + TrazosNimbo.llano(e.velocity) * AVISA * 0.6
	_turno += 1
	p.y = 0.0
	_avisos.append({"falta": AVISA, "donde": p, "ficha": Choque.nuevo(j, "tormenta", _anula.bind(j), Choque.RAYO)})
	MarcasNimbo.de(j.get_parent()).marca(p, ALCANZA, AVISA, 0.6)


func _cae(j: Jugador, p: Vector3, ficha: Choque.Ataque) -> void:
	caidos += 1
	var hay := is_instance_valid(anillo)   # al anillo lo puede haber borrado otro: a un bot, al volver, se le quita todo
	var a := anillo.boca(p, randf_range(-0.25, 0.25)) if hay else p + Vector3.UP * ALTURA
	var b := p + Vector3.UP * 0.05
	var luces := RayosNimbo.de(j.get_parent())
	if hay:
		anillo.relampago(a)
	j.camara.sacude(0.022, 0.25)
	var q := Barrera.detiene(j.get_tree(), a, b, 0.1, j, 1.0, ficha)
	if q != null:
		luces.rayo(a, q.corta(a, b, 0.1).get("punto", b), ANCHO, 0.0, 0.8, 0.22)
		return
	if not ficha.ahora():
		luces.rayo(a, ficha.corte, ANCHO, 0.0, 0.8, 0.22)
		return
	ficha.vivo = false
	luces.rayo(a, b, ANCHO, 0.0, 0.85, 0.22)
	for e in TrazosNimbo.cerca(j, p, ALCANZA):
		if not TrazosNimbo.tapado(j, a, e.pecho()):
			e.recibe(DANO, TrazosNimbo.llano(e.global_position - p), 1.0)


func _remata(j: Jugador) -> void:
	var p := j.global_position
	var mundo := j.get_parent()
	RayosNimbo.de(mundo).rayo(p + Vector3.UP * FINAL_ALTO, p + Vector3.UP * 1.1, FINAL_ANCHO, 1.0, 1.7, 0.34)
	Efectos.aro(mundo, p, FINAL_ALCANZA * 1.15, RayosNimbo.AMARILLO, 0.5, 0.26)
	Efectos.chispas(mundo, p + Vector3.UP * 0.4, Vector3.UP, RayosNimbo.AMARILLO, 16)
	j.camara.sacude(0.13, 0.5)
	for e in TrazosNimbo.cerca(j, p, FINAL_ALCANZA):
		if Barrera.detiene(j.get_tree(), j.pecho(), e.pecho(), 0.0, j, 1.0, _grande) == null:
			e.recibe(FINAL_DANO, TrazosNimbo.llano(e.global_position - p), FINAL_FUERZA)
	if is_instance_valid(anillo):
		anillo.rompe()
	j.postura(false)
	j.en_aire(true, "agacha")


func paso() -> float:
	return 0.2


func muestra(padre: Node3D) -> void:
	AnilloNimbo.muestra(padre)
	MarcasNimbo.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.13)
	TrazosNimbo.nube(lienzo, c + Vector2(-r * 0.46, -r * 0.34), r * 0.62, col)
	TrazosNimbo.nube(lienzo, c + Vector2(r * 0.46, -r * 0.34), r * 0.62, col)
	TrazosNimbo.rayo(lienzo, c + Vector2(0.0, r * 0.30), r * 0.66, col)
	TrazosNimbo.rayo(lienzo, c + Vector2(-r * 0.64, r * 0.12), r * 0.36, col)
	TrazosNimbo.rayo(lienzo, c + Vector2(r * 0.64, r * 0.12), r * 0.36, col)
	lienzo.draw_line(c + Vector2(-r * 0.62, r * 0.96), c + Vector2(r * 0.62, r * 0.96), col, g, true)
	if activa and fase == Fase.MANTIENE:
		TrazosNimbo.queda(lienzo, c, r, col, 1.0 - _t / DURA)
	return true
