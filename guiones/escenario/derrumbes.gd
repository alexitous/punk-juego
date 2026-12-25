class_name Derrumbes
extends Node3D
## Las casas que se caen enteras (IslaDatos.casas): aguantan, avisan, tiemblan, ceden y dejan una ruina por la que se pasa; al rato vuelven a estar en pie.
## Para Destrozos cada una es un objeto mas, con sus piezas en la malla del pueblo: aqui se lleva la cuenta de lo que encaja, que choca en cada momento y a quien
## pilla debajo. La caida la dibuja el sombreador (villa_piezas.gdshaderinc) con lo que le escribe `_escribe`: de un cuadro a otro no se guarda nada.
## Como se hace otra: docs/ROMPER.md.

signal cayo(casa: Casa)

enum Fase { EN_PIE, TIEMBLA, CAE, RUINA, VUELVE }

const TIPO := 8               ## el de estas casas en IslaDatos.objetos (Destrozos.DE)
const FLOJO := 3.0            ## por debajo de esta fuerza (Destrozos.fuerza) no le hace nada: punetazos de raso, balas
const MINIMO := 7.5           ## y lo menos que vale lo que da quien sabe (Destrozos.sabe), antes de contar su nivel: un tajo o una bala llevan poca fuerza
const VENTANA := 12           ## pasos en los que lo de un mismo atacante es un solo golpe: lo que vuela da en la pared y, ademas, revienta
const RACHA := 80             ## y en los que, de todo lo que de (una rafaga, ocho tentaculos, un rayo), no cuenta mas que...
const DE_RACHA := 1.5         ## ...estas veces su golpe mas fuerte
const OLVIDA := 45.0          ## segundos sin golpes tras los que esta como nueva: lo que tardan en curarse sus grietas
const AVISA := 0.5            ## parte del aguante a la que cruje
const TIEMBLA := 0.85         ## segundos desde que se decide hasta que cede. El mismo que en el sombreador, y que en derrumbe.py
const FIN := 2.35             ## y hasta que todo esta quieto
const REHACE := 1.8           ## lo que tarda en volver a la vista. El mismo que en el sombreador
const PILLA := Vector2(0.40, 1.20)      ## segundos tras ceder en los que cae encima de alguien
const LLEGA := 0.98           ## y en los que llega al suelo la planta de arriba. El segundo golpe del sonido `derrumbe`, y el mismo que en el sombreador: hasta ahi, con sus boquetes
const ALREDEDOR := 1.2        ## metros de calle a los que llega lo que cae
const DANO := 0.2             ## parte de la vida que quita
const DANO_DUENO := 0.05      ## a un dueno de isla
const EMPUJE := 8.0
const SE_OYE := 14.0          ## metros desde su pared a los que la gente echa a correr y los piratas que van a lo suyo se vuelven a mirar...
const SUSTO := 5.0            ## ...y segundos que dura el susto
const VUELVE := 90.0          ## segundos hasta volver, si no la mira nadie ni hay nadie dentro
const HARTA := 150.0          ## y a los que vuelve aunque la miren
const LEJOS := 60.0           ## desde aqui da igual que la miren
const LEJOS_DE := 10.0        ## metros desde su pared a los que se la ve entera con el movil de pie (?sitio=casa)
const OLA := 30               ## bocanadas de la ola de polvo que barre la calle...
const NUBE := 24              ## ...y de la nube que sube del monton
const ALERO := 8              ## y las que caen del alero mientras tiembla


