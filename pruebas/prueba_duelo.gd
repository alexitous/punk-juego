extends "res://pruebas/prueba_viaje.gd"
## La pelea con el dueno de una isla (Duelo, Dueno, Pregonera): espera en su pista, los demas se apartan, canta cada ataque antes de hacerlo, a media pelea miente con
## la palabra y nunca con el color, y el premio se da una vez. PARTES=basico,avisos,deja,pista,gana,pierde,embarca,fotos. ISLA=<id>: en esa y con su ficha; sin ella, en
## la plaza de Albada, que no tiene dueno. Si el de esa isla tiene su propia prueba (SUYA), solo lo que hacen todos.

const DE_MENTIRA := {"dueno": {"es": "pregonera", "quien": "La pregonera de la feria", "fruta": "verbena", "nivel": 7}, "pista": Vector3(0.0, 0.0, 4.0)}

## quien tiene la suya, y lo que de esta hace como todos. Ni miente con la palabra ni se sienta al caer: el cabo no aparta a los suyos y al sereno lo tumba el sueno
const SUYA := {"cabo": ["deja", "pierde", "embarca"], "sereno": ["deja", "pista", "pierde", "embarca"]}

var isla := Islas.PRIMERA
var duelo: Duelo
var oidos: Array[Dictionary] = []      ## lo que ha cantado: que, tinte, cuando y en que fase
var hechos: Array[Dictionary] = []     ## lo que ha hecho: cual, cuando, y con que anuncio
var _oye := false
var _cuadro := 0
var _hacia: Tecnica


## En el sitio de lo que se mueve en la isla: apunta cuando le dicen que ya no manda nadie
class Testigo:
	extends Node3D

	var veces := []

	func libre(ya: bool) -> void:
		veces.append(ya)


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	if OS.get_environment("ISLA") != "":
		isla = OS.get_environment("ISLA")
	else:
		Islas.prueba[isla] = _de_mentira()
	Partida.archivo = "user://prueba_duelo_%d.json" % OS.get_process_id()
	Partida.borra()
	v.donde = isla
	juego.pon_isla(isla)
	duelo = juego.duelo
	juego.empieza_carrera()
	j.progreso.guarda = true
	j.progreso.talentos.pon_nivel(_nivel())
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	await _espera(6)
	var partes := OS.get_environment("PARTES").split(",", false)
	var de: String = Islas.ficha(isla)["dueno"]["es"]
	if SUYA.has(de) and partes.is_empty() and get_script().resource_path.ends_with("/prueba_duelo.gd"):      # las que salen de esta (prueba_sereno) lo hacen todo
		print("OK    quien manda en %s tiene su prueba: aqui, lo que hacen todos; lo suyo, en prueba_%s" % [isla, de])
		partes = PackedStringArray(SUYA[de])
	for par: Array in _partes():
		if partes.is_empty() or par[0] in partes:
			await par[1].call()
	Partida.borra()


# lo que cambia de un dueno a otro (prueba_encuadernadora)
func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["deja", _se_va], ["pista", _en_su_pista], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return DE_MENTIRA


## El que lleva quien juega
func _nivel() -> int:
	return 7


## Como se queda al caer
func _bien_caida() -> bool:
	return VerbenaCuerpo.de(duelo.dueno).postura == VerbenaCuerpo.SENTADO


## Un golpe que le quita esa parte de la vida. Sin la cascara que le da su fruta (Dotes), que a veces se lo tragaba entero
func _le_da(parte: float) -> void:
	var d := duelo.dueno
	if d.dotes != null:
		d.dotes._cascara = 0.0
	d.recibe(d.vida_maxima * parte, Vector3.FORWARD, 0.0)


## A esos metros del centro de la pista, mirandola
func _a(metros: float, angulo := 0.0) -> void:
	var c := duelo.global_position
	j.global_position = juego.escenario.sitio_libre(c + Vector3(sin(angulo), 0.0, cos(angulo)) * metros, 0.5)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	j.camara.guinada = atan2(j.global_position.x - c.x, j.global_position.z - c.z)
	j.camara.coloca()


