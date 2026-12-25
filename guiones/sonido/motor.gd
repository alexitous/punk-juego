class_name SonidoMotor
extends Node
## Quien mezcla fuera de la web (Android, escritorio): los mismos archivos, con los altavoces de Godot. Las voces y los volumenes ya vienen decididos de Sonido.
## Cada toma se abre la primera vez que suena, que son dos milesimas.

const ARCHIVO := "res://sonidos/efectos.bin"
const INDICE := "res://sonidos/efectos.json"
const FUNDE := 2.4

var _tomas: Array = []         ## [donde empieza, cuanto ocupa, nombre, fuerte]
var _bucles := {}
var _musicas := {}
var _abiertas := {}
var _voces: Array[AudioStreamPlayer3D] = []
var _sin_sitio: Array[AudioStreamPlayer] = []
var _suenan := {}              ## ambiente -> [altavoz, volumen]
var _musica: AudioStreamPlayer
var _se_va: AudioStreamPlayer
var _efectos := true


func _ready() -> void:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(INDICE))
	if d is Dictionary:
		_tomas = d["tomas"]
		_bucles = d["bucles"]
		_musicas = d["musica"]
	for i in Sonido.VOCES:
		var a := AudioStreamPlayer3D.new()      # el volumen ya viene hecho: del sitio solo saca el lado
		a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		a.top_level = true
		add_child(a)
		_voces.append(a)
		var b := AudioStreamPlayer.new()
		add_child(b)
		_sin_sitio.append(b)
	if AudioServer.get_bus_effect_count(0) == 0:      # al final de todo, lo que impide que diez explosiones juntas saturen
		var tope := AudioEffectHardLimiter.new()
		tope.ceiling_db = -1.0
		AudioServer.add_bus_effect(0, tope)
	_musica = AudioStreamPlayer.new()
	_se_va = AudioStreamPlayer.new()
	add_child(_musica)
	add_child(_se_va)


func _toma(i: int) -> AudioStreamMP3:
	if not _abiertas.has(i):
		var f := FileAccess.open(ARCHIVO, FileAccess.READ)
		if f == null or i >= _tomas.size():
			return null
		f.seek(int(_tomas[i][0]))
		var m := AudioStreamMP3.new()
		m.data = f.get_buffer(int(_tomas[i][1]))
		_abiertas[i] = m
	return _abiertas[i]


func toca(i: int, voz: int, volumen: float, tono: float, donde: Vector3) -> void:
	var m := _toma(i)
	if m == null:
		return
	_voces[voz].stop()
	_sin_sitio[voz].stop()
	var a: Node = _voces[voz] if donde.is_finite() else _sin_sitio[voz]
	if a is AudioStreamPlayer3D:
		(a as AudioStreamPlayer3D).global_position = donde
	a.set("stream", m)
	a.set("volume_db", linear_to_db(volumen))
	a.set("pitch_scale", tono)
	a.call("play")


func calla(voz: int) -> void:
	_voces[voz].stop()
	_sin_sitio[voz].stop()


func ambiente(nombre: String, volumen: float, tono: float) -> void:
	if volumen > 0.0 and not _suenan.has(nombre) and _bucles.has(nombre):
		var m: AudioStreamMP3 = _toma(int(_bucles[nombre][0]))
		_da_vueltas(m, _bucles[nombre].slice(1))
		var a := AudioStreamPlayer.new()
		a.stream = m
		a.volume_db = -60.0
		add_child(a)
		a.play()
		_suenan[nombre] = [a, 0.0]
	if _suenan.has(nombre):
		_suenan[nombre][1] = volumen
		(_suenan[nombre][0] as AudioStreamPlayer).pitch_scale = tono


## Lo que se repite lleva al final un trozo de su principio: se vuelve a donde ese trozo empieza, y no se nota
func _da_vueltas(m: AudioStreamMP3, trozo: Array) -> void:
	m.loop = true
	m.loop_offset = maxf(0.0, m.get_length() - (float(trozo[1]) - float(trozo[0])))


func musica(nombre: String) -> void:
	var antes := _se_va
	_se_va = _musica
	_musica = antes
	_musica.stop()
	var f := "res://sonidos/musica/%s.mp3" % nombre
	if nombre != "" and ResourceLoader.exists(f):
		var m: AudioStreamMP3 = load(f)
		_da_vueltas(m, _musicas[nombre])
		_musica.stream = m
		_musica.volume_db = -60.0
		_musica.play()


func volumenes(efectos: bool, _con_musica: bool) -> void:
	_efectos = efectos


func _process(dt: float) -> void:
	_acerca(_musica, 1.0, dt / FUNDE)
	_acerca(_se_va, 0.0, dt / FUNDE)
	for n: String in _suenan.keys():
		var a: AudioStreamPlayer = _suenan[n][0]
		_acerca(a, _suenan[n][1], dt * 1.5)
		if _suenan[n][1] <= 0.0 and not a.playing:
			a.queue_free()
			_suenan.erase(n)


func _acerca(a: AudioStreamPlayer, a_cuanto: float, paso: float) -> void:
	if not a.playing:
		return
	var v := move_toward(db_to_linear(a.volume_db), a_cuanto, paso)
	a.volume_db = linear_to_db(maxf(v, 0.0008))
	if v <= 0.001 and a_cuanto <= 0.0:
		a.stop()
