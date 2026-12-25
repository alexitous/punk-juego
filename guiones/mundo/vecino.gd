class_name Vecino
extends Node3D
## Alguien de la isla que no pelea: esta en su sitio, haciendo lo suyo, y se vuelve hacia quien se le acerca. No es un Luchador: ni se le puede dar ni sale en el mapa.
## Lo que cuenta sale de Charlas; con quien se habla y como se lee, en Gente.

const ALTO := 1.86             ## metros hasta la coronilla, para el bocadillo
const VE := 6.5                ## metros a los que se vuelve a mirar...
const GIRA := 3.4              ## ...y radianes por segundo a los que gira
const DUERME := 45.0           ## metros a los que ni se mueve: no se le distingue
const FUNDE := 0.22
const TEME := 8.0              ## metros a los que una pelea lo hace agacharse

var quien := ""                ## su clave en Charlas.QUIENES
var mira := 0.0                ## hacia donde esta cuando no hay nadie
var hablando := false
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


static func pon(juego: Node3D, ficha: Dictionary) -> Vecino:
	var v := Vecino.new()
	v.quien = ficha["quien"]
	v.mira = ficha.get("mira", 0.0)
	v._pose = ficha.get("pose", "idle")
	v.position = ficha["donde"]
	v.rotation.y = v.mira
	v.name = "Vecino_" + v.quien
	juego.add_child(v)
	return v


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var d: Dictionary = Charlas.QUIENES[quien]
	var piel := Uniforme.pintura(d["ropa"])
	if d.has("tinte"):
		piel.set_shader_parameter("color_zona", d["tinte"])
	_modelo = Uniforme.viste(piel, d["ropa"])
	add_child(_modelo)
	Uniforme.complementa(_modelo, quien, d["ropa"], d.get("tinte", Color.WHITE))
	_repro = _modelo.find_children("*", "AnimationPlayer", true, false)[0]
	_repro.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	for n: String in ["idle", "agacha", _pose]:
		_repro.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	_repro.animation_finished.connect(func(_n: StringName) -> void: _vuelve())
	_repro.play(_pose)
	_repro.seek(randf() * _repro.current_animation_length, true)
	_t = randf() * 6.0


func cabeza() -> Vector3:
	return global_position + Vector3.UP * (ALTO + 0.28)


## Un gesto suelto, y vuelve a lo suyo
func gesto(toma: String, ritmo := 1.0) -> void:
	if _repro.has_animation(toma) and not asustado:
		_haciendo = toma
		_repro.play(toma, FUNDE, ritmo)


func _vuelve() -> void:
	_haciendo = ""
	_repro.play("agacha" if asustado else "idle" if hablando else _pose, FUNDE)


func habla(si: bool) -> void:
	hablando = si
	if _haciendo == "":
		_vuelve()


## Lo lleva Gente, que sabe donde esta quien juega
func atiende(a: Vector3, dt: float) -> void:
	var d := a - global_position
	d.y = 0.0
	var lejos := d.length()
	var anda := lejos < DUERME
	if _repro.active != anda:
		_repro.active = anda
	if not anda:
		return
	var hacia := atan2(d.x, d.z) if hablando or lejos < VE and _pose == "idle" else mira
	rotation.y = rotate_toward(rotation.y, hacia, GIRA * dt * clampf(absf(angle_difference(rotation.y, hacia)) * 2.0, 0.25, 1.0))