## A esos metros, por el primer lado en el que haya donde ponerse: de una pista cerrada (el patio de Fuerte Cerrojo) no se sale por cualquiera
func _lejos(metros: float) -> void:
	var c := duelo.global_position
	for k in 16:
		var p := c + Vector3(sin(k * TAU / 16.0), 0.0, cos(k * TAU / 16.0)) * metros
		if juego.escenario.sitio_libre(p, 0.5).distance_to(p) < 1.0:
			_a(metros, k * TAU / 16.0)
			return
	_a(metros)


## El primer lado en el que, a esos metros, no hay nada detras que le quite sitio a la camara: en el patio de Fuerte Cerrojo estan los pilares
func _despejado(metros: float) -> float:
	var c := duelo.global_position
	for k in 16:
		var d := Vector3(sin(k * TAU / 16.0), 0.0, cos(k * TAU / 16.0))
		if not juego.escenario.tapa(c + d * metros + Vector3.UP * 1.4, c + d * (metros + 6.5) + Vector3.UP * 2.6, 0.4):
			return k * TAU / 16.0
	return 0.0


func _otra_visita() -> void:
	await juego.despeja()
	duelo.fase = Duelo.Fase.NADIE
	_a(20.0)
	j.vida = j.vida_maxima
	juego.puebla(true)
	await _espera(3)


func _demas() -> Array:
	return juego.bots.filter(func(b: Bot) -> bool: return b != duelo.dueno)


func _basico() -> void:
	await _otra_visita()
	var d := duelo.dueno
	_comprueba("esta en su pista, con los de siempre (%d y ella)" % _demas().size(), is_instance_valid(d) and _demas().size() == int(Islas.ficha(isla)["marines"]) and d.nivel == int(Islas.ficha(isla)["dueno"]["nivel"]))
	var mapa: Minimapa = juego.minimapa
	_comprueba("el mapa la senala con una corona (a %.0f px del centro, de lejos en el borde)" % mapa._corona.position.distance_to(mapa.centro()), mapa._corona.visible and mapa._corona.position.distance_to(mapa.centro()) <= mapa.radio()
		and not mapa._puntos.any(func(p: Node2D) -> bool: return p.visible and p.position.distance_to(mapa._corona.position) < 1.0))      # sin el punto rojo encima
	for b: Bot in _demas():
		b.pelea = false
	var dijo := [""]
	d.canta.connect(func(que: String, _c: Color, _s: float) -> void: dijo[0] = que)
	await _espera(200)
	_comprueba("espera quieta (%.2f m) y llama a quien pasa: %s" % [d.global_position.distance_to(duelo.global_position), dijo[0]], d.global_position.distance_to(duelo.global_position) < 0.3 and dijo[0] in duelo.dueno.LLAMADAS and duelo.fase == Duelo.Fase.ESPERA)
	var hacia := Vector3(sin(d.rumbo), 0.0, cos(d.rumbo))
	_comprueba("mirando a quien juega (%.2f)" % hacia.dot((j.global_position - d.global_position).normalized()), hacia.dot((j.global_position - d.global_position).normalized()) > 0.9)
	var puntos := d.poderio()
	var suya: Dictionary = Islas.ficha(isla)["dueno"]
	var lleva: String = (d._piel.get_shader_parameter("textura") as Texture2D).resource_path.get_file()
	_comprueba("lleva su ropa (%s)" % lleva, lleva == Uniforme.ROPA[suya.get("ropa", suya["es"])][1])
	_comprueba("puntuacion %d, vida %.0f" % [puntos, d.vida_maxima], puntos > 30 and puntos < 160 + 12 * maxi(0, _nivel() - 7) and d.vida_maxima > 150.0)
	_a(8.0, _despejado(8.0))
	await _espera(3)
	_comprueba("al entrar en la pista empieza, los demas se apartan y sale su barra", duelo.fase == Duelo.Fase.PELEA and _demas().all(func(b: Bot) -> bool: return not b.en_pie()) and juego.barra_dueno.abierta)
	j.intocable = true
	await _espera(300)
	# desde donde mira, por encima de la cabeza de quien juega, se la ve entera a cinco metros
	var c: CamaraTercera = juego.camara
	_comprueba("la camara sube y se aleja para que se la vea (%.2f)" % c._duelo, c._duelo > 0.95 and c.lente.global_position.distance_to(j.global_position) > 4.6)
	_comprueba("y no vuelven mientras dura", duelo.fase == Duelo.Fase.PELEA and _demas().all(func(b: Bot) -> bool: return not b.en_pie()))
	_comprueba("se mueve y ataca %s" % JSON.stringify(d.usadas), not d.usadas.is_empty())
	j.intocable = false
	# herirla desde fuera tambien la empieza
	await _otra_visita()
	duelo.dueno.recibe(3.0, Vector3.FORWARD, 0.0)
	_comprueba("si la hieren desde fuera, tambien empieza", duelo.fase == Duelo.Fase.PELEA)


