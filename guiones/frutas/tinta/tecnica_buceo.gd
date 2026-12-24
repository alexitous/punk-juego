class_name TecnicaBuceo
extends Tecnica
## Buceo: mientras se mantiene, se hunde en el suelo y nada como una mancha; ni lo ven ni lo tocan.
## Al soltar, o a los cuatro segundos, sale de un salto dentro de una columna de tinta que hiere y lanza hacia arriba.

enum Fase { QUIETO, HUNDE, ABAJO, SALTA, POSA }

const MAXIMO := 4.0           ## segundos bajo el suelo, contando lo que tarda en hundirse
const HUNDE := 0.2
const RAPIDEZ := 8.5
const ACELERA := 60.0
const HONDO := 2.05           ## metros que baja el cuerpo
const SALTO := 6.2            ## m/s: sube un metro
const COLUMNA := 2.5
const DANO := 18.0
const ELEVA := 5.0
const ALCANCE := 2.3
const RECARGA_MIN := 2.0
const RECARGA_MAX := 6.0
const EN_PIE := 0.20          ## segundos que la columna sigue parando lo que le llegue

var _fase := Fase.QUIETO
var _t := 0.0                 ## segundos en la fase
var _usado := 0.0
var _soltado := false
var _puesto := false          ## hay estados suyos en el personaje
var _v := Vector3.ZERO
var _vy := 0.0
var _buzo: TintaBuzo
var _ficha: Choque.Ataque     ## la columna con que sale
var _pie := Vector3.ZERO
var _j: Jugador


func _init() -> void:
	super("buceo", "Buceo")


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	_j = j
	activa = true
	_puesto = true
	_soltado = false
	_usado = 0.0
	_v = Vector3(j.velocity.x, 0.0, j.velocity.z)
	_pasa(Fase.HUNDE)
	TintaVelo.quita(j)   # si aun iba oculto por el doble, desde aqui se encarga el buceo
	j.oculto = true
	j.intocable = true
	j.en_aire(true, "agacha")
	j.camara.aleja = 0.9
	_buzo = TintaBuzo.new()
	_buzo.quien = j
	_buzo.tecnica = self
	_buzo.position = j.global_position
	j.get_parent().add_child(_buzo)
	TintaSalpica.lanza(j.get_parent(), j.global_position + Vector3.UP * 0.05, Vector3.UP * 0.9, 3.0, 1.1, 1.1, 0.7, 0.6)


func suelta(_quien: Luchador) -> void:
	_soltado = true


func _pasa(f: Fase) -> void:
	_fase = f
	_t = 0.0


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not _puesto:
		return
	var j := quien as Jugador
	if not activa:   # no deberia pasar: antes que quedarse escondido, se deshace todo
		aborta(j)
		return
	_t += dt
	_usado += dt
	match _fase:
		Fase.HUNDE:
			var u := clampf(_t / HUNDE, 0.0, 1.0)
			j._modelo.position.y = -HONDO * u * u
			Tintero.tizna(j, u)
			if _t >= HUNDE:
				j.esconde(true)
				_pasa(Fase.ABAJO)
		Fase.ABAJO:
			if _soltado or _usado >= MAXIMO:
				_sale(j)
		Fase.SALTA:
			if _t < EN_PIE:
				_ficha.disco(_pie, ALCANCE, COLUMNA)
			j._modelo.position.y = -1.2 * maxf(0.0, 1.0 - _t / 0.10)
			Tintero.tizna(j, 1.0 - smoothstep(0.12, 0.45, _t))
			if (_t > 0.2 and j.is_on_floor()) or _t > 1.2:
				j.deja_gesto("salto")
				j.gesto("aterriza")
				_pasa(Fase.POSA)
		Fase.POSA:
			if _t > 0.16:
				j.deja_gesto("aterriza")
				_limpia(j)


