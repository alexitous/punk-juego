class_name Derrumbes
extends Node3D
## Lo que se cae entero (IslaDatos.casas): casas, torres, muros, arboles. Aguantan, avisan, tiemblan, ceden y dejan una ruina por la que se pasa; al rato vuelven a estar en pie.
## Para Destrozos cada una es un objeto mas, con sus piezas en la malla del pueblo: aqui se lleva la cuenta de lo que encaja, que choca en cada momento y a quien
## pilla debajo. La caida la dibuja el sombreador (villa_piezas.gdshaderinc) con lo que le escribe `_empieza`: de un cuadro a otro no se guarda nada.
## Las hay de dos clases. Con ficha a mano, como la florista: cada pieza sabe donde acaba y la ruina es suya. Y las que parte solas edificios.py, en el generador (`sola`):
## se hunden entre unos escombros comunes a todas (Montones), y solo cuando faltan se dibuja lo que tapaban (Escenario.falta).
## Como se hace otra: docs/ROMPER.md.

signal cayo(casa: Casa)

enum Fase { EN_PIE, TIEMBLA, CAE, RUINA, VUELVE }

const TIPO := 8               ## el de las de ficha en IslaDatos.objetos (Destrozos.DE)...
const SOLA := 9               ## ...y el de las que se parten solas
const FLOJO := 3.0            ## por debajo de esta fuerza (Destrozos.fuerza) no le hace nada: punetazos de raso, balas
const MINIMO := 7.5           ## y lo menos que vale lo que da quien sabe (Destrozos.sabe), antes de contar su nivel: un tajo o una bala llevan poca fuerza
const VENTANA := 12           ## pasos en los que lo de un mismo atacante es un solo golpe: lo que vuela da en la pared y, ademas, revienta
const RACHA := 80             ## y en los que, de todo lo que de (una rafaga, ocho tentaculos, un rayo), no cuenta mas que...
const DE_RACHA := 1.5         ## ...estas veces su golpe mas fuerte
const OLVIDA := 45.0          ## segundos sin golpes tras los que esta como nueva: lo que tardan en curarse sus grietas
const AVISA := 0.5            ## parte del aguante a la que cruje
const TIEMBLA := 0.85         ## segundos desde que se decide hasta que cede. El mismo que en el sombreador, y que en derrumbe.py y edificios.py
const FIN := 2.35             ## y hasta que todo esta quieto
const FIN_SOLA := 3.6         ## lo mismo en las que se parten solas: hasta que no queda nada suyo que dibujar
const REHACE := 1.8           ## lo que tarda en volver a la vista. El mismo que en el sombreador
const PILLA := Vector2(0.40, 1.20)      ## segundos tras ceder en los que cae encima de alguien
const LLEGA := 0.98           ## y en los que llega al suelo la planta de arriba. El segundo golpe del sonido `derrumbe`, y el mismo que en el sombreador: hasta ahi, con sus boquetes
const ALREDEDOR := 1.2        ## metros de calle a los que llega lo que cae
const DANO := 0.2             ## parte de la vida que quita una casa; un muro o un arbol, menos (Casa.bulto)
const DANO_DUENO := 0.05      ## a un dueno de isla
const RESPIRO := 1.0          ## segundos en los que a nadie le cae encima otra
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
const BOCANADAS := 150        ## las que caben a la vez: si caen muchas juntas, a menos por casa
const CUELGAN := 3            ## cosas de las que colgaban o estaban pegadas que se rompen en cada paso
const BORDES := 18            ## sitios por los que sale el polvo de cada una, buscados una sola vez
const A_LA_VEZ := 2           ## las que empiezan a temblar, y las que ceden, en un mismo paso: un ataque puede tirar diez de golpe, y las demas van en los pasos siguientes
const BAJO := 1.1             ## altura a la que para una ruina que cierra el paso (Casa.cierra)