# ---------------------------------------------------------------- lo que canta y lo que hace

func _physics_process(_dt: float) -> void:
	_cuadro += 1
	if not _oye or not is_instance_valid(duelo.dueno):
		return
	var usa := duelo.dueno._usa
	if usa != _hacia:
		_hacia = usa
		if usa != null:
			hechos.append({"cual": usa, "cuando": _cuadro, "fase": duelo.dueno.fase, "aviso": oidos[-1] if not oidos.is_empty() else {}})


func _escucha() -> void:
	oidos.clear()
	hechos.clear()
	_hacia = null
	duelo.dueno.canta.connect(func(que: String, c: Color, _s: float) -> void:
		if c != Dueno.NEUTRO:
			oidos.append({"que": que, "tinte": c, "cuando": _cuadro, "fase": duelo.dueno.fase, "mentira": (duelo.dueno as Pregonera).mentira}))
	_oye = true


## Quien juega corretea alrededor sin que nada le haga dano, un rato
func _corretea(segundos: float) -> void:
	for k in roundi(segundos * 60.0):
		j.vida = j.vida_maxima
		var a := k * 0.011
		j.entrada.vector = Vector2(sin(a), cos(a * 1.7)) * 0.8 if duelo._lejos() < 10.0 else _vuelta_al_centro()
		await get_tree().physics_frame
	j.entrada.vector = Vector2.ZERO


func _vuelta_al_centro() -> Vector2:
	var h := (duelo.global_position - j.global_position).rotated(Vector3.UP, -j.camara.guinada)
	return Vector2(h.x, h.z).normalized()


func _avisos() -> void:
	await _otra_visita()
	var d := duelo.dueno as Pregonera
	juego.entrada.set_process(false)      # sin dedos escribiria el cero del teclado
	_escucha()
	_a(8.0)
	await _corretea(60.0)
	_mira_lo_oido("entera", 0, false)
	d.vida = d.vida_maxima * 0.52
	_le_da(0.03)
	_comprueba("con media vida cambia de fase (%d)" % d.fase, d.fase == 1 and juego.barra_dueno._consejo != "")
	await _a_medio_cantar(d)
	oidos.clear()
	hechos.clear()
	for k in 3:
		d.vida = d.vida_maxima * 0.45
		await _corretea(30.0)
	_mira_lo_oido("mintiendo", 1, true)
	d.vida = d.vida_maxima * 0.21
	_le_da(0.03)
	oidos.clear()
	hechos.clear()
	for k in 2:
		d.vida = d.vida_maxima * 0.18
		await _corretea(30.0)
	_mira_lo_oido("al final", 2, true)
	_oye = false
	juego.entrada.set_process(true)



## Cambia de fase justo cuando acaba de cantar un ataque: se queda sin hacerlo, porque la frase nueva tapa el aviso
func _a_medio_cantar(d: Pregonera) -> void:
	for vez in 4:
		d.fase = 0
		d.vida = d.vida_maxima * 0.9
		await _hasta(func() -> bool: return d.cabeza._cantada != null, 1500)
		await _espera(4 + 9 * vez)
		var antes: int = d.usadas.values().reduce(func(a: int, b: int) -> int: return a + b, 0)
		d.vida = d.vida_maxima * 0.51
		_le_da(0.03)
		await _espera(66)
		var hechas: int = d.usadas.values().reduce(func(a: int, b: int) -> int: return a + b, 0) - antes
		if d.fase != 1 or hechas != 0:
			_comprueba("cambia de fase a media frase (%d) y no suelta el ataque sin aviso (%d)" % [vez, hechas], false)
			return
	_comprueba("si cambia de fase a media frase no suelta el ataque sin aviso", true)


