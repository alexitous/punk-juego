extends "res://pruebas/prueba_viaje.gd"
## La gente y los piratas de las islas (Poblacion). Lo que pidio Alex: nadie ataca por su cuenta, y no sale nadie mas. Los de una cuadrilla se defienden juntos, se les pasa,
## el que cae no vuelve, y al volver a la isla hay otros. La gente normal pasea y charla, se aparta de las peleas y tiene algo que decir.
## ISLA=<id>: en esa. PARTES=paz,pelea,caen,gente,auto,tumbado,vuelta; y si se pide, y con pantalla (corre.sh), coste: lo que cuesta dibujarlos a todos

var isla := "albada"
var q: Poblacion


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	q = juego.poblacion
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_poblacion_%d.json" % OS.get_process_id()
	Partida.borra()
	juego._ayuda.visible = false
	if OS.get_environment("ISLA") != "":
		isla = OS.get_environment("ISLA")
	q.semilla = int(OS.get_environment("SEMILLA")) if OS.get_environment("SEMILLA") != "" else 5
	v.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	j.progreso.talentos.pon_nivel(maxi(4, (Islas.ficha(isla)["nivel"] as Vector2i).y))
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	v.pisa_tierra()
	juego.puebla(true)
	await _espera(6)
	var partes := OS.get_environment("PARTES").split(",", false)
	if "coste" in partes:
		await _coste()
	if "premio" in partes:
		await _premio()
	for par: Array in [["paz", _paz], ["pelea", _pelea], ["gente", _la_gente], ["caen", _caen], ["tumbado", _tumbado], ["auto", _con_auto], ["vuelta", _otra_visita]]:
		if partes.is_empty() or par[0] in partes:
			await par[1].call()
	Partida.borra()


func _pon_en(p: Vector3, mira := Vector3.INF) -> void:
	j.global_position = juego.escenario.sitio_libre(Vector3(p.x, 0.0, p.z), 0.5)
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	if mira.is_finite():
		var d := mira - j.global_position
		j.rumbo = atan2(d.x, d.z)
		j.camara.guinada = wrapf(j.rumbo + PI, -PI, PI)
		j.camara.coloca()


## La que mas gente tiene: es la que mas dice de como se defienden
func _la_mayor() -> Cuadrilla:
	var c := q.cuadrillas[0]
	for x in q.cuadrillas:
		if x.en_pie().size() > c.en_pie().size():
			c = x
	return c


func _con_fusil(b: Pirata) -> bool:
	return b.arma == Marine.Arma.FUSIL


func _de_pie() -> int:
	return juego.bots.filter(func(b: Bot) -> bool: return b.en_pie()).size()


# ---------------------------------------------------------------- lo que cuestan

const DIBUJOS := 70          ## los que pueden sumar entre todos, en el peor sitio...
const TRIANGULOS := 120000   ## ...y los triangulos. Medido el 25-12: 72.000 en Albada, 105.000 en Fuerte Cerrojo y 115.000 en Ovillo (236.000 con el decorado). Falta verlo en un movil

## Lo que se gana limpiando cada isla, llegando con el nivel de abajo y con el de arriba. En Albada, que no tiene el suyo, a varios
func _premio() -> void:
	for id: String in Islas.HECHAS:
		var suyo: Vector2i = Islas.ficha(id)["nivel"]
		for nivel: int in ([1, 3, 6, 12, 30] if suyo == Vector2i.ZERO else [suyo.x, suyo.y]):
			await juego.quita_isla()
			v.donde = id
			juego.pon_isla(id)
			j.progreso.talentos.pon_nivel(nivel)
			j.pon_talentos(j.progreso.talentos)
			v.pisa_tierra()
			juego.puebla(true)
			await _espera(3)
			var da := 0.0
			for b: Pirata in juego.bots:
				da += Experiencia.vale(b.poderio(), j.poderio()) * b.premia
			var niveles := da / Experiencia.pide(nivel)
			_comprueba("PREMIO %s a nivel %d: %d piratas de %s, %.2f niveles" % [id, nivel, juego.bots.size(), juego.bots.map(func(b: Pirata) -> int: return b.nivel), niveles], niveles > 0.25 and niveles < 4.0)