class Casa:
	var o := -1                   ## su objeto en Destrozos
	var choque := -1              ## el de la casa en pie
	var muros := PackedInt32Array()          ## los de la ruina
	var sitio := Rect2()
	var alto := 0.0               ## hasta el alero
	var trozos := PackedInt32Array()         ## el suyo, el de lo menudo y el que solo se dibuja caida; -1, no tiene
	var aguanta := 60.0
	var fase := Fase.EN_PIE
	var cuando := 0.0             ## en el reloj de Destrozos: empezo a temblar
	var lleva := 0.0              ## lo encajado
	var ultimo := -99.0           ## cuando fue el ultimo golpe
	var golpes := {}              ## atacante -> [paso del golpe, lo que vale; paso en que empezo la racha, su golpe mas fuerte, lo que lleva contado]
	var avisada := false
	var hacia := Vector3.RIGHT    ## por donde iba el ultimo golpe
	var de := 0                   ## identificador de quien la ha tirado
	var pillados := {}
	var golpazos := 0             ## los que ya se han notado: el de la planta baja y el de la de arriba
	var toldos: Array[AABB] = []

	func centro() -> Vector3:
		return Vector3(sitio.get_center().x, 0.0, sitio.get_center().y)


var d: Destrozos
var casas: Array[Casa] = []
var _por_objeto := {}
var _por_choque := {}
var _ruinas := {}                 ## choque de una ruina -> su casa
var _marca: MeshInstance3D
var _nube: Explosion.Nube         ## el polvo de la caida: una sola llamada de dibujo, y ninguna si no cae nada


func _ready() -> void:
	process_physics_priority = 102      # despues de Destrozos: los golpes de este paso ya estan contados
	for f: Dictionary in d.casa.datos.casas:
		var c := Casa.new()
		c.o = int(f["objeto"])
		c.choque = d._choques[c.o][0]
		c.muros = PackedInt32Array(f["muros"])
		var r: Array = f["sitio"]
		c.sitio = Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
		c.alto = f["alto"]
		c.trozos = PackedInt32Array(f["trozos"])
		c.aguanta = d._d[c.o * d._n + Destrozos.AGUANTE]
		casas.append(c)
		_por_objeto[c.o] = c
		_por_choque[c.choque] = c
		for i in c.muros:
			_ruinas[i] = c
			d.casa.quita_choque(i)
		_en_pie(c)
		_enciende(c, false)


func _exit_tree() -> void:
	if is_instance_valid(_marca):
		_marca.material_override = null


func es(o: int) -> bool:
	return _por_objeto.has(o)


## La casa entera que tiene ese choque, o null
func de_choque(i: int) -> Casa:
	return _por_choque.get(i)


func es_ruina(i: int) -> bool:
	return _ruinas.has(i)


## Donde ponerse para verla entera: hacia el lado mas despejado (?sitio=casa)
func delante() -> Vector3:
	var c := casas[0]
	var mejor := c.centro()
	var hueco := -1.0
	for k in 24:
		var v := Vector3(cos(TAU * k / 24.0), 0.0, sin(TAU * k / 24.0))
		var p := c.centro() + v * (maxf(c.sitio.size.x, c.sitio.size.y) * 0.5 + LEJOS_DE)
		var h := d.casa._despejado(p, 6.0)
		if d.casa.libre(p, 0.5) and h > hueco and d.casa.corta(p + Vector3.UP * 1.5, c.centro() + Vector3.UP * 1.5, 0.3).get("punto", c.centro()).distance_to(p) > 5.0:
			hueco = h
			mejor = p
	return mejor


## Para las pruebas en el navegador: como esta la primera (Fase) y lo que lleva encajado
func estado() -> Array:
	return [casas[0].fase, roundi(casas[0].lleva)]


## Choques de ruinas que con todo en pie estan quitados
func guardados() -> int:
	return casas.reduce(func(n: int, c: Casa) -> int: return n + c.muros.size(), 0)


## Metros en planta de ese punto a la casa
func hasta(o: int, p: Vector2) -> float:
	var r: Rect2 = _por_objeto[o].sitio
	return Vector2(maxf(maxf(r.position.x - p.x, p.x - r.end.x), 0.0), maxf(maxf(r.position.y - p.y, p.y - r.end.y), 0.0)).length()