func _mira_lo_oido(como: String, en_fase: int, miente: bool) -> void:
	var d := duelo.dueno as Pregonera
	var suyos := hechos.filter(func(h: Dictionary) -> bool: return h["fase"] == en_fase and not h["aviso"].is_empty() and h["aviso"]["fase"] == en_fase)
	var sin_color := suyos.filter(func(h: Dictionary) -> bool: return h["aviso"]["tinte"] != d.tinte(h["cual"]))
	var sin_tiempo := suyos.filter(func(h: Dictionary) -> bool: return h["cuando"] - h["aviso"]["cuando"] < CabezaDueno.AVISA[en_fase] * 60.0 - 2.0)
	var falsas := suyos.filter(func(h: Dictionary) -> bool: return h["aviso"]["que"] != "¡%s!" % h["cual"].nombre)
	var distintas := {}
	for h: Dictionary in suyos:
		distintas[h["cual"].id] = distintas.get(h["cual"].id, 0) + 1
	_comprueba("%s: %d ataques, todos con su aviso %s" % [como, suyos.size(), JSON.stringify(distintas)], suyos.size() >= 8 and hechos.size() - suyos.size() <= 1 and distintas.size() >= 4)      # el primero lo pudo cantar en la fase de antes
	_comprueba("%s: el color es siempre el del ataque que viene (%d mal) y avisa con tiempo (%d tarde)" % [como, sin_color.size(), sin_tiempo.size()], sin_color.is_empty() and sin_tiempo.is_empty())
	var parte := float(falsas.size()) / maxi(1, suyos.size())
	if miente:
		_comprueba("%s: la palabra miente %d de %d veces" % [como, falsas.size(), suyos.size()], parte > 0.45 and parte < 0.95)
	else:
		_comprueba("%s: la palabra dice la verdad" % como, falsas.is_empty())


# ---------------------------------------------------------------- acabar

func _se_va() -> void:
	await _otra_visita()
	_a(8.0)
	await _espera(200)
	var d := duelo.dueno
	d.recibe(60.0, Vector3.FORWARD, 0.0)
	_lejos(29.0)
	await _espera(4)
	_comprueba("si se va lejos lo deja: en su sitio (%.1f m), con toda la vida (%.0f) y sin barra" % [d.global_position.distance_to(duelo.global_position), d.vida], duelo.fase == Duelo.Fase.ESPERA and d.vida == d.vida_maxima and d.fase == 0 and d.espera and d.global_position.distance_to(duelo.global_position) < 0.2 and not juego.barra_dueno.abierta)
	await _espera(200)
	_comprueba("y los demas vuelven", _demas().all(func(b: Bot) -> bool: return b.en_pie()))
	_a(8.0)
	await _espera(5)
	_comprueba("se puede volver a empezar", duelo.fase == Duelo.Fase.PELEA)
	# al volver a su sitio se le quita lo que lleve colgado, y algo podria ser suyo (`_propios`)
	j.intocable = true
	var faltan := []
	for t: Tecnica in d.repertorio.fruta:
		var veces: int = d.usadas.get(t.id, 0)
		d.se_repone()
		d.cabeza.olvida()
		d.cabeza.manda(t, j)
		if not await _hasta(func() -> bool: return d.usadas.get(t.id, 0) > veces and not t.activa, 700):
			faltan.append(t.id)
	_comprueba("y sigue sabiendo hacerlo todo (%d ataques) %s" % [d.repertorio.fruta.size(), faltan], faltan.is_empty())
	j.intocable = false