class Casa:
	var o := -1                   ## su objeto en Destrozos
	var choques := PackedInt32Array()        ## los de en pie...
	var choque := -1              ## ...y el primero de ellos
	var muros := PackedInt32Array()          ## los de la ruina
	var sitio := Rect2()          ## lo que ocupa en el suelo, con los lados a norte y a este
	var medio := Vector2.ZERO     ## y, en sus ejes, medio ancho y medio fondo, con el coseno y el seno de lo que esta girada
	var ca := 1.0
	var sa := 0.0
	var redonda := false
	var alto := 0.0               ## hasta el alero
	var trozos := PackedInt32Array()         ## los que llevan algo suyo. En las de ficha: el suyo, el de lo menudo y el que solo se dibuja caida; -1, no tiene
	var aguanta := 60.0
	var bulto := 1.0              ## lo que pesa la caida: 1, una casa; 0.25, un arbolito o un tramo de tapia
	var sola := false             ## la ha partido edificios.py
	var es := -1                  ## y su numero en la tabla de vistas
	var cierra := false           ## detras no se pisa: su ruina sigue cerrando el paso
	var parece_casa := false      ## de lejos vale un bulto con sus colores (Montones.pon_casas)
	var limite := false           ## una tapia apoyada en el borde de la isla: cae ella, y lo que choca se queda como estaba
	var cuelga: Array[Casa] = []  ## es una guirnalda, y estos son sus apoyos: en cuanto cae uno, cae. No choca con nada (`choque`, -1)...
	var cuelgan: Array[Casa] = [] ## ...y las que cuelgan de esta
	var moviles := []             ## lo que gira en lo alto de ella: [nodo, lo suyo en Escenario._moviles, como estaba, vueltas por segundo], desde que cae hasta que vuelve
	var cajon := AABB()           ## lo que ocupa en el suelo, para saber si entra en la camara
	var ficha := {}               ## lo demas que dice su ficha (Montones)
	var fase := Fase.EN_PIE
	var cuando := 0.0             ## en el reloj de Destrozos: empezo a temblar. INF, espera su turno
	var ida := false              ## ya no queda nada suyo que dibujar
	var lleva := 0.0              ## lo encajado
	var ultimo := -99.0           ## cuando fue el ultimo golpe
	var golpes := {}              ## atacante -> [paso del golpe, lo que vale; paso en que empezo la racha, su golpe mas fuerte, lo que lleva contado]
	var avisada := false
	var hacia := Vector3.RIGHT    ## por donde iba el ultimo golpe
	var de := 0                   ## identificador de quien la ha tirado
	var pillados := {}
	var golpazos := 0             ## los que ya se han notado: el de la planta baja y el de la de arriba
	var toldos: Array[AABB] = []
	var bordes: Array = []        ## por donde sale su polvo: sitio y hacia donde

	func centro() -> Vector3:
		return Vector3(sitio.get_center().x, 0.0, sitio.get_center().y)

	## De sus ejes al mundo. `u`, `w`: metros a lo ancho y a lo hondo desde su centro
	func en(u: float, w: float, y := 0.0) -> Vector3:
		var m := sitio.get_center()
		return Vector3(m.x + u * ca + w * sa, y, m.y - u * sa + w * ca)

	## Metros en planta de ese punto a su pared; 0, dentro
	func falta(p: Vector2) -> float:
		var v := p - sitio.get_center()
		if redonda:
			return maxf(v.length() - medio.x, 0.0)
		return Vector2(maxf(absf(v.x * ca - v.y * sa) - medio.x, 0.0), maxf(absf(v.x * sa + v.y * ca) - medio.y, 0.0)).length()

	func caida() -> bool:
		return fase == Fase.CAE or fase == Fase.RUINA or fase == Fase.VUELVE


var d: Destrozos
var casas: Array[Casa] = []
var montones: Montones            ## los escombros de las que se parten solas; null si en la isla no hay
var _por_objeto := {}
var _por_choque := {}
var _por_es := {}
var _fichas: Array[Casa] = []     ## las de ficha a mano
var _ruinas := {}                 ## choque de una ruina -> su casa
var _movidas: Array[Casa] = []    ## las que ahora no estan en pie
var _cola: Array[Casa] = []       ## y, de ellas, las que aun no han empezado a temblar
var _cuelgan: Array = []          ## lo que se va con ellas, por romper: objeto, hacia donde, quien ha sido
var _empezadas := 0               ## en este paso
var _cedidas := 0
var _ultimas := PackedFloat32Array()     ## cuando han empezado a caer las ultimas: el ruido y el polvo se reparten
var _les_dio := {}                ## identificador -> cuando le cayo una encima
var _marca: MeshInstance3D
var _marcada: Casa
var _nube: Explosion.Nube         ## el polvo de la caida: una sola llamada de dibujo, y ninguna si no cae nada


func _ready() -> void:
	process_physics_priority = 102      # despues de Destrozos: los golpes de este paso ya estan contados
	for f: Dictionary in d.casa.datos.casas:
		var c := Casa.new()
		c.o = int(f["objeto"])
		c.choques = d._choques[c.o]
		c.choque = c.choques[0] if not c.choques.is_empty() else -1
		c.muros = PackedInt32Array(f["muros"])
		c.alto = f["alto"]
		c.trozos = PackedInt32Array(f["trozos"])
		c.aguanta = d._d[c.o * d._n + Destrozos.AGUANTE]
		if f.has("es"):
			_lee_sola(c, f)
		else:
			var r: Array = f["sitio"]
			c.sitio = Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
			c.medio = c.sitio.size * 0.5
			_fichas.append(c)
		casas.append(c)
		_por_objeto[c.o] = c
		for i in c.choques:
			_por_choque[i] = c
		for i in c.muros:
			_ruinas[i] = c
			d.casa.quita_choque(i)
		c.cajon = AABB(Vector3(c.sitio.position.x, 0.0, c.sitio.position.y), Vector3(c.sitio.size.x, 2.0, c.sitio.size.y))
		_en_pie(c)
		_enciende(c, false)
	for c in casas:
		for o: int in c.ficha.get("cuelga", []):
			c.cuelga.append(_por_objeto[o])
			(_por_objeto[o] as Casa).cuelgan.append(c)
	if not _por_es.is_empty():
		montones = Montones.new()
		add_child(montones)
		d.prepara(montones.pintura(d.casa))