## Y lo mas cerca que pasa de ella lo que va de `a` a `b`: a lo largo de un tramo, la distancia a un rectangulo baja y luego sube
func pasa(o: int, a: Vector2, b: Vector2) -> float:
	var x := 0.0
	var y := 1.0
	for k in 0 if a.is_equal_approx(b) else 14:
		var m := lerpf(x, y, 1.0 / 3.0)
		var n := lerpf(x, y, 2.0 / 3.0)
		if hasta(o, a.lerp(b, m)) <= hasta(o, a.lerp(b, n)):
			y = n
		else:
			x = m
	return hasta(o, a.lerp(b, (x + y) * 0.5))


## En ese sitio hay ahora una ruina: ni grietas ni crateres
func en_ruina(p: Vector3, margen := 0.3) -> bool:
	for c in casas:
		if c.fase != Fase.EN_PIE and c.fase != Fase.TIEMBLA and c.sitio.grow(margen).has_point(Vector2(p.x, p.z)):
			return true
	return false


# ---------------------------------------------------------------- lo que encaja

## Un golpe de esa fuerza. Devuelve si la ha tirado. Lo llama Destrozos.golpea. Una casa aguanta 60: con una habilidad, Temple, una espada o un arma de fuego hacen
## falta de 5 a 8 golpes a nivel 1, 2 o 3 a nivel 20 (uno con lo mas fuerte) y desde el 40 uno solo, sea con lo que sea
func golpea(o: int, f: float, hacia: Vector3) -> bool:
	var c: Casa = _por_objeto[o]
	if d.sabe:
		f = maxf(f, MINIMO) * d.veces
	if c.fase != Fase.EN_PIE or f < FLOJO:
		return false
	if d._reloj - c.ultimo > OLVIDA:
		c.lleva = 0.0
		c.avisada = false
		c.golpes.clear()
	c.ultimo = d._reloj
	var paso := Engine.get_physics_frames()
	var g: Array = c.golpes.get(d.de_quien, [-999, 0.0, -999, 0.0, 0.0])
	var suma := f
	if paso - int(g[0]) < VENTANA:
		suma = maxf(0.0, f - float(g[1]))
		g[1] = maxf(g[1], f)
	else:
		g[0] = paso
		g[1] = f
	if paso - int(g[2]) >= RACHA:
		g[2] = paso
		g[3] = 0.0
		g[4] = 0.0
	g[3] = maxf(g[3], f)
	suma = minf(suma, float(g[3]) * DE_RACHA - float(g[4]))
	g[4] += maxf(suma, 0.0)
	c.golpes[d.de_quien] = g
	if suma <= 0.0:
		return false
	c.lleva += suma
	if Vector2(hacia.x, hacia.z).length() > 0.05:
		c.hacia = Vector3(hacia.x, 0.0, hacia.z).normalized()
	if c.lleva >= c.aguanta:
		tira(c, c.hacia, d.de_quien)
		return true
	if c.lleva >= c.aguanta * AVISA:
		_avisa(c)
	return false


## Tocada: cruje, le corren grietas y cae polvo del alero
func _avisa(c: Casa) -> void:
	var primera := not c.avisada
	c.avisada = true
	Sonido.toca("cruje", c.centro() + Vector3.UP * 2.0, 1.0 if primera else 0.6)
	_del_alero(c, 9 if primera else 4, d._polvo, true)
	if not primera:
		return
	var suyas := d.casa.heridas.paredes.filter(func(h: Heridas.Herida) -> bool: return h.cara / 4 == c.choque)
	var de: Array = suyas.slice(-2).map(func(h: Heridas.Herida) -> Array: return [h.punto, h.normal])
	if de.is_empty():
		var n := -c.hacia
		n = Vector3(signf(n.x), 0.0, 0.0) if absf(n.x) > absf(n.z) else Vector3(0.0, 0.0, signf(n.z))
		de.append([c.centro() + n * Vector3(c.sitio.size.x, 0.0, c.sitio.size.y) * 0.5 + Vector3.UP * 1.6, n])
	for q: Array in de:
		var u := Vector3(q[1].z, 0.0, -q[1].x).normalized()
		for k: Vector2 in [Vector2(1.9, 0.9), Vector2(-1.7, 1.6), Vector2(0.4, 2.7)]:
			var p: Vector3 = q[0] + u * k.x + Vector3.UP * k.y
			if p.y < c.alto - 0.3 and c.sitio.grow(0.4).has_point(Vector2(p.x, p.z)):
				d.casa.heridas.pared(p, q[1], Heridas.SOLO_GRIETAS)