## Desde los sitios con mas gente, mirando a todas partes: lo que se dibuja con ellos y sin ellos
func _coste() -> void:
	var todos: Array = q.paisanos + juego.bots
	var sitios: Array[Vector3] = [v.muelle(), Vector3(0.0, 0.0, 4.0)]
	for c in q.cuadrillas:
		sitios.append(c.sitio + Vector3(4.0, 0.0, 0.0))
	for i in mini(2, q.paisanos.size()):
		sitios.append(q.paisanos[i].global_position + Vector3(3.0, 0.0, 0.0))
	var peor := [0, 0, 0, Vector3.ZERO, 0.0]
	RenderingServer.render_loop_enabled = true
	for p in sitios:
		_pon_en(p)
		await _espera(12)
		for k in 6:
			j.camara.guinada = TAU * k / 6.0
			j.camara.coloca()
			var con := await _dibujado()
			var se_ven := todos.filter(func(n: Node3D) -> bool: return n.visible and j.camara.lente.is_position_in_frustum(n.global_position + Vector3.UP)).size()
			q.set_process(false)
			juego.gente.set_process(false)
			var estaban := todos.filter(func(n: Node3D) -> bool: return n.visible)
			for n: Node3D in estaban:
				n.visible = false
			var sin_ellos := await _dibujado()
			for n: Node3D in estaban:
				n.visible = true
			q.set_process(true)
			juego.gente.set_process(true)
			if con[0] - sin_ellos[0] > peor[0]:
				peor = [con[0] - sin_ellos[0], con[1] - sin_ellos[1], se_ven, j.global_position, j.camara.guinada, con[0], con[1]]
	RenderingServer.render_loop_enabled = false
	_comprueba("COSTE %s: en el peor sitio (%.0f, %.0f) se ven %d y suman %d dibujos y %d triangulos (en total, %d y %d)" % [isla, peor[3].x, peor[3].z, peor[2], peor[0], peor[1], peor[5], peor[6]], peor[0] <= DIBUJOS and peor[1] <= TRIANGULOS)
	_pon_en(peor[3])
	j.camara.guinada = peor[4]
	j.camara.coloca()
	await _espera(2)
	await _foto("coste_peor")


func _dibujado() -> Array:
	for k in 2:
		await RenderingServer.frame_post_draw
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]


# ---------------------------------------------------------------- nadie empieza