func _lee_sola(c: Casa, f: Dictionary) -> void:
	c.sola = true
	c.es = int(f["es"])
	c.ficha = f
	c.cierra = int(f["cierra"]) == 1
	c.limite = f.has("limite")
	c.medio = Vector2(f["medio"][0], f["medio"][1])
	c.ca = cos(f["giro"])
	c.sa = sin(f["giro"])
	c.parece_casa = not f.has("cuelga") and minf(c.medio.x, c.medio.y) > 1.5 and c.alto > 2.4 and c.alto < 25.0
	c.redonda = Array(c.choques).all(func(i: int) -> bool: return i >= d.casa._cajas.size()) and c.choques.size() == 1
	var ancho := Vector2(absf(c.medio.x * c.ca) + absf(c.medio.y * c.sa), absf(c.medio.x * c.sa) + absf(c.medio.y * c.ca))
	c.sitio = Rect2(Vector2(f["c"][0], f["c"][1]) - ancho, ancho * 2.0)
	c.bulto = clampf(pow(c.medio.x * c.medio.y * 4.0 * maxf(c.alto, 1.0) / 250.0, 0.4), 0.25, 1.0)
	_por_es[c.es] = c


func _exit_tree() -> void:
	for c in casas:      # se tienen unas a otras: si no se sueltan, no se van nunca
		c.cuelga.clear()
		c.cuelgan.clear()
		c.moviles.clear()
	if is_instance_valid(_marca):
		_marca.material_override = null


func es(o: int) -> bool:
	return _por_objeto.has(o)


## La casa entera que tiene ese choque, o null
func de_choque(i: int) -> Casa:
	return _por_choque.get(i)


## Ese choque es ahora de unos escombros
func es_ruina(i: int) -> bool:
	return _ruinas.has(i) or _por_choque.has(i) and (_por_choque[i] as Casa).caida()


## El numero en la tabla de vistas de la que falta en ese sitio; -1, ninguna. Con la camara ahi, se ve lo que se veria por su hueco (Escenario)
func hueco_en(p: Vector3) -> int:
	var q := Vector2(p.x, p.z)
	for c in _movidas:
		if c.sola and c.choque >= 0 and c.sitio.has_point(q) and c.caida() and c.falta(q) <= 0.0:
			return c.es
	return -1


## Donde ponerse para verla entera: hacia el lado mas despejado (?sitio=casa)
func delante(c: Casa = null) -> Vector3:
	c = casas[0] if c == null else c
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


## Para las pruebas en el navegador: como esta la primera (Fase), lo que lleva encajado y cuantas no estan en pie
func estado() -> Array:
	return [casas[0].fase, roundi(casas[0].lleva), _movidas.size()]


## Choques de ruinas que con todo en pie estan quitados
func guardados() -> int:
	return casas.reduce(func(n: int, c: Casa) -> int: return n + c.muros.size(), 0)


## Metros en planta de ese punto a la casa
func hasta(o: int, p: Vector2) -> float:
	return (_por_objeto[o] as Casa).falta(p)


## Y lo mas cerca que pasa de ella lo que va de `a` a `b`: a lo largo de un tramo, la distancia a un rectangulo baja y luego sube
func pasa(o: int, a: Vector2, b: Vector2) -> float:
	var c: Casa = _por_objeto[o]
	var x := 0.0
	var y := 1.0
	for k in 0 if a.is_equal_approx(b) else 14:
		var m := lerpf(x, y, 1.0 / 3.0)
		var n := lerpf(x, y, 2.0 / 3.0)
		if c.falta(a.lerp(b, m)) <= c.falta(a.lerp(b, n)):
			y = n
		else:
			x = m
	return c.falta(a.lerp(b, (x + y) * 0.5))


## En ese sitio hay ahora una ruina: ni grietas ni crateres
func en_ruina(p: Vector3, margen := 0.3) -> bool:
	var q := Vector2(p.x, p.z)
	for c in _movidas:
		if c.caida() and c.choque >= 0 and c.sitio.grow(margen).has_point(q) and c.falta(q) <= margen:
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
	Sonido.toca("cruje", c.centro() + Vector3.UP * 2.0, (1.0 if primera else 0.6) * lerpf(0.5, 1.0, c.bulto))
	_del_alero(c, 9 if primera else 4, d._polvo, true)
	if not primera:
		return
	var suyas := d.casa.heridas.paredes.filter(func(h: Heridas.Herida) -> bool: return c.choques.has(h.cara / 4))
	var de: Array = suyas.slice(-2).map(func(h: Heridas.Herida) -> Array: return [h.punto, h.normal])
	if de.is_empty() and not c.redonda:
		# la cara por la que le llego, en sus ejes
		var v := Vector2(-c.hacia.x * c.ca + c.hacia.z * c.sa, -c.hacia.x * c.sa - c.hacia.z * c.ca)
		v = Vector2(signf(v.x), 0.0) if absf(v.x) > absf(v.y) else Vector2(0.0, signf(v.y))
		var p := c.en(v.x * c.medio.x, v.y * c.medio.y)
		de.append([p + Vector3.UP * minf(1.6, c.alto * 0.5), (p - c.centro()).normalized()])
	for q: Array in de:
		var u := Vector3(q[1].z, 0.0, -q[1].x).normalized()
		for k: Vector2 in [Vector2(1.9, 0.9), Vector2(-1.7, 1.6), Vector2(0.4, 2.7)]:
			var p: Vector3 = q[0] + u * k.x + Vector3.UP * k.y
			if p.y < c.alto - 0.3 and c.falta(Vector2(p.x, p.z)) < 0.4:
				d.casa.heridas.pared(p, q[1], Heridas.SOLO_GRIETAS)


