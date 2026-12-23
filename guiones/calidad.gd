class_name Calidad
extends Node
## Ajusta sola la resolucion del 3D para mantener la fluidez. Los controles y los textos van siempre a resolucion completa.
## En la web se puede fijar a mano con ?escala=0.8

const PIXELES := 1100000.0   ## tope de partida: pixeles que se dibujan en 3D
const MINIMA := 0.45
const META := 60.0

var fps := 0.0
var fija := false

var _vista: Viewport
var _cuadros := 0
var _tiempo := 0.0
var _espera := 2.5           ## segundos sin medir tras arrancar o cambiar algo
var _malas := 0
var _buenas := 0
var _techo := 1.0            ## escala mas alta que no ha dado problemas
var _maxima := 1.0


func _ready() -> void:
	_vista = get_viewport()
	var pedida := ""
	if OS.has_feature("web"):
		pedida = str(JavaScriptBridge.eval("new URLSearchParams(location.search).get('escala') || ''", true))
	fija = pedida.is_valid_float() or not (OS.has_feature("web") or OS.has_feature("mobile"))
	if fija:
		_vista.scaling_3d_scale = clampf(pedida.to_float(), 0.25, 1.0) if pedida.is_valid_float() else 1.0
		return
	get_window().size_changed.connect(_reinicia)
	_reinicia()


func _reinicia() -> void:
	var v := Vector2(get_window().size)
	_techo = _maxima
	_pon(clampf(sqrt(PIXELES / maxf(1.0, v.x * v.y)), MINIMA, 1.0))


func _pon(e: float) -> void:
	_vista.scaling_3d_scale = snappedf(e, 0.01)
	_espera = 1.2
	_malas = 0
	_buenas = 0
	_cuadros = 0
	_tiempo = 0.0


func _process(dt: float) -> void:
	# un tiron suelto o volver de otra aplicacion no cuentan
	if dt > 0.4:
		_cuadros = 0
		_tiempo = 0.0
		return
	if _espera > 0.0:
		_espera -= dt
		return
	_cuadros += 1
	_tiempo += dt
	if _tiempo < 1.0:
		return
	fps = _cuadros / _tiempo
	_cuadros = 0
	_tiempo = 0.0
	if fija:
		return
	var e := _vista.scaling_3d_scale
	if fps < META * 0.86:
		_malas += 1
		_buenas = 0
		if _malas >= 2:
			if e > MINIMA + 0.005:
				_techo = minf(_techo, e - 0.04)
				_pon(maxf(MINIMA, e * clampf(sqrt(fps / META), 0.78, 0.94)))
			elif _vista.msaa_3d != Viewport.MSAA_DISABLED:
				_vista.msaa_3d = Viewport.MSAA_DISABLED
				_espera = 1.2
			_malas = 0
	else:
		_malas = 0
		_buenas = _buenas + 1 if fps > META * 0.96 else 0
		if _buenas >= 5 and e + 0.05 <= _techo:
			_pon(minf(_techo, e + 0.08))


func texto() -> String:
	return "3D %d %%" % roundi(_vista.scaling_3d_scale * 100.0)