# ---------------------------------------------------------------- caer

## La tira: hacia donde se inclina y quien ha sido (identificador, 0 nadie)
func tira(c: Casa, hacia: Vector3, de := 0) -> void:
	if c.fase != Fase.EN_PIE:
		return
	c.fase = Fase.TIEMBLA
	c.cuando = d._reloj
	c.hacia = Vector3(hacia.x, 0.0, hacia.z).normalized() if Vector2(hacia.x, hacia.z).length() > 0.05 else Vector3.RIGHT
	c.de = de
	c.pillados.clear()
	c.golpes.clear()
	c.golpazos = 0
	d._estado[c.o] = Destrozos.ROTO
	d._cuando[c.o] = c.cuando
	d.rotos.append(c.o)
	d._escribe(c.o * 2, Color(c.cuando, c.hacia.x, 0.0, c.hacia.z))
	d._escribe(c.o * 2 + 1, Color(c.centro().x, c.centro().z, TIPO, 0.0))
	d._mueve_hasta = maxf(d._mueve_hasta, c.cuando + FIN + 0.2)
	for t in c.trozos:
		d._aparta(t)
	_pinta_marca(c, true)
	_alarma(c)
	Sonido.toca("cruje", c.centro() + Vector3.UP * 2.0, 1.0, 0.85)
	_sacude(c, 0.05, TIEMBLA)
	_del_alero(c, ALERO, _suya())


func _cede(c: Casa) -> void:
	c.fase = Fase.CAE
	_enciende(c, true)
	_pinta_marca(c, false)
	var casa := d.casa
	casa.quita_choque(c.choque)
	casa.pisa(c.choque)
	for i in c.muros:
		casa.pon_choque(i)
	casa._rutas.clear()
	for k in casa.celdas_de(c.choque):
		d._por_mirar.append(Vector2i(c.o, k))
	var suyo := c.sitio.grow(1.8)
	c.toldos.clear()
	for i in range(casa._vuelos.size() - 1, -1, -1):
		var v := casa._vuelos[i].get_center()
		if suyo.has_point(Vector2(v.x, v.z)):
			c.toldos.append(casa._vuelos[i])
			casa._vuelos.remove_at(i)
	Sonido.toca("derrumbe", c.centro() + Vector3.UP * 1.5)
	_ola(c)
	d.cuenta += 1
	d.de_quien = c.de
	d.roto.emit(c.o)
	d.sin_polvo = true      # ya lo levanta ella
	for q: int in d._encima.get(c.o, PackedInt32Array()):
		d.rompe(q, c.hacia, 1.5)
	d.sin_polvo = false


## A quien este debajo o pegado a la pared: lo tira y le quita un quinto. A quien juega no lo mata nunca
func _pilla(c: Casa) -> void:
	var zona := c.sitio.grow(ALREDEDOR)
	var suyo: Variant = instance_from_id(c.de) if c.de != 0 else null
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var l := n as Luchador
		var p := Vector2(l.global_position.x, l.global_position.z)
		if c.pillados.has(l.get_instance_id()) or not zona.has_point(p) or l.global_position.y > c.alto or not l.en_pie():
			continue
		c.pillados[l.get_instance_id()] = true
		var fuera := _afuera(c, p)
		var quita := l.vida_maxima * (DANO_DUENO if l is Dueno else DANO)
		if l is Jugador and not l is Bot:
			quita = minf(quita, l.vida - 1.0)
		if quita > 0.0:
			if is_instance_valid(suyo) and (suyo as Luchador).bando != l.bando:
				Autoria.pon(suyo, Autoria.CUERPO, "derrumbe")
			else:
				Autoria.nadie()
			l.recibe(quita, fuera, EMPUJE)
			Autoria.quita()
		if l.en_pie():
			l.eleva(4.2)
			if not (l is Bot and (l as Bot).tranquilo()):      # si no la ha tirado nadie sigue en paz, y sentarlo seria culpar a quien juega (Cuadrilla.paso)
				l.aturde(0.9)