# ---------------------------------------------------------------- caer

## La tira: hacia donde se inclina y quien ha sido (identificador, 0 nadie)
func tira(c: Casa, hacia: Vector3, de := 0) -> void:
	if c.fase != Fase.EN_PIE:
		return
	c.fase = Fase.TIEMBLA
	c.cuando = INF
	c.hacia = Vector3(hacia.x, 0.0, hacia.z).normalized() if Vector2(hacia.x, hacia.z).length() > 0.05 else Vector3.RIGHT
	c.de = de
	c.pillados.clear()
	c.golpes.clear()
	c.golpazos = 0
	d._estado[c.o] = Destrozos.ROTO
	d.rotos.append(c.o)
	_movidas.append(c)
	if c.choque < 0 or _empezadas < A_LA_VEZ and _cola.is_empty():
		_empieza(c)
	else:
		_cola.append(c)


## Cuantas han empezado a caer en el ultimo segundo: entre ellas se reparten el ruido y el polvo
func _juntas() -> int:
	while not _ultimas.is_empty() and d._reloj - _ultimas[0] > 1.0:
		_ultimas.remove_at(0)
	return _ultimas.size()


func _empieza(c: Casa) -> void:
	var juntas := _juntas()
	if c.choque >= 0:
		_empezadas += 1
		_ultimas.append(d._reloj)
	c.cuando = d._reloj + (randf() * 0.22 if juntas > 0 and c.sola and c.choque >= 0 else 0.0)      # diez a la vez no caen al mismo compas
	d._cuando[c.o] = c.cuando
	d._escribe(c.o * 2, Color(c.cuando, c.hacia.x, 0.0, c.hacia.z))
	d._escribe(c.o * 2 + 1, Color(c.centro().x, c.centro().z, SOLA if c.sola else TIPO, 0.0))
	d._mueve_hasta = maxf(d._mueve_hasta, c.cuando + _fin(c) + 0.3)
	for t in c.trozos:
		d._aparta(t)
	for k in c.cuelgan:      # lo que cuelga de ella, a la vez
		if k.fase == Fase.EN_PIE:
			tira(k, c.hacia, c.de)
	if c.choque < 0:
		return
	_pinta_marca(c, true)
	_alarma(c)
	if juntas < 3:
		Sonido.toca("cruje", c.centro() + Vector3.UP * 2.0, lerpf(0.45, 1.0, c.bulto), 0.85)
		_sacude(c, 0.05 * c.bulto, TIEMBLA)
	_del_alero(c, maxi(2, roundi(ALERO * c.bulto / (1.0 + juntas * 0.5))), _suya())


func _fin(c: Casa) -> float:
	return FIN_SOLA if c.sola else FIN


func _cede(c: Casa) -> void:
	c.fase = Fase.CAE
	if c.choque < 0:      # una guirnalda: ni choca, ni tapa, ni levanta polvo
		return
	_suelta_moviles(c)
	_cedidas += 1
	_enciende(c, true)
	_pinta_marca(c, false)
	var casa := d.casa
	if c.limite:
		pass
	elif c.cierra:
		for i in c.choques:
			casa.rebaja(i, BAJO)
	else:
		for i in c.choques:
			casa.quita_choque(i)
		for i in c.choques if not c.sola else PackedInt32Array():      # en las otras, celda a celda (Destrozos): detras puede haber un sitio al que no se llega
			casa.pisa(i)
		for i in c.muros:
			casa.pon_choque(i)
		casa._rutas.clear()
		for i in c.choques:
			for k in casa.celdas_de(i):
				d._por_mirar.append(Vector2i(c.o, k))
	c.toldos.clear()
	for i in range(casa._vuelos.size() - 1, -1, -1):
		var v := casa._vuelos[i].get_center()
		if c.falta(Vector2(v.x, v.z)) < 1.8:
			c.toldos.append(casa._vuelos[i])
			casa._vuelos.remove_at(i)
	if c.sola:
		montones.prepara(c)
		casa.falta(c.es, true)
	var juntas := _juntas()
	if juntas < 4 or randf() < 0.3:
		Sonido.toca("derrumbe", c.centro() + Vector3.UP * 1.5, lerpf(0.4, 1.0, c.bulto) / (1.0 + maxi(juntas - 1, 0) * 0.25), lerpf(1.35, 1.0, c.bulto))
	_ola(c, juntas)
	d.cuenta += 1
	d.de_quien = c.de
	d.roto.emit(c.o)
	for q: int in d._encima.get(c.o, PackedInt32Array()):
		_cuelgan.append([q, c.hacia, c.de])
	_descuelga(CUELGAN if c.sola else _cuelgan.size())


## Rompe unas cuantas de las que colgaban de lo que ha caido: todas en el mismo paso se notaria. Sin polvo ni ruido, que ya los pone la casa
func _descuelga(cuantas: int) -> void:
	d.sin_polvo = true
	for k in mini(cuantas, _cuelgan.size()):
		var q: Array = _cuelgan.pop_front()
		d.de_quien = q[2]
		d.rompe(q[0], q[1], 1.5)
	d.sin_polvo = false