func _paz() -> void:
	var hay := Islas.piratas(isla)
	var juntos := int(Islas.ficha(isla)["juntos"])
	var nombres := {}
	for b: Pirata in juego.bots:
		nombres[b.nombre] = true
	_comprueba("en %s hay %d piratas en %d cuadrillas de %s, y ningun jefe" % [isla, juego.bots.size(), q.cuadrillas.size(), q.cuadrillas.map(func(c: Cuadrilla) -> int: return c.suyos.size())],
		juego.bots.size() == hay and q.quedan() == hay and juego.duelo == null and q.cuadrillas.all(func(c: Cuadrilla) -> bool: return c.suyos.size() <= juntos))
	_comprueba("cada uno con su nombre: %s" % ", ".join(nombres.keys().slice(0, 4)), nombres.size() == hay)
	_comprueba("todos en un sitio libre, a mas de 12 m del muelle", juego.bots.all(func(b: Bot) -> bool: return juego.escenario.libre(b.global_position, 0.3) and b.global_position.distance_to(j.global_position) > 12.0))
	_comprueba("con el arma guardada", juego.bots.all(func(b: Bot) -> bool: return b.arsenal.arma == Arsenal.NADA))
	var de_aqui: String = Islas.ficha(isla).get("arma", "")
	_comprueba("cada uno con la suya (%d con fusil)%s" % [juego.bots.filter(func(b: Pirata) -> bool: return _con_fusil(b)).size(), ", todos con " + de_aqui if de_aqui != "" else ""], juego.bots.all(func(b: Pirata) -> bool: return _con_fusil(b) == (b.suyo["arma"] == "fusil") and (de_aqui == "" or b.suyo["arma"] == de_aqui) and not (_con_fusil(b) and b.ropa.begins_with("pirata_2"))))
	var hasta_el := q.cuadrillas[0].sitio.distance_to(j.global_position)
	_comprueba("la primera cuadrilla, a mano (%.0f m)" % hasta_el, hasta_el < 62.0)
	var c := _la_mayor()
	_pon_en(c.sitio + Vector3(2.6, 0.0, 0.0), c.sitio)
	var vida := j.vida
	var alguno := 0
	for k in 40:
		await _espera(60)
		alguno += juego.bots.filter(func(b: Bot) -> bool: return b.presa != null or not b.tranquilo()).size()
	_comprueba("cuarenta segundos plantado a su lado y nadie le hace nada (%.0f de %.0f de vida, %d que se fijan en el)" % [j.vida, vida, alguno], j.vida == vida and alguno == 0)
	await _foto("paz_a_su_lado")
	for x in q.cuadrillas:
		_pon_en(x.sitio + Vector3(0.0, 0.0, 2.2), x.sitio)
		await _espera(240)
		alguno += juego.bots.filter(func(b: Bot) -> bool: return not b.tranquilo()).size()
	_comprueba("ni al pasar junto a las demas", j.vida == vida and alguno == 0)
	# van a lo suyo: al rato estan en otra parte, y juntos
	var x := _la_mayor()
	var de := x.sitio
	x._t = 0.1
	_pon_en(de + Vector3(5.0, 0.0, 0.0), de)
	await _espera(30)
	_comprueba("se van a otro sitio (a %.0f m)" % x.sitio.distance_to(de), x.sitio.distance_to(de) > 5.0)
	var llegan: bool = await _hasta(func() -> bool: return x.en_pie().all(func(b: Bot) -> bool: return b.global_position.distance_to(b.cabeza.va_a) < 0.9), 3000)
	_comprueba("y llegan todos, al paso", llegan)
	_pon_en(x.sitio + Vector3(3.4, 0.0, 0.0), x.sitio)
	await _espera(60)
	await _foto("paz_en_corro")
	_comprueba("en el minimapa van de otro color y sin barra en el borde (%d fuera)" % juego.marcador.fuera, juego.marcador.fuera == 0)


# ---------------------------------------------------------------- se defienden

func _pega(b: Bot) -> void:
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	b.recibe(4.0, (b.global_position - j.global_position).normalized(), 1.0)