## Hacia donde se sale antes de la casa desde ese punto
func _afuera(c: Casa, p: Vector2) -> Vector3:
	var m := c.sitio.get_center()
	var cerca := p.clamp(c.sitio.position, c.sitio.end)
	var v := p - cerca if p.distance_to(cerca) > 0.05 else p - m
	return Vector3(v.x, 0.0, v.y).normalized() if v.length() > 0.05 else c.hacia


# ---------------------------------------------------------------- la gente que no pelea

## Quien lleva a la gente de la isla (principal.gd); null si el escenario va suelto
func _poblacion() -> Poblacion:
	return d.casa.get_parent().get("poblacion") as Poblacion if d.casa.is_inside_tree() else null


func _paisanos() -> Array:
	var p := _poblacion()
	return p.paisanos if p != null else []


func _cerca_de(c: Casa, p: Vector3, metros: float) -> bool:
	return hasta(c.o, Vector2(p.x, p.z)) < metros


## Tiembla: la gente echa a correr y los piratas que van a lo suyo se vuelven a mirar. Que se caiga no es meterse con ellos: solo se enfadan si les da (`_pilla`)
func _alarma(c: Casa) -> void:
	for v: Paisano in _paisanos():
		if _cerca_de(c, v.global_position, SE_OYE):
			v.se_asusta(c.centro(), SUSTO)
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var b := n as Bot
		if b != null and b.en_pie() and b.tranquilo() and _cerca_de(c, b.global_position, SE_OYE):
			b.cabeza.mira_a = c.centro()


## A la gente no la hiere nada ni la saca nadie de una pared, y a los piratas que duermen de lejos tampoco (Escenario): a donde quepan. `cae`: y fuera de lo que cae
func _aparta(c: Casa, cae := false) -> void:
	for v: Paisano in _paisanos():
		var p := v.global_position
		if cae and _cerca_de(c, p, ALREDEDOR) or _cerca_de(c, p, 1.0) and not d.casa.libre(p, 0.2):
			v.ponte(_fuera(c, p))
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var b := n as Bot
		if b != null and b._dormido and b.en_pie() and _cerca_de(c, b.global_position, 1.0) and not d.casa.libre(b.global_position, b.radio * 0.8):
			b.global_position = d.casa.sitio_libre(b.global_position, b.radio)
			b.reset_physics_interpolation()


## El sitio libre mas cercano a ese punto, de los que rodean lo que cae
func _fuera(c: Casa, p: Vector3) -> Vector3:
	var r := c.sitio.grow(ALREDEDOR + 0.15)
	var mejor := Vector3.INF
	var n := ceili((r.size.x + r.size.y) * 2.0 / 0.4)
	for i in n:
		var a := 4.0 * i / n      # los cuatro lados, uno detras de otro
		var t := fmod(a, 1.0)
		var q: Vector2 = [Vector2(t, 0.0), Vector2(1.0, t), Vector2(1.0 - t, 1.0), Vector2(0.0, 1.0 - t)][int(a)] * r.size + r.position
		var s := Vector3(q.x, p.y, q.y)
		if s.distance_squared_to(p) < mejor.distance_squared_to(p) and d.casa.libre(s, 0.3):
			mejor = s
	return mejor if mejor.is_finite() else d.casa.sitio_libre(p, 0.3)


## Las cuadrillas que se habian parado donde ya no se cabe, o pegadas a los escombros, se van a otra parte
func _muda(c: Casa) -> void:
	var p := _poblacion()
	for k: Cuadrilla in (p.cuadrillas if p != null else []):
		if _cerca_de(c, k.sitio, ALREDEDOR + Cuadrilla.CORRO) or _cerca_de(c, k.sitio, 4.0) and k.suyos.any(func(b: Bot) -> bool: return b.cabeza.va_a.is_finite() and not d.casa.libre(b.cabeza.va_a, 0.3)):
			k.se_muda()