## A quien este debajo o pegado a la pared: lo tira y le quita un quinto. A quien juega no lo mata nunca
func _pilla(c: Casa) -> void:
	var suyo: Variant = instance_from_id(c.de) if c.de != 0 else null
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		var l := n as Luchador
		var p := Vector2(l.global_position.x, l.global_position.z)
		if c.pillados.has(l.get_instance_id()) or not _cerca_de(c, l.global_position, ALREDEDOR) or l.global_position.y > c.alto or not l.en_pie():
			continue
		c.pillados[l.get_instance_id()] = true
		if c.sola and d._reloj - float(_les_dio.get(l.get_instance_id(), -99.0)) < RESPIRO:
			continue
		_les_dio[l.get_instance_id()] = d._reloj
		var fuera := _afuera(c, p)
		var quita := l.vida_maxima * (DANO_DUENO if l is Dueno else DANO) * c.bulto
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
	var v := p - m
	var u := Vector2(v.x * c.ca - v.y * c.sa, v.x * c.sa + v.y * c.ca)
	var fuera := u - u.clamp(-c.medio, c.medio)
	if not c.redonda and fuera.length() > 0.05:
		v = Vector2(fuera.x * c.ca + fuera.y * c.sa, -fuera.x * c.sa + fuera.y * c.ca)
	return Vector3(v.x, 0.0, v.y).normalized() if v.length() > 0.05 else c.hacia


# ---------------------------------------------------------------- la gente que no pelea

## Quien lleva a la gente de la isla (principal.gd); null si el escenario va suelto
func _poblacion() -> Poblacion:
	return d.casa.get_parent().get("poblacion") as Poblacion if d.casa.is_inside_tree() else null


func _paisanos() -> Array:
	var p := _poblacion()
	return p.paisanos if p != null else []


func _cerca_de(c: Casa, p: Vector3, metros: float) -> bool:
	return c.sitio.grow(metros).has_point(Vector2(p.x, p.z)) and c.falta(Vector2(p.x, p.z)) < metros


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
	var m := c.medio + Vector2.ONE * (ALREDEDOR + 0.15)
	var mejor := Vector3.INF
	var n := ceili((m.x + m.y) * 4.0 / 0.4)
	for i in n:
		var a := 4.0 * i / n      # los cuatro lados, uno detras de otro
		var t := fmod(a, 1.0) * 2.0 - 1.0
		var q: Vector2 = [Vector2(t, -1.0), Vector2(1.0, t), Vector2(-t, 1.0), Vector2(-1.0, -t)][int(a)] * m
		var s := c.en(q.x, q.y, p.y)
		if s.distance_squared_to(p) < mejor.distance_squared_to(p) and d.casa.libre(s, 0.3) and not _bajo_otra(c, s):
			mejor = s
	return mejor if mejor.is_finite() else d.casa.sitio_libre(p, 0.3)


## Ahi esta cayendo otra
func _bajo_otra(c: Casa, p: Vector3) -> bool:
	for q in _movidas:
		if q != c and (q.fase == Fase.TIEMBLA or q.fase == Fase.CAE) and _cerca_de(q, p, ALREDEDOR):
			return true
	return false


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
	_empezadas = 0
	_cedidas = 0
	if _movidas.is_empty():
		_cuelgan.clear()
		return
	if not _cuelgan.is_empty():
		_descuelga(CUELGAN)
	while not _cola.is_empty() and _empezadas < A_LA_VEZ:
		_empieza(_cola.pop_front())
	var paso := Engine.get_physics_frames()
	var levantadas := 0
	for c: Casa in _movidas.duplicate():
		if c.fase == Fase.RUINA and (paso + c.o) % 20 != 0:
			continue
		var hace := d._reloj - c.cuando
		match c.fase:
			Fase.TIEMBLA:
				if hace >= TIEMBLA and (_cedidas < A_LA_VEZ or c.choque < 0):
					_cede(c)
			Fase.CAE:
				if c.choque < 0:
					if hace >= _fin(c):
						c.fase = Fase.RUINA
						_se_va(c, true)
					continue
				_tumba_moviles(c, hace - TIEMBLA)
				if hace > TIEMBLA + PILLA.x and hace < TIEMBLA + PILLA.y:
					_pilla(c)
				if hace > TIEMBLA + PILLA.x and (not c.sola or (paso + c.o) % 4 == 0):
					_aparta(c, true)
				if c.golpazos == 0 and hace > TIEMBLA + PILLA.x:
					c.golpazos = 1
					_sacude(c, 0.09 * c.bulto, 0.4)
				elif c.golpazos == 1 and hace > TIEMBLA + LLEGA:
					c.golpazos = 2
					_cura(c)
					_sacude(c, 0.20 * c.bulto, 0.8)
				if hace >= _fin(c):
					_tumba_moviles(c, 99.0)
					c.fase = Fase.RUINA
					_se_va(c, true)
					_muda(c)
					cayo.emit(c)
			Fase.RUINA:
				if hace > VUELVE and levantadas == 0 and c.cuelga.all(func(q: Casa) -> bool: return q.fase == Fase.EN_PIE) and not _en_lo_abierto() and not _hay_alguien(c):
					if not _se_ve(c):
						levantadas += 1
						levanta(c)
					elif hace > HARTA:
						levantadas += 1
						_vuelve(c)
			Fase.VUELVE:
				if d._reloj - d._cuando[c.o] > REHACE:
					levanta(c)


