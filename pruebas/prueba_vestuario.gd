extends "res://pruebas/base_prueba.gd"
## El vestuario de los que no son el protagonista: marine, cabo, contrabandista, pregonera, encuadernadora, comandante, sereno, sastra y los seis vecinos. Que cada uno cueste lo mismo que un marine (una malla, dos dibujos y
## ningun sombreador nuevo), que la piel no se rasgue en ninguna postura y que, sin decirle de quien, `Uniforme` de el marine de siempre.
## Con pantalla deja fotos: todos juntos y cada uno por los cuatro lados, corriendo, con el sable, con el fusil, en el suelo, de cerca y a 30 metros.
## QUE=juntos,solos,vuelta,gestos,cerca,lejos,vecinos,metros,bronce limita las fotos (vuelta: los ocho lados; vecinos: los seis en sus tomas y a 2, 6 y 20 metros; metros: uno a esas
## distancias con el campo de vision del juego; bronce: lo mismo y de cerca, con la piel de la Armadura); DE=sereno,sastra: a quien se retrata

const PELEAN := ["marine", "cabo", "contrabandista", "pregonera", "encuadernadora", "comandante", "sereno", "sastra", "crupier", "alcaide", "herrera", "capitana", "minero", "pirata_1a", "pirata_1b", "pirata_2a", "pirata_2b", "pirata_3a", "pirata_3b"]
const VECINOS := ["vecina_1", "vecina_2", "vecina_3", "vecino_1", "vecino_2", "vecino_3"]
const TOMAS := {"idle": 0.3, "agacha": 0.5, "alza": 0.45, "cruz": 0.5, "walk": 0.25}      ## las de los vecinos, y por donde se retratan
const DUENAS := ["pregonera", "encuadernadora", "sereno", "sastra", "crupier", "alcaide", "herrera", "minero"]      ## pelean con su fruta: ni fusil ni sable
const SIN_FUSIL := ["comandante", "capitana", "pirata_2a", "pirata_2b"]      ## solo sable
const RETRATA := {"crupier": ["corre", "alza", "tira", "agacha", "suelo"], "alcaide": ["corre", "invoca", "agacha", "suelo"], "herrera": ["corre", "tajo", "agacha", "suelo"], "capitana": ["corre", "guardia", "tajo2", "cruz", "invoca", "suelo"], "minero": ["corre", "tajo", "cruz", "agacha", "suelo"]}      ## con QUE=gestos, los de su pelea y no los de todos
const SUYAS := {"cruz": ["marine", "comandante", "capitana"], "estocada": ["marine", "comandante", "capitana"], "tajo_2": ["marine", "comandante", "capitana"]}      ## posturas que solo se miden en algunos
const TRIANGULOS := {"marine": 6500, "cabo": 6500, "contrabandista": 6500, "pregonera": 7500, "encuadernadora": 7500, "comandante": 7500, "sereno": 7500, "sastra": 7500, "crupier": 7500, "alcaide": 7500, "herrera": 7500, "capitana": 7500, "minero": 7500, "vecina": 5000, "vecino": 5000, "pirata": 4500}
const PESO := {"glb": 300_000, "png": 500_000}      ## bytes, como mucho
const ALTO := {"marine": Vector2(1.80, 1.95), "cabo": Vector2(1.70, 1.90), "contrabandista": Vector2(1.70, 1.90), "pregonera": Vector2(1.78, 2.20), "encuadernadora": Vector2(1.85, 2.00), "comandante": Vector2(1.76, 1.92), "sereno": Vector2(1.80, 1.98), "sastra": Vector2(1.88, 2.08), "crupier": Vector2(1.90, 2.04), "alcaide": Vector2(1.82, 1.96), "herrera": Vector2(1.74, 1.90), "capitana": Vector2(1.70, 1.86), "minero": Vector2(1.70, 1.90), "vecina": Vector2(1.85, 2.00), "vecino": Vector2(1.70, 1.88), "pirata": Vector2(1.70, 1.95)}      ## metros, de pie
const SE_ESTIRA := 1.6         ## como mucho, tantas veces lo que se estira la piel de un marine en la misma postura
const SEPARA := 1.25

var _cam: Camera3D
var _todos: Array[Maniqui] = []
var _anterior := ""          ## la ultima postura


## Un marine con la ropa de otro, que no pelea
class Maniqui extends Marine:
	var de := "marine"

	func _carga_modelo() -> void:
		_piel = Uniforme.pintura(de)
		_modelo = Uniforme.viste(_piel, de)
		_pinturas = [_piel]
		arsenal.cuelga(_modelo)

	func _equipa(id: String) -> void:
		var suyo: Variant = _piel.get_shader_parameter("color_zona")
		super(id)
		if suyo != null:
			_piel.set_shader_parameter("color_zona", suyo)

	func malla() -> MeshInstance3D:
		return esqueleto().get_node_or_null("Sombra") as MeshInstance3D

	func esqueleto() -> Skeleton3D:
		return _modelo.find_children("*", "Skeleton3D", true, false)[0]


func _armado(m: Maniqui, con := "sable") -> bool:
	return m.de in PELEAN and not m.de in DUENAS and (con != "fusil" or not m.de in SIN_FUSIL)


## Lo de los vecinos vale para los tres de cada cuerpo
func _tope(de_quien: Dictionary, de: String) -> Variant:
	return de_quien[de.get_slice("_", 0)]