# ---------------------------------------------------------------- volver

func _process(_dt: float) -> void:
	if _nube != null and _nube.visible and _nube._reloj > _nube._hasta:
		_nube.visible = false


func _physics_process(_dt: float) -> void:
	for c in casas:
		var hace := d._reloj - c.cuando
		match c.fase:
			Fase.TIEMBLA:
				if hace >= TIEMBLA:
					_cede(c)
			Fase.CAE:
				if hace > TIEMBLA + PILLA.x and hace < TIEMBLA + PILLA.y:
					_pilla(c)
				if hace > TIEMBLA + PILLA.x:
					_aparta(c, true)
				if c.golpazos == 0 and hace > TIEMBLA + PILLA.x:
					c.golpazos = 1
					_sacude(c, 0.09, 0.4)
				elif c.golpazos == 1 and hace > TIEMBLA + LLEGA:
					c.golpazos = 2
					d.casa.heridas.cura_de(c.choque)
					_sacude(c, 0.20, 0.8)
				if hace >= FIN:
					c.fase = Fase.RUINA
					_muda(c)
			Fase.RUINA:
				if hace > VUELVE and Engine.get_physics_frames() % 20 == 0 and not _hay_alguien(c):
					if not _se_ve(c):
						levanta(c)
					elif hace > HARTA:
						_vuelve(c)
			Fase.VUELVE:
				if d._reloj - d._cuando[c.o] > REHACE:
					levanta(c)


## A los que estan lejos y ni se mueven no se los espera: `_choques` los aparta
func _hay_alguien(c: Casa) -> bool:
	var zona := c.sitio.grow(0.9)
	var cam := get_viewport().get_camera_3d()
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO) + _paisanos():
		var p := (n as Node3D).global_position
		if zona.has_point(Vector2(p.x, p.z)) and not (n is Bot and (n as Bot)._dormido) and not (n is Paisano and cam != null and cam.global_position.distance_to(p) > Vecino.DUERME):
			return true
	return cam != null and zona.has_point(Vector2(cam.global_position.x, cam.global_position.z)) and cam.global_position.y < c.alto + 3.0


func _se_ve(c: Casa) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(c.centro()) > LEJOS:
		return false
	for k: Vector3 in [Vector3(0.5, 0.2, 0.5), Vector3(0.0, 0.1, 0.0), Vector3(1.0, 0.1, 0.0), Vector3(0.0, 0.1, 1.0), Vector3(1.0, 0.1, 1.0), Vector3(0.5, 1.0, 0.5)]:
		if cam.is_position_in_frustum(Vector3(c.sitio.position.x + c.sitio.size.x * k.x, c.alto * k.y, c.sitio.position.y + c.sitio.size.y * k.z)):
			return true
	return false


## A la vista: las piezas vuelven por donde se fueron. Los choques, desde ya, para que no entre nadie
func _vuelve(c: Casa) -> void:
	c.fase = Fase.VUELVE
	d._cuando[c.o] = d._reloj
	_choques(c, true)
	d._escribe(c.o * 2 + 1, Color(c.centro().x, c.centro().z, TIPO, d._reloj))
	d._mueve_hasta = maxf(d._mueve_hasta, d._reloj + REHACE + 0.2)
	Sonido.toca("cruje", c.centro() + Vector3.UP * 2.0, 0.8, 1.15)
	_del_alero(c, ALERO, _suya())