func _cura(c: Casa) -> void:
	for i in c.choques:
		d.casa.heridas.cura_de(i)


## Ya no queda nada suyo que dibujar: los trozos en los que no hay mas que lo caido, ni se mandan
func _se_va(c: Casa, si: bool) -> void:
	if c.sola and c.ida != si:
		c.ida = si
		d.casa.va(c.trozos, 1 if si else -1)


## Quien juega pisa un solar, o un patio al que solo se llega con casas en el suelo. Mientras, no vuelve ninguna: podria cortarle la salida aunque el no este en su sitio. Con
## todo en pie, desde cualquier otro sitio se llega a todas partes
func _en_lo_abierto() -> bool:
	var casa := d.casa
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO):
		if n is Jugador and not n is Bot:
			var k := casa._celda((n as Node3D).global_position)
			if Rect2i(Vector2i.ZERO, casa._celdas).has_point(k) and casa._dentro0[k.y * casa._celdas.x + k.x] == 0:
				return true
	return false


## A los que estan lejos y ni se mueven no se los espera: `_choques` los aparta
func _hay_alguien(c: Casa) -> bool:
	var cam := get_viewport().get_camera_3d()
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO) + _paisanos():
		var p := (n as Node3D).global_position
		if _cerca_de(c, p, 0.9) and not (n is Bot and (n as Bot)._dormido) and not (n is Paisano and cam != null and cam.global_position.distance_to(p) > Vecino.DUERME):
			return true
	if cam != null and _cerca_de(c, cam.global_position, 0.9) and cam.global_position.y < c.alto + 3.0:
		return true
	# en un patio al que solo se llega por donde estaba
	var suyas: PackedInt32Array = d._abiertas.get(c.o, PackedInt32Array())
	for n in get_tree().get_nodes_in_group(Luchador.GRUPO) if suyas.size() > 40 else []:
		var k := d.casa._celda((n as Node3D).global_position)
		if suyas.has(k.y * d.casa._celdas.x + k.x) and not (n is Bot and (n as Bot)._dormido):
			return true
	return false


func _se_ve(c: Casa) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(c.centro()) > LEJOS:
		return false
	for k: Vector3 in [Vector3(0.0, 0.2, 0.0), Vector3(-1.0, 0.1, -1.0), Vector3(1.0, 0.1, -1.0), Vector3(-1.0, 0.1, 1.0), Vector3(1.0, 0.1, 1.0), Vector3(0.0, 1.0, 0.0)]:
		if cam.is_position_in_frustum(c.en(c.medio.x * k.x, c.medio.y * k.z, c.alto * k.y)):
			return true
	return false


## A la vista: las piezas vuelven por donde se fueron. Los choques, desde ya, para que no entre nadie
func _vuelve(c: Casa) -> void:
	c.fase = Fase.VUELVE
	d._cuando[c.o] = d._reloj
	_se_va(c, false)
	_choques(c, true)
	d._escribe(c.o * 2 + 1, Color(c.centro().x, c.centro().z, SOLA if c.sola else TIPO, d._reloj))
	d._mueve_hasta = maxf(d._mueve_hasta, d._reloj + REHACE + 0.2)
	Sonido.toca("cruje", c.centro() + Vector3.UP * 2.0, 0.8 * lerpf(0.5, 1.0, c.bulto), 1.15)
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
	_movidas.erase(c)
	_cola.erase(c)
	_cura(c)
	if estaba == Fase.CAE or estaba == Fase.RUINA:
		_choques(c, true)
	for q in c.moviles:
		if is_instance_valid(q[0]):
			q[0].transform = q[2]
			q[1][2] = q[3]
	c.moviles.clear()
	d._estado[c.o] = Destrozos.ENTERO
	d.rotos.erase(c.o)
	_en_pie(c)
	if is_finite(c.cuando):
		for t in c.trozos:
			d._devuelve(t)
	_se_va(c, false)
	if c.sola and c.choque >= 0 and estaba != Fase.TIEMBLA:
		d.casa.falta(c.es, false)
	_enciende(c, false)
	_pinta_marca(c, false)


## Lo que gira en lo alto de ella (las aspas de un molino, la linterna de un faro, las agujas de un reloj) deja de dar vueltas...
func _suelta_moviles(c: Casa) -> void:
	for t: int in c.ficha.get("moviles", []):
		var m: MeshInstance3D = d.casa._trozos[t]
		for q: Array in d.casa._moviles:
			if q[0] == m and m != null:
				c.moviles.append([m, q, m.transform, q[2]])
				q[2] = 0.0