func _pon(de: String, donde: Vector3) -> Maniqui:
	var m := Maniqui.new()
	m.de = de
	m.humano = juego.jugador
	m.marcador = juego.marcador
	m.primera = "sable"
	m.pelea = false
	m.position = donde
	juego.add_child(m)
	m.reset_physics_interpolation()
	juego.bots.append(m)
	return m


# ---------------------------------------------------------------- posturas

func _avanza(n: int) -> void:
	for k in n:
		for m in _todos:
			m._anima(1.0 / 60.0)
		await get_tree().process_frame


func _postura(que: String) -> void:
	for m in _todos:
		m.vuelco = 0.0
		m._modelo.position.y = 0.0
		m.rapidez = 0.0
		m.encarado = false
		m.postura(false)
		m.arsenal.empunna(Arsenal.NADA if not _armado(m) else (Arsenal.FUSIL if que == "fusil" and _armado(m, que) else Arsenal.SABLE))
	await _avanza(110 if _anterior in ["tajo2", "estocada"] else 45)      # que acabe el gesto de antes
	_anterior = que
	match que:
		"corre", "corre2":
			for m in _todos:
				m.rapidez = Jugador.CORRE
			await _avanza(72 if que == "corre" else 88)
		"guardia":
			for m in _todos:
				m.postura(true, 0.0, "sable/sable_guardia")
			await _avanza(40)
		"tajo", "tajo2":
			for m in _todos:
				m.gesto("tajo1" if que == "tajo" else "tajo3")
			await _avanza(20 if que == "tajo" else 34)
		"fusil":
			for m in _todos:
				m.encarado = _armado(m, que)
			await _avanza(45)
		"tajo_2", "estocada":
			for m in _todos:
				m.gesto("tajo2" if que == "tajo_2" else "carga")
			await _avanza(14 if que == "tajo_2" else 24)
		"cruz", "invoca", "agacha", "alza", "tira":
			for m in _todos:
				m.en_aire(true, que)
			await _avanza(40)
		"suelo", "bruces":
			for m in _todos:
				m._cae_hacia = -1.0 if que == "suelo" else 1.0
				m._caido_t = 0.0
				for k in 45:
					m._va_al_suelo(1.0 / 60.0)
				m._modelo.rotation.x = m.vuelco
			await _avanza(6)


func _endereza() -> void:
	for m in _todos:
		m._caido_t = -1.0
		m.vuelco = 0.0
		m._modelo.rotation.x = 0.0
		m._modelo.position.y = 0.0
		m.en_aire(false)


# ---------------------------------------------------------------- la piel, puesta

## Los vertices donde los deja el esqueleto ahora mismo, en ejes del personaje
func _puesta(malla: MeshInstance3D, esq: Skeleton3D) -> PackedVector3Array:
	var a := malla.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var b: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var de: Array[Transform3D] = []
	for i in malla.skin.get_bind_count():
		de.append(esq.get_bone_global_pose(esq.find_bone(malla.skin.get_bind_name(i))) * malla.skin.get_bind_pose(i))
	var n := b.size() / v.size()
	var r := PackedVector3Array()
	r.resize(v.size())
	for i in v.size():
		var p := Vector3.ZERO
		for k in n:
			if w[i * n + k] > 0.0:
				p += (de[b[i * n + k]] * v[i]) * w[i * n + k]
		r[i] = p
	return r


## Lo que mas se estira una arista de mas de un centimetro: [lo peor, lo de la peor de cada mil, donde]
func _estira(malla: MeshInstance3D, p: PackedVector3Array) -> Array:
	var a := malla.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var todas := PackedFloat32Array()
	var peor := 0.0
	var donde := Vector3.ZERO
	for i in range(0, t.size(), 3):
		for k in 3:
			var x := t[i + k]
			var y := t[i + (k + 1) % 3]
			var antes := v[x].distance_to(v[y])
			if antes < 0.01:
				continue
			var s := p[x].distance_to(p[y]) / antes
			todas.append(s)
			if s > peor:
				peor = s
				donde = (v[x] + v[y]) * 0.5
	todas.sort()
	return [peor, todas[int(todas.size() * 0.999)], donde]


# ---------------------------------------------------------------- las cuentas

