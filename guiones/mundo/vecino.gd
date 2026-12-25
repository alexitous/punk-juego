class_name Vecino
extends Node3D
## Alguien de la isla que no pelea: esta en su sitio, haciendo lo suyo, y se vuelve hacia quien se le acerca. No es un Luchador: ni se le puede dar ni sale en el mapa.
## Con `ronda` en su ficha (sitios, en redondo) pasea de uno a otro. Se para en cuanto tiene cerca a quien juega: ni lo empuja, ni le corta el paso, ni se le va a media frase.
## Lo que cuenta sale de Charlas; con quien se habla y como se lee, en Gente.

const ALTO := 1.86             ## metros hasta la coronilla, para el bocadillo
const VE := 6.5                ## metros a los que se vuelve a mirar...
const GIRA := 3.4              ## ...y radianes por segundo a los que gira
const DUERME := 45.0           ## metros a los que ni se mueve: no se le distingue
const FUNDE := 0.22
const TEME := 8.0              ## metros a los que una pelea lo hace agacharse
const PASEA := 0.95            ## metros por segundo de quien hace su ronda
const ZANCADA := 1.02          ## y los que anda en una vuelta de «walk» (Jugador.ciclo)
const PARA := 4.2              ## metros a los que lo espera parado...
const SIGUE := 5.6             ## ...y a los que sigue
const DESCANSA := 3.0          ## segundos que se queda en cada sitio

var quien := ""                ## su clave en Charlas.QUIENES
var mira := 0.0                ## hacia donde esta cuando no hay nadie
var hablando := false
var ronda: Array = []          ## vacia, no se mueve
var ve := VE
var gira := GIRA
var teme := TEME
var jaleo := Vector3.INF       ## donde es la pelea que lo asusta (Gente)
var susto := 0.0               ## segundos que le quedan de uno que no es por una pelea: ha visto caerse una casa (Derrumbes)
var asustado := false:         ## hay pelea al lado: se agacha hasta que se vayan
	set(v):
		if v != asustado:
			asustado = v
			_vuelve()

var _modelo: Node3D
var _repro: AnimationPlayer
var _pose := "idle"
var _haciendo := ""            ## la toma suelta que hace ahora: un saludo, un gesto al hablar
var _t := 0.0
var _va := 0                   ## a que sitio de su ronda va
var _anda := false
var _cerca := false
var _para := 0.0
var _acaba := 0.0              ## segundos que le quedan al gesto. No vale esperar a que avise la toma: alguna la ha puesto otro a repetirse, y esas no acaban
var _farol: Node3D


static func pon(juego: Node3D, ficha: Dictionary) -> Vecino:
	var v := Vecino.new()
	v.quien = ficha["quien"]
	v.mira = ficha.get("mira", 0.0)
	v._pose = ficha.get("pose", "idle")
	v.ronda = ficha.get("ronda", [])
	v.position = ficha["donde"]
	v.rotation.y = v.mira
	v.name = "Vecino_" + v.quien
	juego.add_child(v)
	return v


## Como es: nombre, ropa, tinte
func datos() -> Dictionary:
	return Charlas.QUIENES[quien]


func nombre() -> String:
	return datos()["nombre"]


## Con la voz de quien habla (SonidoDirector.VOCES)
func voz() -> String:
	return quien


func _se_cuelga(d: Dictionary) -> void:
	Uniforme.complementa(_modelo, quien, d["ropa"], d.get("tinte", Color.WHITE))


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var d := datos()
	var piel := Uniforme.pintura(d["ropa"])
	if d.has("tinte"):
		piel.set_shader_parameter("color_zona", d["tinte"])
	_modelo = Uniforme.viste(piel, d["ropa"])
	add_child(_modelo)
	_se_cuelga(d)
	_repro = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	_repro.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	if d.get("farol", false):
		_cuelga_el_farol()
	for n: String in ["idle", "agacha", "walk", _pose]:
		_repro.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_repro.animation_finished.connect(func(_n: StringName) -> void: _vuelve())
	_repro.play(_pose)
	_repro.seek(randf() * _repro.current_animation_length, true)
	_t = randf() * 6.0


## El de la mano izquierda. Cuelga: siempre derecho
func _cuelga_el_farol() -> void:
	_farol = Sereno.farol()
	var mano := BoneAttachment3D.new()
	mano.bone_name = "hand_l"
	mano.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	(_modelo.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).add_child(mano)
	mano.add_child(_farol)
	_farol.top_level = true
	_farol.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF


func cabeza() -> Vector3:
	return global_position + Vector3.UP * (ALTO + 0.28)


## Un gesto suelto, y vuelve a lo suyo
func gesto(toma: String, ritmo := 1.0) -> void:
	if _repro.has_animation(toma) and not asustado:
		_haciendo = toma
		_acaba = _repro.get_animation(toma).length / ritmo
		_repro.play(toma, FUNDE, ritmo)


func _vuelve() -> void:
	_haciendo = ""
	if _anda and not asustado and not hablando:
		_repro.play("walk", FUNDE, PASEA * _repro.get_animation("walk").length / ZANCADA)
	else:
		_repro.play("agacha" if asustado else "idle" if hablando else _pose, FUNDE)


func habla(si: bool) -> void:
	hablando = si
	if _haciendo == "":
		_vuelve()


## Algo gordo al lado, y no es una pelea: se agacha, o echa a correr si es de los que andan por ahi (Paisano)
func se_asusta(de: Vector3, dura: float) -> void:
	susto = dura
	jaleo = de
	asustado = true


## Lo lleva Gente, que sabe donde esta quien juega
func atiende(a: Vector3, dt: float) -> void:
	susto = maxf(0.0, susto - dt)
	var d := a - global_position
	d.y = 0.0
	var lejos := d.length()
	var anda := lejos < DUERME
	if _repro.active != anda:
		_repro.active = anda
	if not anda:
		return
	if _haciendo != "":
		_acaba -= dt
		if _acaba <= 0.0:
			_vuelve()
	var pasea := _pasea(lejos, dt)
	var hacia := atan2(d.x, d.z) if hablando or lejos < ve and _pose == "idle" and not pasea else mira
	rotation.y = rotate_toward(rotation.y, hacia, gira * dt * clampf(absf(angle_difference(rotation.y, hacia)) * 2.0, 0.25, 1.0))
	if _farol != null:
		_t += dt
		_farol.global_transform = Transform3D(Basis.from_euler(Vector3(0.10 * sin(_t * 3.1), rotation.y, 0.13 * sin(_t * 4.3))), (_farol.get_parent() as Node3D).global_position + Vector3.DOWN * 0.02)


## Un paso de su ronda. Devuelve si anda
func _pasea(lejos: float, dt: float) -> bool:
	if ronda.is_empty():
		return false
	_cerca = lejos < (SIGUE if _cerca else PARA)
	_para -= dt
	var d: Vector3 = ronda[_va] - global_position
	d.y = 0.0
	var anda := not _cerca and not hablando and not asustado and _haciendo == "" and _para <= 0.0
	if anda and d.length() < 0.12:
		_va = (_va + 1) % ronda.size()
		_para = DESCANSA
		anda = false
	if anda:
		mira = atan2(d.x, d.z)
		if absf(angle_difference(rotation.y, mira)) < 0.6:      # antes se vuelve
			global_position += d.normalized() * minf(PASEA * dt, d.length())
	if anda != _anda:
		_anda = anda
		if _haciendo == "":
			_vuelve()
	return anda