func _pelea() -> void:
	q.calma()
	var c := _la_mayor()
	var b: Bot = c.en_pie()[0]
	_pon_en(c.sitio + Vector3(1.9, 0.0, 0.0), c.sitio)
	j.vida = j.vida_maxima
	await _espera(10)
	_pega(b)
	await _espera(3)
	var suyos := c.en_pie()
	_comprueba("le da a uno y se defienden los suyos (%d de %d)" % [suyos.filter(func(x: Bot) -> bool: return x.cabeza.contra == j).size(), suyos.size()], suyos.all(func(x: Bot) -> bool: return x.cabeza.contra == j))
	_comprueba("con el arma fuera", suyos.all(func(x: Bot) -> bool: return x.arsenal.arma != Arsenal.NADA))
	var otros := q.cuadrillas.filter(func(x: Cuadrilla) -> bool: return x != c)
	_comprueba("las otras cuadrillas (%d) no se meten" % otros.size(), otros.all(func(x: Cuadrilla) -> bool: return not x.enfadados()))
	var antes := j.vida
	var le_dan: bool = await _hasta(func() -> bool: return j.vida < antes, 900)
	_comprueba("y pegan de verdad (%.0f de %.0f)" % [j.vida, antes], le_dan)
	await _foto("pelea")
	# se le pasa si se va
	_pon_en(q._donde_sea(0.6) if c.sitio.distance_to(j.global_position) < 1.0 else c.sitio + (c.sitio - q.cuadrillas[-1].sitio).normalized() * 40.0)
	for k in 12:
		if j.global_position.distance_to(c.sitio) > 38.0:
			break
		_pon_en(q._donde_sea(0.6))
	j.vida = j.vida_maxima
	var lejos := j.global_position.distance_to(b.global_position)
	var calma: bool = await _hasta(func() -> bool: return not c.enfadados(), 1200)
	_comprueba("si se aleja (%.0f m), lo dejan" % lejos, calma)
	_pon_en(c.sitio + Vector3(9.0, 0.0, 0.0), c.sitio)
	var enteros: bool = await _hasta(func() -> bool: return suyos.all(func(x: Bot) -> bool: return x.vida >= x.vida_maxima and x.arsenal.arma == Arsenal.NADA), 1800)
	_comprueba("vuelven a lo suyo, enteros y con el arma guardada", enteros)
	# y si se queda cerca sin pegarles, tambien
	_pega(b)
	await _espera(3)
	j.intocable = true
	j.oculto = true
	var t := 0
	while c.enfadados() and t < 1500:
		await _espera(10)
		t += 10
	j.intocable = false
	j.oculto = false
	_comprueba("si nadie les da, se les pasa a los %.0f s" % (t / 60.0), t > 500 and t < 1000)
	# una habilidad que solo sujeta tambien molesta
	b.preso = true
	await _espera(20)
	_comprueba("encerrarlo tambien cuenta", b.cabeza.contra == j)
	b.preso = false
	q.calma()
	await _espera(4)


# ---------------------------------------------------------------- el que cae no vuelve

func _caen() -> void:
	q.calma()
	var hay := _de_pie()
	var c := _la_mayor()
	var b: Bot = c.en_pie()[0]
	_pon_en(c.sitio + Vector3(1.9, 0.0, 0.0), c.sitio)
	j.intocable = true
	var total := j.progreso.total
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	b.recibe(9999.0, Vector3.FORWARD, 2.0)
	await _espera(2)
	var gana := j.progreso.total - total
	var vale := Experiencia.vale(b.poderio(), j.poderio())
	_comprueba("tumbarlo da %.0f de experiencia, %.1f veces lo de un marine de los de antes" % [gana, gana / vale], gana > vale * 2.0)
	q.calma()
	await _espera(60 * 8)
	_comprueba("a los ocho segundos no ha vuelto, ni se le ve ni gasta (%d en pie de %d)" % [_de_pie(), hay], not b.en_pie() and not b.visible and b._dormido and _de_pie() == hay - 1)
	await _espera(60 * 60)
	_comprueba("ni en un minuto: %d, y no ha salido nadie mas (%d en la lista)" % [_de_pie(), juego.bots.size()], _de_pie() == hay - 1 and juego.bots.size() == Islas.piratas(isla) and get_tree().get_nodes_in_group(Luchador.GRUPO).size() == Islas.piratas(isla) + 1)
	j.intocable = false


# ---------------------------------------------------------------- la gente