func _cuentas() -> void:
	var p := Uniforme.pintura()
	var antes := Uniforme.viste(p)
	var suya := antes.find_children("Sombra", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_comprueba("sin decirle de quien, el marine de siempre", suya.mesh.resource_path.begins_with("res://personaje/marine.glb") and (p.get_shader_parameter("textura") as Texture2D).resource_path == "res://personaje/marine.png" and p.get_shader_parameter("color_zona") == null)
	antes.free()
	var de_marine := _todos[0]._piel
	for m in _todos:
		var malla := m.malla()
		var mallas := m._modelo.find_children("*", "MeshInstance3D", true, false).filter(func(x: Node) -> bool: return not x.get_parent() is BoneAttachment3D and not x.get_parent().get_parent() is BoneAttachment3D)
		_comprueba("%s: una sola malla, con el nombre que buscan las habilidades" % m.de, malla != null and mallas.size() == 1 and malla.mesh.get_surface_count() == 1)
		var faltan := range(malla.skin.get_bind_count()).filter(func(i: int) -> bool: return m.esqueleto().find_bone(malla.skin.get_bind_name(i)) < 0)
		_comprueba("%s: sus %d huesos estan en el esqueleto" % [m.de, malla.skin.get_bind_count()], faltan.is_empty())
		var tri: int = (malla.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		_comprueba("%s: %d triangulos" % [m.de, tri], tri > 1000 and tri <= _tope(TRIANGULOS, m.de))
		_comprueba("%s: los mismos dos sombreadores que un marine, y ninguno mas" % m.de, m._piel.shader == de_marine.shader and (m._piel.next_pass as ShaderMaterial).shader == (de_marine.next_pass as ShaderMaterial).shader and m._piel.next_pass.next_pass == null)
		var tex: Texture2D = m._piel.get_shader_parameter("textura")
		_comprueba("%s: una textura de %d" % [m.de, tex.get_width()], maxi(tex.get_width(), tex.get_height()) <= 1024)
		for r: String in [tex.resource_path, malla.mesh.resource_path.get_slice("::", 0)]:
			var pesa := FileAccess.get_file_as_bytes(r).size()
			if pesa > 0:      # en el juego exportado no va el original
				_comprueba("%s pesa %d KB" % [r.get_file(), pesa / 1000], pesa <= (230_000 if m.de.begins_with("pirata") and r.get_extension() == "glb" else PESO[r.get_extension()]))


func _pieles() -> void:
	var marca := {}
	for que: String in ["quieto", "corre", "corre2", "tajo", "tajo_2", "tajo2", "estocada", "fusil", "cruz", "invoca", "suelo"]:
		await _postura(que)
		for m in _todos:
			if que != "quieto" and m.de in VECINOS or not m.de in SUYAS.get(que, [m.de]):      # no pelean: lo suyo, en _tomas
				continue
			var p := _puesta(m.malla(), m.esqueleto())
			if que == "quieto":
				var lo := INF
				var hi := -INF
				for q in p:
					lo = minf(lo, q.y)
					hi = maxf(hi, q.y)
				_comprueba("%s: de pie mide %.2f m y pisa el suelo (a %.0f mm)" % [m.de, hi - lo, lo * 1000.0], hi - lo > _tope(ALTO, m.de).x and hi - lo < _tope(ALTO, m.de).y and absf(lo) < 0.035)
			var e := _estira(m.malla(), p)
			if m.de == "marine":
				marca[que] = e[1]
			_comprueba("%s, %s: la piel se estira %.2f veces donde peor (%.2f la de cada mil) en %s" % [m.de, que, e[0], e[1], e[2].snapped(Vector3.ONE * 0.01)], e[1] <= maxf(marca[que], 1.5) * SE_ESTIRA)
		_endereza()


## Un modelo suelto, como los que pone Vecino, parado en un momento de una toma
func _suelto(de: String, donde: Vector3) -> Node3D:
	var v := Uniforme.viste(Uniforme.pintura(de), de)
	v.position = donde
	juego.add_child(v)
	return v


func _para(v: Node3D, toma: String, por: float) -> void:
	var r: AnimationPlayer = v.find_children("*", "AnimationPlayer", true, false)[0]
	r.play(toma)
	r.seek(r.current_animation_length * por, true)
	r.pause()


## Los vecinos, y los duenos que pelean con la fruta, en las tomas que hacen y en cuatro momentos de cada una, contra un marine en la misma
func _tomas() -> void:
	var quienes := ["marine", "vecina_1", "vecino_1", "sereno", "sastra"]
	var v := quienes.map(func(de: String) -> Node3D: return _suelto(de, Vector3(0, 0, -60)))
	for toma: String in TOMAS:
		var peor := quienes.map(func(_de: String) -> Array: return [0.0, 0.0, Vector3.ZERO])
		for por: float in [0.0, 0.25, 0.5, 0.75]:
			for i in quienes.size():
				_para(v[i], toma, por)
				await get_tree().process_frame
				var esq: Skeleton3D = v[i].find_children("*", "Skeleton3D", true, false)[0]
				var malla: MeshInstance3D = esq.get_node("Sombra")
				var e := _estira(malla, _puesta(malla, esq))
				if e[1] > peor[i][1]:
					peor[i] = e
		for i in range(1, quienes.size()):
			var e: Array = peor[i]
			_comprueba("%s, %s: la piel se estira %.2f veces donde peor (%.2f la de cada mil, y %.2f la de un marine) en %s" % [quienes[i], toma, e[0], e[1], peor[0][1], e[2].snapped(Vector3.ONE * 0.01)], e[1] <= maxf(peor[0][1], 1.5) * SE_ESTIRA)
	for q: Node3D in v:
		q.free()


## Lo que se cuelga: que exista, que pese poco, que su hueso este y que en cada sitio quepa uno; y que cada vecino de Charlas tenga lo suyo
func _complementos() -> void:
	# a quien viste como otros vecinos hay que colgarle algo que lo distinga; quien tiene cuerpo propio ya se distingue
	var faltan := Charlas.QUIENES.keys().filter(func(q: String) -> bool: return (String(Charlas.QUIENES[q]["ropa"]).begins_with("vecin") and not Uniforme.CADA_UNO.has(q)) or Uniforme.CADA_UNO.get(q, []).any(func(c: String) -> bool: return not Uniforme.COMPLEMENTOS.has(c)))
	_comprueba("los %d vecinos tienen lo suyo %s" % [Charlas.QUIENES.size(), faltan], faltan.is_empty())
	for cual: String in Uniforme.COMPLEMENTOS:
		var de := "vecina_1" if cual in ["agujas", "tubo", "sombrero_espalda"] else ("pirata_1a" if Uniforme.COMPLEMENTOS[cual].size() > 3 else "vecino_1")
		var v := _suelto(de, Vector3(0, 0, -60))
		var esq: Skeleton3D = v.find_children("*", "Skeleton3D", true, false)[0]
		var m := Uniforme.cuelga(v, cual, de, Color.RED)
		var otra := Uniforme.cuelga(v, cual, de, Color.RED)
		var sitio: String = Uniforme.COMPLEMENTOS[cual][1]
		var tri := (otra.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		var caja := esq.get_bone_global_rest(esq.find_bone(Uniforme.COMPLEMENTOS[cual][0])) * otra.transform * otra.mesh.get_aabb()
		_comprueba("%s: %d triangulos, en %s, y uno solo en ese sitio; a %.2f m del suelo" % [cual, tri, Uniforme.COMPLEMENTOS[cual][0], caja.get_center().y], not is_instance_valid(m) and tri <= 300 and esq.find_bone(Uniforme.COMPLEMENTOS[cual][0]) >= 0 and esq.find_children("Lleva_%s*" % sitio, "BoneAttachment3D", false, false).size() == 1 and caja.get_center().y > 0.5 and caja.get_center().y < 1.95)
		v.free()


## Los piratas al azar: con lo suyo puesto, la misma semilla da los mismos y en una pandilla de cinco no hay dos que parezcan el mismo
func _los_piratas() -> void:
	var mal := []
	var bailan := 0
	var peor := 0
	var salen := {}
	var fusiles := 0
	var loros := 0
	for semilla in 80:
		var pandilla := _pandilla(semilla, 8)
		if pandilla != _pandilla(semilla, 8):
			bailan += 1
		for i in pandilla.size():
			var p := pandilla[i]
			salen[p.ropa] = salen.get(p.ropa, 0) + 1
			fusiles += int(p.arma == "fusil")
			loros += int("loro" in p.lleva)
			if p.arma == "fusil" and (p.ropa in SIN_FUSIL or "loro" in p.lleva):
				mal.append(p)
			var sitios: Array = p.lleva.map(func(c: String) -> String: return Uniforme.COMPLEMENTOS[c][1])
			if not Uniforme.ROPA.has(p.ropa) or sitios.any(func(q: String) -> bool: return sitios.count(q) > 1):
				mal.append(p)
			for j in range(maxi(0, i - 4), i):
				peor = maxi(peor, Uniforme.se_parecen(p, pandilla[j]))
	_comprueba("piratas al azar: nadie lleva dos cosas en el mismo sitio, ni el grande fusil, ni loro el que apunta %s" % [mal.slice(0, 2)], mal.is_empty())
	_comprueba("cuatro de cada diez, con fusil (%d de 640); y algun loro (%d)" % [fusiles, loros], absi(fusiles - 256) < 50 and loros > 20 and loros < 110)
	_comprueba("la misma semilla da siempre los mismos", bailan == 0)
	_comprueba("en cinco seguidos no hay dos que parezcan el mismo (como mucho, %d de 9)" % peor, peor <= (4 if Uniforme.PIRATAS.size() > 5 else 7))
	_comprueba("salen todos: %s" % [salen], salen.size() == Uniforme.PIRATAS.size())
	for con: String in ["fusil", "sable"]:      # donde llevan todos lo mismo
		var bien := true
		peor = 0
		for semilla in 40:
			var pandilla := _pandilla(semilla, 8, con)
			for i in pandilla.size():
				bien = bien and pandilla[i].arma == con and not (con == "fusil" and (pandilla[i].ropa in SIN_FUSIL or "loro" in pandilla[i].lleva))
				for j in range(maxi(0, i - 4), i):
					peor = maxi(peor, Uniforme.se_parecen(pandilla[i], pandilla[j]))
		_comprueba("todos con %s, quien puede llevarlo, y sin dos que parezcan el mismo (como mucho, %d de 9)" % [con, peor], bien and peor <= 4)
	for d in _pandilla(3, 6):
		var piel := Uniforme.pintura(d.ropa)
		var v := Uniforme.viste(piel, d.ropa)
		add_child(v)
		for c: String in d.lleva:
			Uniforme.cuelga(v, c, d.ropa, d.tinte)
		_comprueba("%s con %s" % [d.ropa, d.lleva], v.find_children("Lleva_*", "BoneAttachment3D", true, false).size() == d.lleva.size())
		v.free()


func _pandilla(semilla: int, cuantos: int, con := "") -> Array[Dictionary]:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	var o: Array[Dictionary] = []
	for k in cuantos:
		o.append(Uniforme.pirata_al_azar(r, con))
	return o


## Cinco al azar, posando juntos alrededor de `centro` y mirando a `giro` (grados), cada uno a la altura del suelo que pise
func _posan(semilla: int, centro := Vector3.ZERO, giro := 0.0, en_guardia := true) -> Array[Maniqui]:
	var fila: Array[Maniqui] = []
	var k := 0
	for d in _pandilla(semilla, 5):
		var p := centro + Basis(Vector3.UP, deg_to_rad(giro)) * Vector3([-1.5, -0.72, 0.0, 0.78, 1.55][k], 0, [-0.5, 0.35, -0.7, 0.30, -0.45][k])
		var rayo := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 12.0, p + Vector3.DOWN * 6.0)
		var da := get_viewport().world_3d.direct_space_state.intersect_ray(rayo)
		if not da.is_empty():
			p.y = da.position.y
		var m := _pon(d.ropa, p)
		m._piel.set_shader_parameter("color_zona", d.tinte)
		for c: String in d.lleva:
			Uniforme.cuelga(m._modelo, c, d.ropa, d.tinte)
		m.rotation.y = deg_to_rad(giro) + [0.25, 0.10, 0.0, -0.12, -0.28][k]
		m.set_physics_process(false)
		m.arsenal.empunna(Arsenal.FUSIL if d.arma == "fusil" else Arsenal.SABLE)
		if en_guardia and d.arma == "sable" and k % 2 == 0:
			m.postura(true, 0.0, "sable/sable_guardia")
		fila.append(m)
		k += 1
	for i in 60:
		for m in fila:
			m._anima(1.0 / 60.0)
		await get_tree().process_frame
	return fila


## QUE=muelle: los cinco en Albada. SITIOS=x,z,giro;x,z,giro: donde
func _retrata_muelle() -> void:
	for m in _todos:
		m.visible = false
	juego.pon_villa()
	await _espera(30)
	var semillas := (OS.get_environment("SEMILLAS") if OS.has_environment("SEMILLAS") else "1").split(",")
	var n := 0
	for sitio: String in (OS.get_environment("SITIOS") if OS.has_environment("SITIOS") else "-61,-7.4,90").split(";"):
		var q := sitio.split_floats(",")
		var fila := await _posan(int(semillas[n % semillas.size()]), Vector3(q[0], 0.0, q[1]), q[2], false)
		var alto := fila[2].global_position.y
		_mira(Vector3(q[0], alto + 0.95, q[1]), q[2], 2.2, 4.3, 0.16)
		await _foto("muelle_%d" % n)
		_mira(Vector3(q[0], alto + 1.05, q[1]), q[2] + 14.0, 2.6, 5.6, 0.10)
		await _foto("muelle_%d_ancha" % n)
		for m in fila:
			juego.bots.erase(m)
			m.queue_free()
		n += 1


## QUE=pandilla: cinco al azar juntos, con el sable o el fusil en la mano; SEMILLAS=1,2,3
func _retrata_pandilla() -> void:
	for m in _todos:
		m.visible = false
	for semilla: String in (OS.get_environment("SEMILLAS") if OS.has_environment("SEMILLAS") else "1,2,3").split(","):
		var fila := await _posan(int(semilla))
		for v: Array in [["frente", 0.0], ["sesgo", 32.0], ["espalda", 180.0]]:
			_mira(Vector3(0, 0.95, 0), v[1], 2.2, 4.3, 0.35)
			await _foto("pandilla_%s_%s" % [semilla, v[0]])
		for m in fila:
			juego.bots.erase(m)
			m.queue_free()


## VUELCA=<fichero.json>: deja ahi los huesos y las dos armas en cada postura con el arma en la mano, para medir y retratar fuera del motor
func _vuelca() -> void:
	var m: Maniqui = _todos.filter(func(x: Maniqui) -> bool: return x.de == "marine")[0]
	var e := m.esqueleto()
	var doce := func(t: Transform3D) -> Array:
		return [t.basis.x.x, t.basis.x.y, t.basis.x.z, t.basis.y.x, t.basis.y.y, t.basis.y.z, t.basis.z.x, t.basis.z.y, t.basis.z.z, t.origin.x, t.origin.y, t.origin.z]
	var o := {"mallas": {}, "tomas": []}
	for arma: MeshInstance3D in [m.arsenal.fusil, m.arsenal.sable]:
		var a := arma.mesh.surface_get_arrays(0)
		o.mallas[String(arma.name)] = {"v": Array(a[Mesh.ARRAY_VERTEX]).map(func(p: Vector3) -> Array: return [p.x, p.y, p.z]), "n": Array(a[Mesh.ARRAY_NORMAL]).map(func(p: Vector3) -> Array: return [p.x, p.y, p.z]),
			"uv": Array(a[Mesh.ARRAY_TEX_UV]).map(func(p: Vector2) -> Array: return [p.x, p.y]), "f": Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] != null else []}
	o["colores"] = Armeria.COLORES.values().map(func(q: Variant) -> Array: return [q.r, q.g, q.b] if q is Color else [0.5, 0.5, 0.5])
	var guarda := func(nombre: String, arma: MeshInstance3D) -> void:
		var h := {}
		for i in e.get_bone_count():
			h[e.get_bone_name(i)] = doce.call(e.get_bone_global_pose(i))
		o.tomas.append({"toma": nombre, "arma": String(arma.name), "huesos": h, "sitio": doce.call(e.global_transform.affine_inverse() * arma.global_transform)})
	var avanza := func(n: int) -> void:
		for k in n:
			m._anima(1.0 / 60.0)
			await get_tree().process_frame
	for par: Array in [[Arsenal.FUSIL, m.arsenal.fusil], [Arsenal.SABLE, m.arsenal.sable]]:
		m.arsenal.empunna(par[0])
		m.rapidez = 0.0
		m.encarado = false
		await avanza.call(40)
		for k in 6:
			await avanza.call(20)
			guarda.call("quieto", par[1])
		for r: Array in [["anda", 1.6], ["corre", Jugador.CORRE]]:
			m.rapidez = r[1]
			await avanza.call(50)
			for k in 12:
				await avanza.call(4)
				guarda.call(r[0], par[1])
		m.rapidez = 0.0
		await avanza.call(50)
		if par[0] == Arsenal.FUSIL:
			m.encarado = true
			await avanza.call(30)
			guarda.call("apunta", par[1])
			for g: Array in [["fusil_dispara", 8, 3], ["fusil_cerrojo", 20, 4]]:
				m.gesto(g[0])
				for k: int in g[1]:
					await avanza.call(g[2])
					guarda.call(g[0], par[1])
			m.encarado = false
			await avanza.call(40)
			for g: Array in [["fusil_culatazo", 14, 3], ["fusil_encaja", 7, 3]]:
				m.gesto(g[0])
				for k: int in g[1]:
					await avanza.call(g[2])
					guarda.call(g[0], par[1])
				await avanza.call(40)
		else:
			m.postura(true, 0.0, "sable/sable_guardia")
			await avanza.call(40)
			for k in 6:
				await avanza.call(12)
				guarda.call("guardia", par[1])
			m.postura(false)
			await avanza.call(40)
			for g: String in ["tajo1", "tajo2", "tajo3", "carga"]:
				m.gesto(g)
				for k in 16:
					await avanza.call(3)
					guarda.call(g, par[1])
				await avanza.call(60)
	var f := FileAccess.open(OS.get_environment("VUELCA"), FileAccess.WRITE)
	f.store_string(JSON.stringify(o))
	f.close()
	print("VOLCADAS %d posturas" % o.tomas.size())


## QUE=retratos: los seis, de uno en uno y grandes, sobre una tarima y con el fondo liso; de cuerpo entero y de medio
const RETRATOS := {      ## [tinte, lo que lleva, arma, postura, giro]
	"pirata_1a": [0, ["tricornio"], "sable", "quieto", 24.0], "pirata_1b": [4, ["panuelo"], "fusil", "quieto", -28.0],
	"pirata_2a": [6, ["parche", "loro"], "sable", "quieto", 22.0], "pirata_2b": [1, ["gorro", "pipa"], "sable", "quieto", -24.0],
	"pirata_3a": [6, ["panuelo"], "sable", "quieto", 26.0], "pirata_3b": [3, ["tricornio"], "fusil", "quieto", -26.0],
}
func _retrata_piratas() -> void:
	for m in _todos:
		m.visible = false
	var antes: Color = juego.ambiente.background_color
	juego.ambiente.background_mode = Environment.BG_COLOR
	juego.ambiente.background_color = Color(0.94, 0.90, 0.82)
	juego._plano.visible = false
	var tarima := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.72
	disco.bottom_radius = 0.76
	disco.height = 0.09
	disco.radial_segments = 40
	tarima.mesh = disco
	tarima.material_override = Aspecto.liso(Color(0.58, 0.40, 0.27), 0.004)
	tarima.position.y = -0.045
	juego.add_child(tarima)
	for de: String in RETRATOS:
		if OS.get_environment("DE") != "" and not de in OS.get_environment("DE").split(","):
			continue
		var r: Array = RETRATOS[de]
		var tinte: Color = Uniforme.TRAPOS[r[0]]
		var m := _pon(de, Vector3.ZERO)
		m._piel.set_shader_parameter("color_zona", tinte)
		for c: String in r[1]:
			Uniforme.cuelga(m._modelo, c, de, tinte)
		m.set_physics_process(false)
		m.rotation.y = 0.0
		m.arsenal.empunna(Arsenal.FUSIL if r[2] == "fusil" else Arsenal.SABLE)
		m.postura(r[3] == "guardia", 0.0, "sable/sable_guardia")
		for i in 60:
			m._anima(1.0 / 60.0)
			await get_tree().process_frame
		_mira(Vector3(0, 0.93, 0), r[4], 2.25, 1.55, 0.10)
		await _foto("retrato_" + de)
		_mira(m.esqueleto().global_transform * m.esqueleto().get_bone_global_pose(m.esqueleto().find_bone("Head")).origin + Vector3(0, 0.0, 0), r[4], 0.92, 0.70, 0.06)
		await _foto("busto_" + de)
		juego.bots.erase(m)
		m.queue_free()
	tarima.queue_free()
	juego._plano.visible = true
	juego.ambiente.background_mode = Environment.BG_SKY
	juego.ambiente.background_color = antes


# ---------------------------------------------------------------- las fotos

func _vertical() -> bool:
	return get_window().size.y > get_window().size.x


## Encuadra `alto` metros de arriba abajo, o los que hagan falta para que quepan `ancho` de lado a lado. sube: cuanto mira desde arriba
func _mira(c: Vector3, azimut: float, alto: float, ancho := 0.0, sube := 0.10, campo := 30.0) -> void:
	var t := get_window().size
	alto = maxf(alto, ancho * t.y / t.x)
	_cam.fov = campo
	var r := alto * 0.5 / tan(deg_to_rad(campo * 0.5))
	var a := deg_to_rad(azimut)
	_cam.global_position = c + Vector3(sin(a) * r, r * sube, cos(a) * r)
	_cam.look_at(c)
	_cam.current = true


func _solo(cual: Maniqui) -> void:
	for m in _todos:
		m.visible = cual == null or m == cual


## Dibujos y triangulos de lo que se ve ahora
func _gasto() -> Vector2i:
	RenderingServer.render_loop_enabled = true
	for k in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var v := get_viewport()
	var g := Vector2i(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME), v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE, Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
	RenderingServer.render_loop_enabled = false
	return g


func _gastos() -> void:
	for m in _todos:
		m.arsenal.empunna(Arsenal.NADA)
		m.visible = false
	var de_uno := 0      ## los dibujos de un marine: dos, y otros dos si el sol da sombra
	for m in _todos:
		_mira(m.position + Vector3(0, 0.95, 0), 12, 2.4, 1.6)
		var sin_nadie := await _gasto()
		m.visible = true
		var g := await _gasto() - sin_nadie
		m.visible = false
		var tri: int = (m.malla().mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		var piezas := 1
		for cual: String in Uniforme.LLEVA.get(m.de, []):
			tri += (m._modelo.find_child(cual, true, false) as MeshInstance3D).mesh.surface_get_array_index_len(0) / 3
			piezas += 1
		_comprueba("%s: %d dibujos y %d triangulos en pantalla" % [m.de, g.x, g.y], g.x == (de_uno if de_uno > 0 else clampi(g.x, 2, 4)) * piezas and g.y == tri * 2)
		if de_uno == 0:
			de_uno = g.x
	_solo(null)


## Los seis como salen en las islas (Vecino): con la pura toma, sin armas. De tres en tres en cada una, y cada uno a 2, a 6 y a 20 metros con el campo de vision del juego
func _los_vecinos() -> void:
	_solo(_todos[0])
	_todos[0].visible = false
	var fila: Array[Node3D] = []
	for i in VECINOS.size():
		fila.append(_suelto(VECINOS[i], Vector3((i % 3 - 1) * 1.1 + (30.0 if i > 2 else 0.0), 0, -30)))
	for toma: String in TOMAS:
		for v in fila:
			_para(v, toma, TOMAS[toma])
		for g in 2:
			for lado: Array in [["frente", 20.0], ["espalda", 200.0]]:
				_mira(Vector3(30.0 * g, 0.95, -30), lado[1], 2.3, 3.7)
				await _foto("vecinos_%s_%s_%s" % [toma, "ellas" if g == 0 else "ellos", lado[0]])
	for v in fila:
		_para(v, "idle", 0.3)
	var campo := 66.0 if _vertical() else 52.0
	for i in fila.size():
		for q in fila:
			q.visible = q == fila[i]
		for lejos: float in [2.0, 6.0, 20.0]:
			_mira(fila[i].position + Vector3(0, 1.25, 0), 14.0, 2.0 * lejos * tan(deg_to_rad(campo * 0.5)), 0.0, 0.12, campo)
			await _foto("vecino_a_%02d_m_%s" % [int(lejos), VECINOS[i]])
	for v in fila:
		v.queue_free()
	# los once de Charlas, cada uno con lo suyo
	fila.clear()
	for quien: String in Charlas.QUIENES:
		var d: Dictionary = Charlas.QUIENES[quien]
		var piel := Uniforme.pintura(d["ropa"])
		piel.set_shader_parameter("color_zona", d["tinte"])
		var v := Uniforme.viste(piel, d["ropa"])
		Uniforme.complementa(v, quien, d["ropa"], d["tinte"])
		var i := fila.size()
		v.position = Vector3((i % 3 - 1) * 1.15 + 30.0 * (i / 3), 0, -30)
		juego.add_child(v)
		fila.append(v)
	for toma: String in ["idle", "alza", "walk", "agacha"]:
		for v in fila:
			_para(v, toma, TOMAS[toma])
		for g in (fila.size() + 2) / 3:
			for lado: Array in [["frente", 20.0], ["espalda", 200.0]]:
				_mira(Vector3(30.0 * g, 0.95, -30), lado[1], 2.3, 3.9)
				await _foto("once_%s_%d_%s" % [toma, g, lado[0]])
	for v in fila:
		v.queue_free()


func _corre() -> void:
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	await _espera(5)
	juego.jugador.global_position = Vector3(0, 0, 60)
	for de: String in PELEAN:
		_todos.append(_pon(de, Vector3((_todos.size() - (PELEAN.size() - 1) * 0.5) * SEPARA, 0, 0)))
	for i in VECINOS.size():
		_todos.append(_pon(VECINOS[i], Vector3((i + PELEAN.size() * 0.5 + 0.5) * SEPARA, 0, 0)))
	await _espera(60)
	for m in _todos:
		m.set_physics_process(false)
		m.rotation.y = 0.0
	if OS.has_environment("VUELCA"):
		await _vuelca()
		return
	_cuentas()
	_complementos()
	_los_piratas()
	await _pieles()
	await _tomas()
	if DisplayServer.get_name() == "headless":
		return
	_cam = Camera3D.new()
	_cam.position = Vector3(0, 2, 30)
	juego.add_child(_cam)
	juego.camara.set_process(false)
	juego.entrada.get_parent().visible = false
	await _espera(10)
	await _gastos()
	var que := OS.get_environment("QUE").split(",", false)
	var de := OS.get_environment("DE")
	if "pandilla" in que:
		await _retrata_pandilla()
	if "retratos" in que:
		await _retrata_piratas()
	if "muelle" in que:
		await _retrata_muelle()
		return
	var c := Vector3(0, 0.98, 0)
	var ancho := SEPARA * (PELEAN.size() - 1) + 1.3
	if que.is_empty() or "juntos" in que:
		for m in _todos:
			m.visible = m.de in PELEAN
		for par: Array in [["quietos", "quieto"], ["corren", "corre"], ["tajo", "tajo"], ["fusil", "fusil"], ["suelo", "suelo"], ["bruces", "bruces"]]:
			await _postura(par[1])
			var en_suelo: bool = par[1] in ["suelo", "bruces"]
			for v: Array in ([["frente", 15.0], ["espalda", 195.0]] if par[1] != "quieto" else [["frente", 0.0], ["espalda", 180.0], ["sesgo", 40.0], ["lado", 90.0]]):
				var cabe := 1.2 if v[0] == "lado" else ancho * (1.0 if v[1] in [0.0, 180.0] else (1.65 if v[0] == "sesgo" or en_suelo else 1.3))      # de lado, el mas cercano se sale antes
				_mira(Vector3(0, 0.3 if en_suelo else 0.98, 0), v[1], 2.3, cabe, 0.75 if en_suelo else 0.10, 40.0)
				await _foto("juntos_%s_%s" % [par[0], v[0]])
			_endereza()
	if que.is_empty() or "vecinos" in que:
		await _los_vecinos()
	for m in _todos:
		if de != "" and not m.de in de.split(","):
			continue
		_solo(m)
		var p := m.position
		if que.is_empty() or "solos" in que:
			for par: String in ["quieto", "corre", "tajo", "fusil"]:
				if par in ["tajo", "fusil"] and not _armado(m, par):
					continue
				await _postura(par)
				for v: Array in [["a", 0.0], ["b", 90.0], ["c", 180.0], ["d", 270.0]]:
					_mira(p + Vector3(0, 0.98, 0), v[1] + (25.0 if par != "quieto" else 0.0), 2.25, 1.5)
					await _foto("%s_%s_%s" % [m.de, par, v[0]])
			await _postura("suelo")
			for v: Array in [["a", 60.0], ["b", 150.0]]:
				_mira(p + Vector3(0, 0.2, 0), v[1], 2.2, 2.2, 0.8)
				await _foto("%s_suelo_%s" % [m.de, v[0]])
			_endereza()
		if "vuelta" in que:
			await _postura("quieto")
			for k in 8:
				_mira(p + Vector3(0, 1.0, 0), k * 45.0, 2.25, 1.3)
				await _foto("%s_vuelta_%03d" % [m.de, k * 45])
		if "gestos" in que:
			var cuales := ["corre", "corre2", "tajo", "tajo2", "invoca", "suelo", "bruces"]
			if m.de in SIN_FUSIL:
				cuales = ["corre", "corre2", "guardia", "tajo", "tajo_2", "tajo2", "estocada", "cruz", "invoca", "suelo", "bruces"]
			elif m.de in DUENAS:
				cuales = ["corre", "corre2", "tajo", "invoca", "agacha", "suelo", "bruces"]
			if m.de in RETRATA:
				cuales.assign(RETRATA[m.de])
			for par: String in cuales:
				await _postura(par)
				var tumbada := par in ["suelo", "bruces"]
				for v: Array in [["a", 30.0], ["b", 100.0], ["c", 205.0]]:
					_mira(p + Vector3(0, 0.25 if tumbada else 1.0, 0), v[1], 2.5, 2.3 if tumbada else 1.7, 0.6 if tumbada else 0.10)
					await _foto("%s_%s_%s" % [m.de, par, v[0]])
				_endereza()
		if que.is_empty() or "cerca" in que:
			await _postura("quieto")
			for v: Array in [["cara", 1.66, 8.0, 0.72, 0.03], ["perfil", 1.66, 80.0, 0.72, 0.03], ["nuca", 1.60, 165.0, 0.80, 0.20], ["pecho", 1.28, 20.0, 0.80, 0.05], ["espalda", 1.25, 200.0, 0.85, 0.10], ["cintura", 0.95, 60.0, 0.75, 0.05], ["botas", 0.32, 30.0, 0.75, 0.15]]:
				_mira(p + Vector3(0, v[1], 0), v[2], v[3], 0.62, v[4])
				await _foto("%s_cerca_%s" % [m.de, v[0]])
		if "metros" in que or "bronce" in que and m.de == "comandante":
			for par: Array in [["quieto", 14.0], ["guardia", 32.0]]:
				await _postura(par[0])
				for bronce: float in ([0.0, 1.0] if "bronce" in que else [0.0]):
					if "bronce" in que:
						m._piel.set_shader_parameter("bronce", bronce)
					var campo := 66.0 if _vertical() else 52.0
					for lejos: float in [2.0, 6.0, 20.0]:
						_mira(p + Vector3(0, 1.25, 0), par[1], 2.0 * lejos * tan(deg_to_rad(campo * 0.5)), 0.0, 0.12, campo)
						await _foto("%s_%s_%s_a_%02d_m" % [m.de, "bronce" if bronce > 0.0 else "normal", par[0], int(lejos)])
					_mira(p + Vector3(0, 1.55, 0), par[1], 1.0, 0.75, 0.05)
					await _foto("%s_%s_%s_busto" % [m.de, "bronce" if bronce > 0.0 else "normal", par[0]])
				if "bronce" in que:
					m._piel.set_shader_parameter("bronce", 0.0)
	for m in _todos:
		m.visible = m.de in PELEAN
	if que.is_empty() or "lejos" in que:      # como los veria quien juega, a 30 metros y con su campo de vision; de dia y de noche
		await _postura("quieto")
		for hora: String in ["dia", "noche"]:
			if hora == "noche":
				for n in juego.get_children():
					if n is MeshInstance3D:
						n.visible = false
				for n: WorldEnvironment in juego.find_children("*", "WorldEnvironment", true, false):
					n.environment.background_mode = Environment.BG_COLOR
					n.environment.background_color = Color(0.07, 0.10, 0.19)
			for v: Array in [["frente", 15.0], ["espalda", 195.0]]:
				_mira(c, v[1], 60.0 * tan(deg_to_rad(33.0 if _vertical() else 26.0)), 0.0, 0.05, 66.0 if _vertical() else 52.0)
				await _foto("lejos_%s_%s" % [hora, v[0]])