## Como el primer dia, ya
func levanta(c: Casa) -> void:
	c.lleva = 0.0
	c.avisada = false
	c.golpes.clear()
	c.ultimo = -99.0
	if c.fase == Fase.EN_PIE:
		return
	var estaba := c.fase
	c.fase = Fase.EN_PIE
	d.casa.heridas.cura_de(c.choque)
	if estaba == Fase.CAE or estaba == Fase.RUINA:
		_choques(c, true)
	d._estado[c.o] = Destrozos.ENTERO
	d.rotos.erase(c.o)
	_en_pie(c)
	for t in c.trozos:
		d._devuelve(t)
	_enciende(c, false)
	_pinta_marca(c, false)


## Vuelven los de la casa y se van los de la ruina, con sus caminos
func _choques(c: Casa, en_pie: bool) -> void:
	var casa := d.casa
	if not en_pie or not casa._formas[c.choque].disabled:
		return
	for i in c.muros:
		casa.quita_choque(i)
	casa.pon_choque(c.choque)
	casa.pisa(c.choque, false)
	if d._abiertas.has(c.o):
		casa.cierra_celdas(d._abiertas[c.o])
		d._abiertas.erase(c.o)
	# las de dentro pueden estar apuntadas a algo de al lado que tambien se rompio: con la casa puesta, por ahi no se pasa
	var suyas := casa.celdas_de(c.choque)
	for o: int in d._abiertas.keys():
		var fuera := PackedInt32Array()
		var siguen := PackedInt32Array()
		for k: int in d._abiertas[o]:
			if suyas.has(k):
				fuera.append(k)
			else:
				siguen.append(k)
		casa.cierra_celdas(fuera)
		d._abiertas[o] = siguen
	d._por_mirar = d._por_mirar.filter(func(q: Vector2i) -> bool: return q.x != c.o)
	d._al_lado(c.sitio.grow(3.0))
	casa._vuelos.append_array(c.toldos)
	c.toldos.clear()
	casa._rutas.clear()
	_aparta(c)
	_muda(c)


## Lo que lee el sombreador de una casa en pie: que es una casa, y sus paredes si tienen heridas
func _en_pie(c: Casa) -> void:
	d._escribe(c.o * 2, Color(0.0, 0.0, 0.0, 1.0))
	d._escribe(c.o * 2 + 1, Color(c.centro().x, c.centro().z, TIPO, 0.0))


## El trozo de lo que no se ve con la casa en pie: ni se dibuja
func _enciende(c: Casa, si: bool) -> void:
	var m := d.casa._trozos[c.trozos[2]] if c.trozos.size() > 2 and c.trozos[2] >= 0 else null
	if m:
		m.layers = 1 if si else 0


## Lo llama Destrozos.al_cargar, por si el barrio carga despues
func al_cargar(t: int) -> void:
	for c in casas:
		if c.trozos.size() > 2 and c.trozos[2] == t:
			_enciende(c, c.fase != Fase.EN_PIE)


# ---------------------------------------------------------------- lo que se ve

func _sacude(c: Casa, fuerza: float, dura: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.get_parent() is CamaraTercera:
		var lejos := cam.global_position.distance_to(c.centro())
		if lejos < 34.0:
			(cam.get_parent() as CamaraTercera).sacude(fuerza * clampf(1.25 - lejos / 28.0, 0.12, 1.0), dura)
			if fuerza > 0.08:
				Sonido.tiembla(70 if fuerza > 0.15 else 30)


## Un punto del borde de la casa, de los lados que dan a la calle, y hacia donde sale
func _del_borde(c: Casa) -> Array:
	for vez in 8:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a))
		var k := minf(c.sitio.size.x * 0.5 / maxf(absf(v.x), 0.001), c.sitio.size.y * 0.5 / maxf(absf(v.y), 0.001))
		var p := c.sitio.get_center() + v * k
		var n := Vector2(signf(v.x), 0.0) if c.sitio.size.x * 0.5 / maxf(absf(v.x), 0.001) < c.sitio.size.y * 0.5 / maxf(absf(v.y), 0.001) else Vector2(0.0, signf(v.y))
		if vez == 7 or d.casa.libre(Vector3(p.x + n.x * 0.9, 0.0, p.y + n.y * 0.9), 0.3):
			return [Vector3(p.x, 0.0, p.y), Vector3(n.x, 0.0, n.y)]
	return [c.centro(), c.hacia]