## Si lo sacan de ella a golpes, quien juega va detras, la pelea se deja a medias y el recupera toda la vida
func _en_su_pista() -> void:
	await _otra_visita()
	_a(6.0)
	await _espera(5)
	var d := duelo.dueno
	j.intocable = true
	var lejos := 0.0
	for k in 10:
		if d.dotes != null:
			d.dotes._cascara = 0.0
		d.vida = d.vida_maxima
		d.recibe(1.0, _del_centro(d) + Vector3(0.01, 0.0, 0.0), 22.0)
		for q in 24:
			await get_tree().physics_frame
			lejos = maxf(lejos, _del_centro(d).length())
	_comprueba("a golpes no sale de su pista: lo mas lejos, a %.1f m del centro" % lejos, lejos > 6.0 and lejos < Dueno.VUELVE.x + 0.5)
	await _hasta(func() -> bool: return d.repertorio.en_marcha() == null, 900)
	d.cabeza._pausa = 60.0      # sin atacar: algunos ataques se lo llevan lejos a el
	_a(23.0)
	d.global_position = juego.escenario.sitio_libre(duelo.global_position + Vector3(0.0, 0.0, 17.0), 0.5)
	d.reset_physics_interpolation()
	_comprueba("y si ha salido detras de quien juega, vuelve", await _hasta(func() -> bool: return _del_centro(d).length() < Dueno.VUELVE.y + 0.5, 600) and duelo.fase == Duelo.Fase.PELEA)
	j.intocable = false
	# el boton Auto se sabe ganar la pelea, o por lo menos no la pierde por irse
	var como := []
	lejos = 0.0
	for vez in 2:
		await _otra_visita()
		_a(8.0)
		await _espera(3)
		d = duelo.dueno
		_toca(3, juego.auto_boton.centro(), true)
		var k := 0
		while k < 4800 and duelo.fase == Duelo.Fase.PELEA:
			await get_tree().physics_frame
			k += 1
			j.vida = j.vida_maxima
			lejos = maxf(lejos, duelo._lejos())
		_toca(3, juego.auto_boton.centro(), false)
		como.append("%s a los %.0f s, con %.0f %%" % [Duelo.Fase.keys()[duelo.fase], k / 60.0, d.vida / d.vida_maxima * 100.0])
		if duelo.fase == Duelo.Fase.ESPERA or d.vida > d.vida_maxima * 0.6:
			como.append("MAL")
		await _espera(5)
	_comprueba("con Auto no se deja a medias: %s; quien juega, a %.1f m como mucho" % [como, lejos], not "MAL" in como and lejos < 22.0)


func _del_centro(d: Dueno) -> Vector3:
	return Vector3(d.global_position.x - duelo.global_position.x, 0.0, d.global_position.z - duelo.global_position.z)


## Si lo sacan de ella a golpes, quien juega va detras, la pelea se deja a medias y el recupera toda la vida
func _en_su_pista() -> void:
	await _otra_visita()
	_a(6.0)
	await _espera(5)
	var d := duelo.dueno
	j.intocable = true
	var lejos := 0.0
	for k in 10:
		if d.dotes != null:
			d.dotes._cascara = 0.0
		d.vida = d.vida_maxima
		d.recibe(1.0, _del_centro(d) + Vector3(0.01, 0.0, 0.0), 22.0)
		for q in 24:
			await get_tree().physics_frame
			lejos = maxf(lejos, _del_centro(d).length())
	_comprueba("a golpes no sale de su pista: lo mas lejos, a %.1f m del centro" % lejos, lejos > 6.0 and lejos < Dueno.VUELVE.x + 0.5)
	await _hasta(func() -> bool: return d.repertorio.en_marcha() == null, 900)
	d.cabeza._pausa = 60.0      # sin atacar: algunos ataques se lo llevan lejos a el
	_a(23.0)
	d.global_position = juego.escenario.sitio_libre(duelo.global_position + Vector3(0.0, 0.0, 17.0), 0.5)
	d.reset_physics_interpolation()
	_comprueba("y si ha salido detras de quien juega, vuelve", await _hasta(func() -> bool: return _del_centro(d).length() < Dueno.VUELVE.y + 0.5, 600) and duelo.fase == Duelo.Fase.PELEA)
	j.intocable = false
	# el boton Auto se sabe ganar la pelea, o por lo menos no la pierde por irse
	var como := []
	lejos = 0.0
	for vez in 2:
		await _otra_visita()
		_a(8.0)
		await _espera(3)
		d = duelo.dueno
		_toca(3, juego.auto_boton.centro(), true)
		var k := 0
		while k < 4800 and duelo.fase == Duelo.Fase.PELEA:
			await get_tree().physics_frame
			k += 1
			j.vida = j.vida_maxima
			lejos = maxf(lejos, duelo._lejos())
		_toca(3, juego.auto_boton.centro(), false)
		como.append("%s a los %.0f s, con %.0f %%" % [Duelo.Fase.keys()[duelo.fase], k / 60.0, d.vida / d.vida_maxima * 100.0])
		if duelo.fase == Duelo.Fase.ESPERA or d.vida > d.vida_maxima * 0.6:
			como.append("MAL")
		await _espera(5)
	_comprueba("con Auto no se deja a medias: %s; quien juega, a %.1f m como mucho" % [como, lejos], not "MAL" in como and lejos < 22.0)


