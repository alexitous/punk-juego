class_name TecnicaRafaga
extends Tecnica
## Rafaga: la mano se vuelve un canon giratorio que escupe remaches al rojo mientras se mantiene pulsado. Apunta solo y deja andar en cualquier direccion.

const MANO := "hand_r"           ## la que extiende la toma "apunta"
const HOMBRO := Vector3(-0.13, 1.39, 0.0)     ## de donde sale la linea de tiro, en ejes del personaje
const ALCANCE := 18.0
const ARRANQUE := 0.2            ## segundos que tardan los tubos en coger velocidad
const CADENCIA := 10.0           ## remaches por segundo
const DANO := 2.5
const EMPUJE := 0.6
const DISPERSION := 0.021        ## radianes
const AGUANTA := 4.0             ## segundos de fuego seguido antes de recalentarse
const PASO := 0.55
const RECARGA_CORTA := 0.3       ## si apenas ha disparado; crece con el calor
const RECARGA_LARGA := 2.0
const RECARGA_CALIENTE := 3.0    ## si se recalienta
const ECHA_HUMO := 0.9           ## recalentado, lo que tarda en volver a ser mano
const HOMBRO_CAMARA := 0.55      ## metros que se aparta la camara, para que el cuerpo no tape al blanco

var canon: Canones
var remaches: Remaches

var _t := 0.0
var _fuego := 0.0                ## segundos que lleva disparando
var _falta := 0.0
var _blanco: Luchador
var _fijo := 0.0                 ## segundos hasta poder cambiar de blanco


func _init() -> void:
	super("rafaga", "Ráfaga")


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_fuego = 0.0
	_falta = 0.0
	_fijo = 0.0
	_blanco = null
	canon = Canones.giratorio()
	j.transforma.pon(MANO, canon)
	canon.viste()
	remaches = Remaches.crea(j.get_parent(), j.global_position)
	remaches.de = j
	remaches.dano = DANO
	remaches.empuja = EMPUJE
	j.postura(true, 0.0, "apunta")
	j.camara.lado = HOMBRO_CAMARA
	_apunta(j, 0.0)


func suelta(quien: Luchador) -> void:
	if activa:
		_acaba(quien as Jugador, false)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	var rumbo := _apunta(j, dt)
	canon.regimen = clampf(_t / ARRANQUE, 0.0, 1.0)
	if _t < ARRANQUE:
		return
	if _fuego > AGUANTA - 0.5 * dt:
		_acaba(j, true)
		return
	_falta -= dt
	if _falta <= 0.0:
		_falta += 1.0 / CADENCIA
		_dispara(j, rumbo)
	_fuego += dt
	canon.fuego = _fuego / AGUANTA
	canon.humea = 5.0 * smoothstep(0.55, 1.0, canon.fuego)


## Mira al blanco o al frente de la camara, y devuelve la direccion en la que hay que disparar
func _apunta(j: Jugador, dt: float) -> Vector3:
	_fijo -= dt
	var b := j.blanco(ALCANCE)
	if b != _blanco and (_fijo <= 0.0 or not is_instance_valid(_blanco) or not _blanco.en_pie()):
		_blanco = b
		_fijo = 0.4
	var hombro := j.global_transform * HOMBRO
	var fin: Vector3
	if _blanco != null:
		fin = _blanco.pecho()
		fin += Vector3(_blanco.velocity.x, 0.0, _blanco.velocity.z) * hombro.distance_to(fin) / Remaches.RAPIDEZ
	else:   # sin nadie delante, barre el suelo a lo lejos
		fin = j.global_position + Vector3(-sin(j.camara.guinada), 0.0, -cos(j.camara.guinada)) * ALCANCE
	var d := fin - j.global_position
	j.apunta = atan2(d.x, d.z)
	var rumbo := (fin - hombro).normalized()
	canon.hacia = rumbo
	return rumbo


func _dispara(j: Jugador, rumbo: Vector3) -> void:
	var lado := rumbo.cross(Vector3.UP).normalized()
	var a := randf() * TAU
	var abre := sqrt(randf()) * DISPERSION
	var d := (rumbo + (lado * cos(a) + lado.cross(rumbo) * sin(a)) * abre).normalized()
	canon.dispara()
	remaches.dispara(j.global_transform * HOMBRO, canon.boca.global_position, d)
	# el casquillo salta del tambor hacia fuera
	remaches.casquillo(canon.cuna.global_position + rumbo * 0.10 + lado * 0.14, lado * randf_range(1.3, 2.3) + Vector3.UP * randf_range(1.6, 2.6) - rumbo * randf_range(0.0, 0.8))
	j.camara.sacude(0.005, 0.12)


func _acaba(j: Jugador, recalentado: bool) -> void:
	activa = false
	espera = RECARGA_CALIENTE if recalentado else lerpf(RECARGA_CORTA, RECARGA_LARGA, _fuego / AGUANTA)
	recarga = espera
	j.postura(false)
	j.camara.lado = 0.0
	j.apunta = NAN
	remaches.acaba()
	canon.regimen = 0.0
	canon.hacia = Vector3.ZERO
	if recalentado:
		# baja el brazo con los tubos al rojo echando humo y, al rato, vuelve a ser mano
		canon.resopla(6, 0.0)
		canon.humea = 20.0
		var t := canon.create_tween()
		t.tween_property(canon, "fuego", 0.35, ECHA_HUMO)
		t.tween_callback(j.transforma.quita.bind(MANO, canon))
	else:
		canon.humea = 0.0
		j.transforma.quita(MANO, canon)
	canon = null
	remaches = null
	_blanco = null


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	var c := Canones.giratorio()
	padre.add_child(c)
	Aspecto.forja(c)
	c.viste()
	c.set_process(false)
	c.destello.visible = true
	var r := Remaches.crea(padre, Vector3.ZERO)
	r.casquillo(Vector3.ZERO, Vector3.ZERO)
	r.set_physics_process(false)
	Explosion.Nube.crea(padre, Vector3.ZERO, 2).bocanada(Vector3.ZERO, Vector3.ZERO, 1.0, 1.0, 0.5)


## Canon de lado: tambor, tres tubos con su abrazadera y tres remaches saliendo
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var g := maxf(3.0, r * 0.16)
	lienzo.draw_rect(Rect2(c + Vector2(-r, -r * 0.46), Vector2(r * 0.62, r * 0.92)), col)
	lienzo.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.86, r * 0.46), c + Vector2(-r * 0.50, r * 0.46), c + Vector2(-r * 0.62, r * 0.92), c + Vector2(-r * 0.98, r * 0.92)]), col)
	for i in 3:
		var y := r * 0.32 * (i - 1)
		lienzo.draw_line(c + Vector2(-r * 0.40, y), c + Vector2(r * 0.34, y), col, g, true)
		var x := r * (0.56 + 0.12 * float(i == 1))
		lienzo.draw_line(c + Vector2(x, y), c + Vector2(x + r * 0.34, y), col, g * 0.85, true)
	lienzo.draw_line(c + Vector2(r * 0.16, -r * 0.46), c + Vector2(r * 0.16, r * 0.46), col, g * 0.9, true)
	return true