## ...y cae con ella: lo grande se queda tumbado encima de los escombros, y lo pequeno se pierde debajo
func _tumba_moviles(c: Casa, hace: float) -> void:
	for q in c.moviles:
		if not is_instance_valid(q[0]):
			continue
		var de: Transform3D = q[2]
		var eje: Vector3 = q[1][1]
		var mide: Vector3 = (q[0] as MeshInstance3D).mesh.get_aabb().size
		var ancho := maxf(mide.x, maxf(mide.y, mide.z))
		var suelo := 0.75 if absf(eje.y) < 0.5 else ancho * 0.3
		var baja := 4.9 * maxf(hace, 0.0) * maxf(hace, 0.0)
		var k := clampf(baja / maxf(de.origin.y - suelo, 0.8), 0.0, 1.0)
		var tumba := eje.cross(Vector3.UP).normalized() if absf(eje.y) < 0.5 else Vector3.RIGHT
		var gira := Basis(eje, float(q[3]) * minf(maxf(hace, 0.0), 1.2)) * de.basis
		(q[0] as MeshInstance3D).transform = Transform3D(Basis(tumba, k * k * (1.38 if absf(eje.y) < 0.5 else 0.4)) * gira, Vector3(de.origin.x, maxf(de.origin.y - baja, minf(suelo, de.origin.y)), de.origin.z))
		if k >= 1.0 and ancho < 2.6:
			(q[0] as MeshInstance3D).scale = Vector3.ONE * 0.001


## Vuelven los de la casa y se van los de la ruina, con sus caminos
func _choques(c: Casa, en_pie: bool) -> void:
	var casa := d.casa
	if en_pie:
		casa._vuelos.append_array(c.toldos)
		c.toldos.clear()
	if c.limite or c.choque < 0:
		return
	if c.cierra:
		for i in c.choques if en_pie else PackedInt32Array():
			casa.rebaja(i)
		return
	if not en_pie or not casa._formas[c.choque].disabled:
		return
	for i in c.muros:
		casa.quita_choque(i)
	for i in c.choques:
		casa.pon_choque(i)
	for i in c.choques:
		casa.pisa(i, false)
	if d._abiertas.has(c.o):
		casa.cierra_celdas(d._abiertas[c.o])
		d._abiertas.erase(c.o)
	# las de dentro pueden estar apuntadas a algo de al lado que tambien se rompio: con la casa puesta, por ahi no se pasa
	var suyas := {}
	for i in c.choques:
		for k in casa.celdas_de(i):
			suyas[k] = true
	for o: int in d._abiertas.keys():
		var fuera := PackedInt32Array()
		var siguen := PackedInt32Array()
		for k: int in d._abiertas[o]:
			if suyas.has(k):
				fuera.append(k)
			else:
				siguen.append(k)
		if not fuera.is_empty():
			casa.cierra_celdas(fuera)
			d._abiertas[o] = siguen
	d._por_mirar = d._por_mirar.filter(func(q: Vector2i) -> bool: return q.x != c.o)
	d._al_lado(c.sitio.grow(3.0))
	casa._rutas.clear()
	_aparta(c)
	_muda(c)


## Lo que lee el sombreador de una casa en pie: que es una casa, y sus paredes si tienen heridas
func _en_pie(c: Casa) -> void:
	d._escribe(c.o * 2, Color(0.0, 0.0, 0.0, 1.0))
	d._escribe(c.o * 2 + 1, Color(c.centro().x, c.centro().z, SOLA if c.sola else TIPO, 0.0))


## El trozo de lo que no se ve con la casa en pie: ni se dibuja
func _enciende(c: Casa, si: bool) -> void:
	var m := d.casa._trozos[c.trozos[2]] if not c.sola and c.trozos.size() > 2 and c.trozos[2] >= 0 else null
	if m:
		m.layers = 1 if si else 0


## Lo llama Destrozos.al_cargar, por si el barrio carga despues
func al_cargar(t: int) -> void:
	for c in _fichas:
		if c.trozos.size() > 2 and c.trozos[2] == t:
			_enciende(c, c.fase != Fase.EN_PIE)


# ---------------------------------------------------------------- lo que se ve

## El edificio de ese numero en la tabla de vistas
func la_de(e: int) -> Casa:
	return _por_es[e]


## Estas, de lejos y sin sitio para dibujarlas enteras, en sencillo
func pon_casas(cuales: Array[Casa]) -> void:
	if montones:
		montones.pon_casas(cuales)


## De las que faltan, estas son las que se verian desde la camara: de ellas se dibujan los escombros, sin pasar de esos triangulos si se puede. Devuelve los que cuestan. Lo llama Escenario
func pinta(cuales: PackedInt32Array, ojo: Vector3, caben: int) -> int:
	return 0 if montones == null else montones.pinta(Array(cuales).map(func(e: int) -> Casa: return _por_es[e]), Vector2(ojo.x, ojo.z), d.casa, caben)


func _sacude(c: Casa, fuerza: float, dura: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and cam.get_parent() is CamaraTercera:
		var lejos := cam.global_position.distance_to(c.centro())
		if lejos < 34.0:
			(cam.get_parent() as CamaraTercera).sacude(fuerza * clampf(1.25 - lejos / 28.0, 0.12, 1.0), dura)
			if fuerza > 0.08:
				Sonido.tiembla(70 if fuerza > 0.15 else 30)


## Un punto del borde de la casa, de los lados que dan a la calle, y hacia donde sale. En las que se parten solas se buscan una vez: mirar si cabe alguien es lo mas caro de la caida
func _del_borde(c: Casa) -> Array:
	if not c.sola:
		return _busca_borde(c)
	if c.bordes.is_empty():
		for k in BORDES:
			c.bordes.append(_busca_borde(c))
	return c.bordes[randi() % BORDES]


func _busca_borde(c: Casa) -> Array:
	for vez in 8:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a))
		var kx := c.medio.x / maxf(absf(v.x), 0.001)
		var kz := c.medio.y / maxf(absf(v.y), 0.001)
		var u := v * minf(kx, kz)
		var n := v if c.redonda else Vector2(signf(v.x), 0.0) if kx < kz else Vector2(0.0, signf(v.y))
		if c.redonda:
			u = v * c.medio.x
		var p := c.en(u.x, u.y)
		var fuera := c.en(u.x + n.x, u.y + n.y) - p
		if vez == 7 or d.casa.libre(p + fuera * 0.9, 0.3):
			return [p, fuera]
	return [c.centro(), c.hacia]