func _sale(j: Jugador) -> void:
	espera = lerpf(RECARGA_MIN, RECARGA_MAX, clampf((_usado - HUNDE) / (MAXIMO - HUNDE), 0.0, 1.0))
	recarga = espera
	_pasa(Fase.SALTA)
	_vy = SALTO
	j.oculto = false
	j.intocable = false
	j.esconde(false)
	j.en_aire(false)
	j.gesto("salto")
	j.camara.sacude(0.07)
	if is_instance_valid(_buzo):
		_buzo.acaba()
	_buzo = null
	var pie := j.global_position * Vector3(1, 0, 1)
	TintaColumna.brota(j.get_parent(), pie, COLUMNA)
	TintaBorron.deja(j.get_parent(), pie, 1.35, 0.25, 0.8, 0.10)
	TintaSalpica.lanza(j.get_parent(), pie + Vector3.UP * 0.3, Vector3.UP * 1.6, 7.0, 1.7, 0.9, 1.0, 0.95)
	Efectos.aro(j.get_parent(), pie + Vector3.UP * 0.02, ALCANCE, Tintero.INDIGO, 0.4, 0.16)
	_pie = pie
	_ficha = Choque.nuevo(j, "buceo", Callable(), Choque.GOLPE)
	_ficha.disco(pie, ALCANCE, COLUMNA)
	if not _ficha.ahora():   # sale, pero otro ataque se lleva el golpe
		return
	for e in Tintero.enemigos(j):
		var d := e.global_position - pie
		if Vector2(d.x, d.z).length() > ALCANCE or d.y > COLUMNA or e.intocable:
			continue
		if Barrera.detiene(j.get_tree(), pie + Vector3.UP * 0.9, e.pecho(), 0.0, j, 1.0, _ficha) == null:
			Tintero.hiere(e, DANO, Vector3(d.x, 0.0, d.z), 1.2)
			e.eleva(ELEVA)


func mueve(quien: Luchador, v: Vector3, dt: float) -> Vector3:
	var hacia := Tintero.joystick(quien as Jugador)
	match _fase:
		Fase.HUNDE:
			_v = _v.move_toward(hacia * RAPIDEZ * 0.5, ACELERA * dt)
		Fase.ABAJO:
			_v = _v.move_toward(hacia * RAPIDEZ, ACELERA * dt)
		Fase.SALTA:
			_v = _v.move_toward(hacia * Jugador.TROTA, 16.0 * dt)
			var sube := _vy
			_vy -= Luchador.GRAVEDAD * dt
			return Vector3(_v.x, sube, _v.z)
		Fase.POSA:
			_v = v * 0.5
			return Vector3(_v.x, v.y, _v.z)
	return Vector3(_v.x, v.y, _v.z)


## Hay estados suyos en el personaje
func puesto() -> bool:
	return _puesto


func deja() -> void:
	if _puesto:
		_limpia(_j)


## Deja al personaje como estaba, sin columna ni golpe
func aborta(j: Jugador) -> void:
	if recarga <= 0.0:
		espera = RECARGA_MIN
		recarga = espera
	_limpia(j)


func _limpia(j: Jugador) -> void:
	activa = false
	_puesto = false
	_fase = Fase.QUIETO
	j.oculto = false
	j.intocable = false
	j.esconde(false)
	j._modelo.position.y = 0.0
	Tintero.tizna(j, 0.0)
	j.en_aire(false)
	j.camara.aleja = 0.0
	if is_instance_valid(_buzo):
		_buzo.acaba()
	_buzo = null


func muestra(padre: Node3D) -> void:
	var b := TintaBuzo.new()
	padre.add_child(b)
	b.set_process(false)
	b.set_physics_process(false)
	TintaColumna.muestra(padre)


func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	# una cabeza que asoma de la mancha
	var fondo := Color(0.13, 0.12, 0.22) if col.v > 0.5 else Tintero.LILA
	var p := PackedVector2Array()
	for i in 15:
		var a := PI + PI * i / 14.0
		p.append(c + Vector2(cos(a) * r * 0.46, r * 0.24 + sin(a) * r * 0.86))
	lienzo.draw_colored_polygon(p, col)
	for x: float in [-0.19, 0.19]:
		lienzo.draw_circle(c + Vector2(r * x, -r * 0.12), r * 0.10, Color(fondo, col.a))
	for i in 2:
		var ancho := r * (0.78 + 0.32 * i)
		var q := PackedVector2Array()
		for k in 21:
			var a := lerpf(0.06, PI - 0.06, k / 20.0) if i == 1 else TAU * k / 20.0
			q.append(c + Vector2(cos(a) * ancho, r * 0.36 + sin(a) * ancho * 0.34))
		if i == 0:
			q.remove_at(20)
			lienzo.draw_colored_polygon(q, col)
		else:
			lienzo.draw_polyline(q, col, r * 0.10, true)
	return true