func _la_gente() -> void:
	q.calma()
	if q.paisanos.is_empty():
		_comprueba("en %s no anda nadie mas, a proposito" % isla, int(Islas.ficha(isla).get("paisanos", -1)) == 0)
		return
	_comprueba("hay %d paisanos en %.0f m2, y no son de los que se pelean" % [q.paisanos.size(), juego.escenario.pisable()], q.paisanos.size() >= Poblacion.PAISANOS.x and q.paisanos.all(func(p: Paisano) -> bool: return not p.is_in_group(Luchador.GRUPO)))
	_comprueba("todos en un sitio libre", q.paisanos.all(func(p: Paisano) -> bool: return juego.escenario.libre(p.global_position, 0.2)))
	var a := q.paisanos[0]
	j.intocable = true
	var de := {}
	for p in q.paisanos:
		de[p] = p.global_position
	_pon_en(a.global_position + Vector3(6.0, 0.0, 0.0), a.global_position)
	var mal := 0
	var charlan := false
	for k in 50:
		await _espera(60)
		charlan = charlan or q.paisanos.any(func(p: Paisano) -> bool: return p.charlando())
		mal += q.paisanos.filter(func(p: Paisano) -> bool: return not juego.escenario.libre(p.global_position, 0.15)).size()
	var cerca := q.paisanos.filter(func(p: Paisano) -> bool: return (de[p] as Vector3).distance_to(j.global_position) < 40.0)
	var andan := cerca.filter(func(p: Paisano) -> bool: return (de[p] as Vector3).distance_to(p.global_position) > 2.0)
	_comprueba("en cincuenta segundos se han movido %d de los %d que se ven, alguno charla (%s) y nadie se mete en una pared (%d)" % [andan.size(), cerca.size(), charlan, mal], andan.size() * 2 >= cerca.size() and charlan and mal == 0)
	# hablar con uno
	var p := a
	for x in q.paisanos:
		if x.global_position.distance_to(j.global_position) < p.global_position.distance_to(j.global_position) and juego.gente.vecinos.all(func(y: Vecino) -> bool: return y is Paisano or y.global_position.distance_to(x.global_position) > 8.0):
			p = x
	var g: Gente = juego.gente
	for k in 6:
		_pon_en(p.global_position + Vector3(sin(p.rotation.y), 0.0, cos(p.rotation.y)) * 1.5, p.global_position)
		await _espera(12)
		if g._boton.visible:
			break
	_comprueba("al lado sale Hablar", g._boton.visible and g._boton.dice == "Hablar")
	g.toca()
	await _espera(30)
	_comprueba("%s dice: %s" % [p.nombre(), " ".join(g._lineas)], g.con is Paisano and g._cual == 0 and g._globo.visible and " ".join(g._lineas).length() <= Charlas.LARGO)
	await _foto("gente_habla")
	var quieto := g.con.global_position
	await _espera(120)
	_comprueba("mientras tanto no se va (%.2f m), y el boton dice %s" % [g.con.global_position.distance_to(quieto), g._boton.dice], g.con.global_position.distance_to(quieto) < 0.05 and g._boton.dice == "Adiós")
	g.toca()
	await _espera(4)
	_comprueba("y se despide", g.con == null)
	# una pelea al lado: se van corriendo
	var c := _la_mayor()
	var b: Bot = c.en_pie()[0]
	b.global_position = juego.escenario.sitio_libre(p.global_position + Vector3(3.0, 0.0, 0.0), 0.5)
	b.reset_physics_interpolation()
	_pon_en(b.global_position + Vector3(1.4, 0.0, 0.0), b.global_position)
	await _espera(4)
	var sitio := b.global_position
	_pega(b)
	var huye: bool = await _hasta(func() -> bool: return p.huyendo(), 90)
	await _espera(20)
	await _foto("gente_huye")
	var lejos: bool = await _hasta(func() -> bool: return p.global_position.distance_to(b.global_position) > 9.0, 420)
	_comprueba("con una pelea al lado sale corriendo (%s) y se aparta (a %.0f m)" % [huye, p.global_position.distance_to(sitio)], huye and lejos)
	q.calma()
	j.oculto = true
	var vuelve: bool = await _hasta(func() -> bool: return not p.huyendo(), 900)
	j.oculto = false
	_comprueba("y al acabar vuelve a lo suyo", vuelve)
	j.intocable = false