func _del_alero(c: Casa, cuantas: int, nube: Explosion.Nube, con_cascotes := false) -> void:
	nube.visible = true
	var talla := lerpf(0.6, 1.0, c.bulto)
	for i in cuantas:
		var b := _del_borde(c)
		nube.bocanada(b[0] + b[1] * 0.35 + Vector3.UP * (c.alto - randf_range(0.0, 0.5)), b[1] * randf_range(0.2, 0.7) + Vector3.DOWN * randf_range(3.0, 6.5), talla * randf_range(0.18, 0.36), randf_range(0.7, 1.1), 0.0, randf_range(0.0, 0.35))
		if con_cascotes and i % 3 == 0:
			d.casa.heridas.cascotes.suelta(b[0] + b[1] * 0.35 + Vector3.UP * c.alto, b[1], 2, 0.06, Heridas.YESO, 0.8)


func _suya() -> Explosion.Nube:
	if _nube == null:
		_nube = Explosion.Nube.crea(self, Vector3.ZERO, BOCANADAS, 2.3, 0.55)
		_nube.custom_aabb = AABB(Vector3(-500.0, -20.0, -500.0), Vector3(1000.0, 90.0, 1000.0))
		for q: String in ["humo", "humo_sombra", "tinta"]:
			_nube._pintura.set_shader_parameter(q, d._polvo._pintura.get_shader_parameter(q))
	return _nube


## La ola de polvo que tapa el cambio: sale por abajo, barre la calle y luego sube. `juntas`: las que caen con ella
func _ola(c: Casa, juntas := 0) -> void:
	_suya().visible = true
	var parte := lerpf(0.3, 1.0, c.bulto) / (1.0 + maxi(juntas - 1, 0) * 0.35)
	var talla := lerpf(0.55, 1.0, c.bulto)
	# dos golpes de polvo: al ceder la planta baja y al llegar la de arriba
	for i in maxi(4, roundi(OLA * parte)):
		var b := _del_borde(c)
		var tarde := i % 2 == 1
		var fuera: Vector3 = b[1].rotated(Vector3.UP, randf_range(-0.55, 0.55))
		_nube.bocanada(b[0] - b[1] * 0.4 + Vector3.UP * randf_range(0.4, 1.1), fuera * (randf_range(5.0, 11.0) if tarde else randf_range(3.0, 7.0)) * talla + Vector3.UP * randf_range(0.0, 1.2),
			talla * (randf_range(0.85, 1.45) if tarde else randf_range(0.6, 1.0)), randf_range(1.3, 2.1), 0.0, (LLEGA - 0.14 if tarde else 0.06) + randf_range(0.0, 0.18))
	for i in maxi(3, roundi(NUBE * parte)):
		var p := c.en(randf_range(-1.0, 1.0) * c.medio.x, randf_range(-1.0, 1.0) * c.medio.y, randf_range(0.6, 3.0) * talla)
		_nube.bocanada(p, Vector3(randf_range(-1.6, 1.6), randf_range(1.5, 5.0) * talla, randf_range(-1.6, 1.6)), talla * randf_range(1.0, 1.75), randf_range(1.3, 2.3), 0.0, 0.40 + 0.84 * randf())


## En el suelo, el sitio al que va a caer. Hay una marca sola: si tiemblan varias, la de la mas cercana a la camara
func _pinta_marca(c: Casa, si: bool) -> void:
	if not si:
		if _marcada == c:
			_marcada = null
			_marca.visible = false
		return
	if _marca == null:
		_marca = marca()
		add_child(_marca)
	var cam := get_viewport().get_camera_3d()
	if _marcada != null and _marcada != c and (cam == null or _marcada.falta(Vector2(cam.global_position.x, cam.global_position.z)) < c.falta(Vector2(cam.global_position.x, cam.global_position.z))):
		return
	_marcada = c
	_marca.visible = true
	var m := (c.medio + Vector2.ONE * ALREDEDOR) * 2.0
	_marca.global_transform = Transform3D(Basis(Vector3.UP, atan2(c.sa, c.ca)) * Basis.from_scale(Vector3(m.x, 1.0, m.y)), c.centro() + Vector3.UP * 0.03)
	(_marca.material_override as ShaderMaterial).set_shader_parameter("mide", m)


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


## Para que los sombreadores de la marca y de los escombros se preparen durante la carga
static func muestra(padre: Node3D) -> void:
	var m := marca()
	m.tree_exiting.connect(func() -> void: m.material_override = null)
	m.rotation.x = PI * 0.5
	padre.add_child(m)
	padre.add_child(Montones.muestra())


## Todo en pie
func limpia() -> void:
	for c in casas:
		levanta(c)