func _del_centro(d: Dueno) -> Vector3:
	return Vector3(d.global_position.x - duelo.global_position.x, 0.0, d.global_position.z - duelo.global_position.z)


func _la_tumba() -> void:
	var pr := j.progreso
	pr.duenos.clear()
	pr._regala()
	var vivo: Node = juego.get_node_or_null("Vivo")
	if vivo != null:
		vivo.name = "Otro"
	var testigo := Testigo.new()
	testigo.name = "Vivo"
	juego.add_child(testigo)
	juego._de_la_isla.append(testigo)      # si no, se lo lleva el que despeja
	for vez in 2:
		await _otra_visita()
		_a(6.0)
		await _espera(120)
		var antes := [pr.talentos.puntos(), pr.talentos.nivel, pr.total]
		duelo.dueno.recibe(9999.0, Vector3.FORWARD, 0.0)
		await _espera(5)
		var gana: int = pr.talentos.puntos() - antes[0] - (pr.talentos.nivel - antes[1])
		_comprueba("%s vez que la tumba: %d punto de regalo, +%.0f de experiencia, %s" % [["primera", "segunda"][vez], gana, pr.total - antes[2], pr.duenos], gana == 1 - vez and duelo.fase == Duelo.Fase.HECHO and pr.duenos == ([isla] as Array[String]))
		await _espera(60)
		_comprueba("se queda sentada y dice algo: %s" % juego.barra_dueno._que, duelo.dueno.visible and _bien_caida())
		_comprueba("y su corona se va del mapa", not juego.minimapa._corona.visible)
		await _espera(420)
		_comprueba("los demas vuelven y ella no", _demas().all(func(b: Bot) -> bool: return b.en_pie()) and not duelo.dueno.en_pie() and not duelo.dueno._modelo.visible)
	var d: Dictionary = Partida.lee()
	pr.duenos.clear()
	pr._regala()
	pr.de_datos(d)
	_comprueba("la partida lo guarda: %s, %d de regalo" % [pr.duenos, pr.talentos.regalo], pr.duenos == ([isla] as Array[String]) and pr.talentos.regalo == 1 + pr.cofres.size())
	duelo._dicho = false      # como al desembarcar otra vez
	await _espera(3)
	_comprueba("la isla se entera de que ya no manda nadie, y al volver ya lo sabe: %s" % [testigo.veces], testigo.veces == [false, true])
	juego._de_la_isla.erase(testigo)
	testigo.free()
	if vivo != null:
		vivo.name = "Vivo"
	pr.de_datos({"nivel": 5, "duenos": ["albada", "albada", 3, "atlantida", null]})
	_comprueba("y no se traga una lista mal escrita: %s" % [pr.duenos], pr.duenos == (["albada"] as Array[String]))
	pr.talentos.pon_nivel(_nivel())