func _del_alero(c: Casa, cuantas: int, nube: Explosion.Nube, con_cascotes := false) -> void:
	nube.visible = true
	for i in cuantas:
		var b := _del_borde(c)
		nube.bocanada(b[0] + b[1] * 0.35 + Vector3.UP * (c.alto - randf_range(0.0, 0.5)), b[1] * randf_range(0.2, 0.7) + Vector3.DOWN * randf_range(3.0, 6.5), randf_range(0.18, 0.36), randf_range(0.7, 1.1), 0.0, randf_range(0.0, 0.35))
		if con_cascotes and i % 3 == 0:
			d.casa.heridas.cascotes.suelta(b[0] + b[1] * 0.35 + Vector3.UP * c.alto, b[1], 2, 0.06, Heridas.YESO, 0.8)


func _suya() -> Explosion.Nube:
	if _nube == null:
		_nube = Explosion.Nube.crea(self, Vector3.ZERO, ALERO + OLA + NUBE, 2.3, 0.55)
		_nube.custom_aabb = AABB(Vector3(-500.0, -20.0, -500.0), Vector3(1000.0, 90.0, 1000.0))
		for q: String in ["humo", "humo_sombra", "tinta"]:
			_nube._pintura.set_shader_parameter(q, d._polvo._pintura.get_shader_parameter(q))
	return _nube


## La ola de polvo que tapa el cambio: sale por abajo, barre la calle y luego sube
func _ola(c: Casa) -> void:
	_suya().visible = true
	# dos golpes de polvo: al ceder la planta baja y al llegar la de arriba
	for i in OLA:
		var b := _del_borde(c)
		var tarde := i % 2 == 1
		var fuera: Vector3 = b[1].rotated(Vector3.UP, randf_range(-0.55, 0.55))
		_nube.bocanada(b[0] - b[1] * 0.4 + Vector3.UP * randf_range(0.4, 1.1), fuera * (randf_range(5.0, 11.0) if tarde else randf_range(3.0, 7.0)) + Vector3.UP * randf_range(0.0, 1.2),
			randf_range(0.85, 1.45) if tarde else randf_range(0.6, 1.0), randf_range(1.3, 2.1), 0.0, (LLEGA - 0.14 if tarde else 0.06) + randf_range(0.0, 0.18))
	for i in NUBE:
		var p := Vector3(c.sitio.position.x + randf() * c.sitio.size.x, randf_range(0.6, 3.0), c.sitio.position.y + randf() * c.sitio.size.y)
		_nube.bocanada(p, Vector3(randf_range(-1.6, 1.6), randf_range(1.5, 5.0), randf_range(-1.6, 1.6)), randf_range(1.0, 1.75), randf_range(1.3, 2.3), 0.0, 0.40 + 0.035 * i)


## En el suelo, el sitio al que va a caer
func _pinta_marca(c: Casa, si: bool) -> void:
	if _marca == null:
		if not si:
			return
		_marca = marca()
		add_child(_marca)
	_marca.visible = si
	if si:
		var r := c.sitio.grow(ALREDEDOR)
		_marca.global_transform = Transform3D(Basis.from_scale(Vector3(r.size.x, 1.0, r.size.y)), Vector3(r.get_center().x, 0.03, r.get_center().y))
		(_marca.material_override as ShaderMaterial).set_shader_parameter("mide", r.size)


static func marca() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE
	m.mesh = plano
	var q := ShaderMaterial.new()
	q.shader = load("res://sombreadores/marca_zona.gdshader")
	m.material_override = q
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	return m


## Para que el sombreador de la marca se prepare durante la carga
static func muestra(padre: Node3D) -> void:
	var m := marca()
	m.tree_exiting.connect(func() -> void: m.material_override = null)
	m.rotation.x = PI * 0.5
	padre.add_child(m)


## Todo en pie
func limpia() -> void:
	for c in casas:
		levanta(c)
