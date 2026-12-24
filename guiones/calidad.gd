class_name Calidad
extends Node
## Ajusta sola la resolucion del 3D para mantener la fluidez. Los controles y los textos van siempre a resolucion completa.
## Si al bajarla no se gana fluidez es que falta procesador, no tarjeta grafica: entonces la devuelve, que si no se veria borroso para nada.
## En la web se puede fijar a mano con ?escala=0.8

const PIXELES := 1100000.0   ## tope de partida: pixeles que se dibujan en 3D
const MINIMA := 0.45
const MAXIMA := 0.99         ## nunca 1: a esa escala Godot usa otra variante de cada sombreador, y al bajar de ahi habria que compilarlos todos en plena pelea
const META := 60.0
const SE_NOTA := 0.82        ## con la escala por debajo de esta parte de la de partida ya se puede juzgar si sirve de algo
const GANA := 1.10           ## lo que tienen que haber subido entonces los fps para que compense; si se baja mas, mas
const PIERDE := 0.92         ## al devolverla, si los fps caen por debajo de esta parte es que si servia
const CALMA := 40.0          ## segundos hasta volver a probar cuando no ha servido; cada vez, el doble
const CALMA_MAXIMA := 320.0

var fps := 0.0
var fija := false

var _vista: Viewport
var _cuadros := 0
var _tiempo := 0.0
var _espera := 2.5           ## segundos sin medir tras arrancar o cambiar algo
var _malas := 0
var _buenas := 0
var _suma := 0.0
var _techo := MAXIMA         ## escala mas alta que no ha dado problemas
var _maxima := MAXIMA
var _antes := 0.0            ## fps cuando empezo a bajar; 0 si no esta bajando
var _partida := 1.0          ## y la escala que habia
var _calma := 0.0
var _otra := CALMA
var _baja := 0.0             ## fps que daba con la escala baja, mientras se comprueba que con la alta va igual
var _escala_baja := 1.0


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
	_antes = 0.0
	_calma = 0.0
	_otra = CALMA
	_baja = 0.0
	_pon(clampf(sqrt(PIXELES / maxf(1.0, v.x * v.y)), MINIMA, 1.0))


func _pon(e: float) -> void:
	_vista.scaling_3d_scale = minf(snappedf(e, 0.01), MAXIMA)
	_espera = 1.2
	_malas = 0
	_buenas = 0
	_suma = 0.0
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
	var v := _cuadros / _tiempo
	_cuadros = 0
	_tiempo = 0.0
	mide(v)


## Una vez por segundo, con los fps de ese segundo
func mide(v: float) -> void:
	fps = v
	if fija:
		return
	_calma = maxf(0.0, _calma - 1.0)
	var e := _vista.scaling_3d_scale
	if v >= META * 0.86:
		_malas = 0
		_suma = 0.0
		_antes = 0.0
		_buenas = _buenas + 1 if v > META * 0.96 else 0
		if _buenas >= 5 and e + 0.05 <= _techo:
			_pon(minf(_techo, e + 0.08))
		return
	_buenas = 0
	_malas += 1
	_suma += v
	if _malas < 2:
		return
	var media := _suma / _malas
	_malas = 0
	_suma = 0.0
	if _calma > 0.0:
		if _baja > 0.0 and media < _baja * PIERDE:   # si que servia: vuelve a la baja
			_calma = 0.0
			_antes = media
			_partida = e
			_pon(_escala_baja)
		_baja = 0.0
		return
	if _antes == 0.0:
		_antes = media
		_partida = e
	elif e <= _partida * SE_NOTA or e <= MINIMA + 0.005:
		# siempre contra el principio: por casualidad puede parecer una vez que ha servido, pero no dos
		if media < _antes * pow(GANA, log(e / _partida) / log(SE_NOTA)):
			_techo = _maxima
			_calma = _otra
			_otra = minf(_otra * 2.0, CALMA_MAXIMA)
			_antes = 0.0
			_baja = media
			_escala_baja = e
			_pon(_partida)
			return
	if e > MINIMA + 0.005:
		_techo = minf(_techo, e - 0.04)
		_pon(maxf(MINIMA, e * clampf(sqrt(media / META), 0.78, 0.94)))
	elif _vista.msaa_3d != Viewport.MSAA_DISABLED:
		_vista.msaa_3d = Viewport.MSAA_DISABLED
		_espera = 1.2


func texto() -> String:
	return "3D %d %%%s" % [roundi(_vista.scaling_3d_scale * 100.0), "   cpu" if _calma > 0.0 else ""]   # cpu: falta procesador, no tarjeta