# ---------------------------------------------------------------- lo tumban

func _tumbado() -> void:
	q.calma()
	juego.derrota.pon(j)
	var hay := _de_pie()
	var c := _la_mayor()
	_pon_en(c.sitio + Vector3(1.9, 0.0, 0.0), c.sitio)
	_pega(c.en_pie()[0])
	await _espera(30)
	var nombres: Array = juego.bots.map(func(b: Pirata) -> String: return b.nombre)
	j.a_salvo = 0.0
	Autoria.quita()
	j.recibe(99999.0, Vector3.FORWARD, 3.0)
	await _espera(4)
	_comprueba("lo tumban", not j.en_pie())
	var despierta: bool = await _hasta(func() -> bool: return not v.ocupado and j.en_pie(), 1200)
	_comprueba("despierta en el muelle, a %.1f m" % v._lejos(), despierta and v._lejos() < 2.0)
	_comprueba("siguen los que seguian en pie (%d de %d), los mismos, calmados y enteros" % [_de_pie(), hay], _de_pie() == hay and nombres == juego.bots.map(func(b: Pirata) -> String: return b.nombre) and juego.bots.all(func(b: Bot) -> bool: return not b.en_pie() or b.tranquilo() and b.vida == b.vida_maxima))
	j.mortal = false


# ---------------------------------------------------------------- Auto

func _con_auto() -> void:
	q.calma()
	j.progreso.talentos.pon_nivel(maxi(30, j.progreso.talentos.nivel + 12))
	j.pon_talentos(j.progreso.talentos)
	j.intocable = false
	j.aguante = 0.05
	var hay := _de_pie()
	_pon_en(q.cuadrillas[0].sitio + Vector3(9.0, 0.0, 0.0), q.cuadrillas[0].sitio)
	j.piloto.pulsa()
	var t := 0
	var primero := -1
	while _de_pie() > 0 and t < 60 * 420:
		await _espera(30)
		t += 30
		j.vida = j.vida_maxima
		if primero < 0 and _de_pie() < hay:
			primero = t
	_comprueba("con Auto va a por ellos y no deja a ninguno: el primero a los %.0f s y los %d en %.0f s" % [primero / 60.0, hay, t / 60.0], _de_pie() == 0)
	await _espera(300)
	_comprueba("y cuando no queda nadie, lo dice y se queda quieto (%s, %.2f m/s)" % [j.piloto._dicho, j.rapidez], j.piloto._dicho and j.rapidez < 0.1 and j.piloto.puesto)
	j.piloto.suelta()
	await _espera(60 * 30)
	_comprueba("medio minuto despues no ha salido nadie (%d)" % _de_pie(), _de_pie() == 0 and juego.bots.size() == Islas.piratas(isla))


# ---------------------------------------------------------------- otra visita

func _otra_visita() -> void:
	var eran: Array = juego.bots.map(func(b: Pirata) -> String: return b.nombre)
	var gente: Array = q.paisanos.map(func(p: Paisano) -> String: return p.nombre())
	q.semilla = 77
	await juego.quita_isla()
	_comprueba("al irse no queda ninguno (%d, %d paisanos)" % [juego.bots.size(), q.paisanos.size()], juego.bots.is_empty() and q.paisanos.is_empty() and get_tree().get_nodes_in_group(Luchador.GRUPO).size() == 1)
	juego.pon_isla(isla)
	v.pisa_tierra()
	juego.puebla(true)
	await _espera(6)
	var son: Array = juego.bots.map(func(b: Pirata) -> String: return b.nombre)
	_comprueba("al volver hay otros %d: %s" % [son.size(), ", ".join(son.slice(0, 3))], son.size() == Islas.piratas(isla) and son.filter(func(n: String) -> bool: return n in eran).size() <= 1)
	_comprueba("y otra gente", gente.is_empty() or q.paisanos.map(func(p: Paisano) -> String: return p.nombre()) != gente)