func _lo_tumba() -> void:
	await _otra_visita()
	juego.derrota.pon(j)
	_a(6.0)
	await _espera(150)
	j.a_salvo = 0.0
	j.recibe(99999.0, Vector3.FORWARD, 3.0)
	await _espera(4)
	_comprueba("si tumban a quien juega, se acaba y dice: %s" % juego.barra_dueno._que, duelo.fase == Duelo.Fase.NADIE)
	await _hasta(func() -> bool: return not v.ocupado and j.en_pie(), 900)
	await _espera(5)
	_comprueba("despierta en el muelle sin barra ni bocadillo, y sin restos %s" % [_restos()], v._lejos() < 1.6 and not juego.barra_dueno.abierta and not juego.barra_dueno._globo.visible and _restos().is_empty() and juego.bots.is_empty())
	_a(20.0)
	await _espera(30)
	_comprueba("y la duena le espera otra vez, entera", duelo.fase == Duelo.Fase.ESPERA and is_instance_valid(duelo.dueno) and duelo.dueno.vida == duelo.dueno.vida_maxima)


func _embarca_peleando() -> void:
	await _otra_visita()
	_a(6.0)
	await _espera(240)
	_comprueba("en plena pelea", duelo.fase == Duelo.Fase.PELEA)
	await _al_muelle()
	v.embarca()
	_comprueba("se puede embarcar", await _hasta(func() -> bool: return v.mar != null and not v.ocupado))
	await _espera(10)
	var quedan := _restos().filter(func(n: Variant) -> bool: return String(n) != String(v.mar.name))
	_comprueba("sin barra, sin bocadillo y sin restos %s" % [quedan], not juego.barra_dueno.abierta and not juego.barra_dueno._globo.visible and juego.duelo == null and quedan.is_empty())
	v.mar.llega.emit(isla)
	await _hasta(func() -> bool: return v.mar == null and not v.ocupado)
	duelo = juego.duelo
	_a(20.0)
	await _espera(20)
	_comprueba("al volver, la duena esta en su sitio", duelo != null and duelo.fase == Duelo.Fase.ESPERA)


# ---------------------------------------------------------------- fotos

func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	juego._ayuda.visible = false      # se va con el primer toque, y aqui no toca nadie
	await _otra_visita()
	for b: Bot in _demas():
		b.pelea = false
	var d := duelo.dueno as Pregonera
	_a(13.0)
	d.llama()
	await _espera(20)
	await _foto("1_llama")
	juego.minimapa.abre(true)
	await _espera(6)
	await _foto("1_mapa")
	juego.minimapa.abre(false)
	await _espera(3)
	_a(5.0)
	await _espera(30)
	await _foto("2_empieza")
	j.intocable = true
	var vistos := {}
	for k in 60 * 40:
		await get_tree().physics_frame
		j.vida = j.vida_maxima
		if d.cabeza._cantada != null and d.cabeza._aviso < 0.45 and not vistos.has(d.cabeza._cantada.id):
			var cual: String = d.cabeza._cantada.id
			vistos[cual] = true
			await _foto("3_canta_" + cual)
			await _hasta(func() -> bool: return d._usa != null, 120)
			await _espera(14)
			await _foto("4_hace_" + cual)
		if vistos.size() >= 5:
			break
	d.vida = d.vida_maxima * 0.51
	_le_da(0.03)
	await _espera(25)
	await _foto("5_con_trampa")
	d.miente_siempre = 1
	await _hasta(func() -> bool: return d.cabeza._cantada != null and d.cabeza._aviso < 0.4, 900)
	await _foto("6_miente")
	j.camara.guinada += PI * 0.75      # de espaldas a ella: el bocadillo, al borde
	await _hasta(func() -> bool: return d.cabeza._cantada != null and d.cabeza._aviso < 0.4, 900)
	j.camara.guinada = atan2(j.global_position.x - d.global_position.x, j.global_position.z - d.global_position.z) + PI * 0.6
	j.camara.coloca()
	await _espera(3)
	await _foto("7_de_espaldas")
	_a(4.0)
	await _espera(5)
	d.recibe(9999.0, Vector3.FORWARD, 0.0)
	await _espera(75)
	await _foto("8_sentada")
	j.intocable = false
