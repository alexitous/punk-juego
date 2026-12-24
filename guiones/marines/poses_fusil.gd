class_name PosesFusil
extends RefCounted
## Las tomas de los marines con fusil: llevarlo terciado, apuntar, el retroceso, accionar el cerrojo, el culatazo y encajar un golpe.
## No hay animaciones de fusil en la biblioteca del personaje, asi que se calculan: cada una dice donde esta el arma y como se vuelve el pecho en unos pocos
## momentos, y de ahi salen los codos (dos huesos y un sitio donde agarrar). Se hace una vez por partida. Solo mueven de cintura para arriba.
## El fusil cuelga del pecho y su sitio va en la propia toma: asi las dos manos no se despegan de el y la derecha puede soltarlo para el cerrojo.
## Todo en ejes del personaje: +X su izquierda, +Y arriba, +Z al frente. Giros en grados.

const RITMO := 30.0
const NOMBRES := ["porta", "apunta", "dispara", "cerrojo", "culatazo", "encaja"]
const PALMA := Vector3(0.024, 0.100, 0.0)       ## centro de lo que empuna, en ejes de la mano; en la derecha la X va al reves

## t: segundo. pecho, cabeza: giros (de lado, hacia delante, ladeada). sitio, hacia, alto: garganta de la culata, a donde mira la boca y que lado va arriba.
## izq: a cuantos metros de la garganta coge la izquierda. der: 0, la derecha en la garganta; 1, en la palanca del cerrojo. gira, corre: el cerrojo, de 0 a 1
const PORTA := {"pecho": Vector3(-8, 0, 0), "cabeza": Vector3(0, 0, 0), "sitio": Vector3(-0.125, 1.010, 0.250), "hacia": Vector3(0.64, 0.72, 0.20), "alto": Vector3(-0.10, 0.32, -0.94), "izq": 0.300, "der": 0.0, "gira": 0.0, "corre": 0.0}
const APUNTA := {"pecho": Vector3(-42, 3, 0), "cabeza": Vector3(-4, 11, 15), "sitio": Vector3(-0.092, 1.452, 0.268), "hacia": Vector3(0.0, 0.0, 1.0), "alto": Vector3(0, 1, 0), "izq": 0.215, "der": 0.0, "gira": 0.0, "corre": 0.0}
const CARGA := {"pecho": Vector3(-34, 6, 0), "cabeza": Vector3(-12, 20, 8), "sitio": Vector3(-0.110, 1.340, 0.262), "hacia": Vector3(0.16, 0.14, 1.0), "alto": Vector3(-0.10, 1.0, -0.14), "izq": 0.225, "der": 0.0, "gira": 0.0, "corre": 0.0}
const ARMA := {"pecho": Vector3(-40, 4, 0), "cabeza": Vector3(10, 2, 0), "sitio": Vector3(-0.215, 1.090, 0.080), "hacia": Vector3(0.46, 0.60, 0.66), "alto": Vector3(-0.30, 0.76, -0.50), "izq": 0.260, "der": 0.0, "gira": 0.0, "corre": 0.0}
const PEGA := {"pecho": Vector3(36, 10, 0), "cabeza": Vector3(-6, 6, 0), "sitio": Vector3(0.020, 1.330, 0.400), "hacia": Vector3(0.84, 0.24, -0.48), "alto": Vector3(-0.22, 0.97, 0.10), "izq": 0.235, "der": 0.0, "gira": 0.0, "corre": 0.0}

## segundo del disparo en que el casquillo salta, y el del culatazo en que da
const CASQUILLO := 0.40
const DA := 0.27


static func _tomas() -> Dictionary:
	var con := func(base: Dictionary, t: float, cambia := {}) -> Dictionary: return base.merged(cambia, true).merged({"t": t}, true)
	var golpe := {"pecho": PORTA["pecho"] + Vector3(10, -15, 0), "cabeza": Vector3(6, -14, 0), "sitio": PORTA["sitio"] + Vector3(-0.01, 0.045, -0.035)}
	return {
		"porta": [con.call(PORTA, 0.0), con.call(PORTA, 0.1)],
		"apunta": [con.call(APUNTA, 0.0), con.call(APUNTA, 0.1)],
		"dispara": [con.call(APUNTA, 0.0), con.call(APUNTA, 0.045, {"sitio": APUNTA["sitio"] + Vector3(0, 0.012, -0.050), "hacia": Vector3(0, 0.14, 1), "pecho": APUNTA["pecho"] + Vector3(-3, -5, 0), "cabeza": APUNTA["cabeza"] + Vector3(0, -4, 0)}), con.call(APUNTA, 0.30), con.call(APUNTA, 0.34)],
		"cerrojo": [con.call(APUNTA, 0.0), con.call(CARGA, 0.16, {"der": 1.0}), con.call(CARGA, 0.28, {"der": 1.0, "gira": 1.0}), con.call(CARGA, CASQUILLO, {"der": 1.0, "gira": 1.0, "corre": 1.0, "hacia": Vector3(0.16, 0.20, 1.0)}),
			con.call(CARGA, 0.54, {"der": 1.0, "gira": 1.0, "corre": 1.0}), con.call(CARGA, 0.68, {"der": 1.0, "gira": 1.0}), con.call(CARGA, 0.80, {"der": 1.0}), con.call(CARGA, 0.98), con.call(PORTA, 1.25)],
		"culatazo": [con.call(PORTA, 0.0), con.call(ARMA, 0.15), con.call(ARMA, 0.19), con.call(PEGA, DA), con.call(PEGA, 0.38), con.call(PORTA, 0.66)],
		"encaja": [con.call(PORTA, 0.0), con.call(PORTA, 0.07, golpe), con.call(PORTA, 0.36)],
	}


## `toma`: una cualquiera del personaje de pie, de donde salen la cadera, los nombres de las pistas y la postura de partida.
## fusil, cerrojo: caminos de los dos nodos, como los pide una animacion. El fusil es hijo de un nodo que sigue a spine_03
static func biblioteca(esq: Skeleton3D, toma: Animation, fusil: NodePath, cerrojo: NodePath) -> AnimationLibrary:
	var calculo := Calculo.new(esq, toma)
	var b := AnimationLibrary.new()
	var tomas := _tomas()
	for n: String in tomas:
		var claves: Array = tomas[n]
		var a := Animation.new()
		a.length = claves[-1]["t"]
		a.loop_mode = Animation.LOOP_LINEAR if n in ["porta", "apunta"] else Animation.LOOP_NONE
		var pistas := {}
		for h: String in Jugador.ARRIBA:
			pistas[h] = a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(pistas[h], calculo.camino[h])
		for par: Array in [["fusil", fusil], ["cerrojo", cerrojo]]:
			for tipo: int in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
				pistas[par[0] + str(tipo)] = a.add_track(tipo)
				a.track_set_path(pistas[par[0] + str(tipo)], par[1])
		for i in ceili(a.length * RITMO) + 1:
			var t := minf(i / RITMO, a.length)
			var p := calculo.pose(_en(claves, t))
			for h: String in Jugador.ARRIBA:
				a.rotation_track_insert_key(pistas[h], t, p[h])
			for q: String in ["fusil", "cerrojo"]:
				a.position_track_insert_key(pistas[q + str(Animation.TYPE_POSITION_3D)], t, (p[q] as Transform3D).origin)
				a.rotation_track_insert_key(pistas[q + str(Animation.TYPE_ROTATION_3D)], t, (p[q] as Transform3D).basis.get_rotation_quaternion())
		b.add_animation(n, a)
	return b


## Lo que hay entre dos claves, con arranque y frenada suaves
static func _en(claves: Array, t: float) -> Dictionary:
	for i in range(1, claves.size()):
		var b: Dictionary = claves[i]
		if t <= b["t"] or i == claves.size() - 1:
			var a: Dictionary = claves[i - 1]
			var u := smoothstep(0.0, 1.0, clampf((t - a["t"]) / (b["t"] - a["t"]), 0.0, 1.0))
			var r := {}
			for k: String in a:
				r[k] = lerp(a[k], b[k], u)
			return r
	return claves[0]


class Calculo:
	extends RefCounted

	const RECTO := 0.995          ## el codo nunca se estira del todo

	var camino := {}              ## hueso -> camino de su pista de giro
	var _esq: Skeleton3D
	var _respecto := Transform3D()
	var _parte := {}              ## hueso -> su sitio en la postura de partida, en ejes del personaje
	var _padre := {}
	var _reposo := {}
	var _largo := {}

	func _init(esq: Skeleton3D, toma: Animation) -> void:
		_esq = esq
		var n: Node = esq       # del personaje al esqueleto
		while n is Node3D and not n is Luchador:
			_respecto = (n as Node3D).transform * _respecto
			n = n.get_parent()
		var pistas := {}
		for i in toma.get_track_count():
			pistas["%s/%d" % [toma.track_get_path(i).get_concatenated_subnames(), toma.track_get_type(i)]] = i
		for h: String in Jugador.ARRIBA:
			camino[h] = toma.track_get_path(pistas["%s/%d" % [h, Animation.TYPE_ROTATION_3D]])
		for i in esq.get_bone_count():      # los padres van siempre antes
			var h := esq.get_bone_name(i)
			var r := esq.get_bone_rest(i)
			var gira: int = pistas.get("%s/%d" % [h, Animation.TYPE_ROTATION_3D], -1)
			var va: int = pistas.get("%s/%d" % [h, Animation.TYPE_POSITION_3D], -1)
			var suyo := Transform3D(Basis(toma.rotation_track_interpolate(gira, 0.0)) if gira >= 0 else r.basis, toma.position_track_interpolate(va, 0.0) if va >= 0 else r.origin)
			var p := esq.get_bone_parent(i)
			_padre[h] = esq.get_bone_name(p) if p >= 0 else ""
			_reposo[h] = r
			_parte[h] = (_parte[_padre[h]] if p >= 0 else _respecto) * suyo
		for l: String in ["l", "r"]:
			_largo["upperarm_" + l] = (_reposo["lowerarm_" + l] as Transform3D).origin.length()
			_largo["lowerarm_" + l] = (_reposo["hand_" + l] as Transform3D).origin.length()

	static func gira(g: Vector3) -> Basis:
		return Basis(Vector3.UP, deg_to_rad(g.x)) * Basis(Vector3.RIGHT, deg_to_rad(g.y)) * Basis(Vector3.BACK, deg_to_rad(g.z))

	## Los giros de cada hueso, y donde quedan el fusil (respecto al pecho) y su cerrojo (respecto al fusil)
	func pose(k: Dictionary) -> Dictionary:
		var g := _parte.duplicate()
		var pecho := gira(k["pecho"])
		var cabeza := gira(k["cabeza"])
		_pon(g, "spine_02", gira(k["pecho"] * 0.45))
		_pon(g, "spine_03", pecho)
		_pon(g, "neck_01", gira((k["pecho"] as Vector3).lerp(k["cabeza"], 0.55)))
		_pon(g, "Head", cabeza)
		var alza := clampf((k["sitio"] as Vector3).y - 1.05, 0.0, 0.4) * 30.0
		_pon(g, "clavicle_r", pecho * gira(Vector3(12.0, 0.0, -alza)))
		_pon(g, "clavicle_l", pecho * gira(Vector3(-6.0, 0.0, alza)))
		var y := (k["hacia"] as Vector3).normalized()
		var x := y.cross(k["alto"]).normalized()
		var fusil := Transform3D(Basis(x, y, x.cross(y)), k["sitio"])
		var abre: float = k["gira"]
		var corre: float = k["corre"]
		var cerrojo := Transform3D(Basis(Vector3.UP, -Armeria.SUBE * abre), Vector3(0.0, Armeria.CERROJO - Armeria.RECORRIDO * corre, Armeria.ANIMA))
		# la derecha: en la garganta, envolviendola por su lado y algo desde arriba; o en la bola de la palanca
		var der: float = k["der"]
		var en_garganta := _mano(Basis(Vector3.UP, deg_to_rad(42.0)) * Basis(Vector3.RIGHT, Vector3(0, cos(0.66), -sin(0.66)), Vector3(0, sin(0.66), cos(0.66))), Vector3(0.0, -0.004, -0.006), -1.0)
		var bola := cerrojo * Vector3(cos(Armeria.CAE) * Armeria.PALANCA, 0.0, -sin(Armeria.CAE) * Armeria.PALANCA)
		var en_palanca := _mano(Basis(Vector3.UP, deg_to_rad(20.0)) * Basis(Vector3.RIGHT, Vector3(0, cos(0.25), -sin(0.25)), Vector3(0, sin(0.25), cos(0.25))), bola + Vector3(0.006, 0.0, -0.010), -1.0)
		_brazo(g, "r", fusil * en_garganta.interpolate_with(en_palanca, der), pecho * Vector3(-0.85, -0.50, -0.25))
		# la izquierda, por debajo de la madera, con la palma hacia arriba
		_brazo(g, "l", fusil * _mano(Basis(Vector3.UP, deg_to_rad(-34.0)) * Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), Vector3(0.0, k["izq"], 0.0), 1.0), Vector3(0.45, -1.0, 0.05))
		var r := {"fusil": (g["spine_03"] as Transform3D).affine_inverse() * fusil, "cerrojo": cerrojo}
		for h: String in Jugador.ARRIBA:
			r[h] = ((g[_padre[h]] as Transform3D).basis.inverse() * (g[h] as Transform3D).basis).get_rotation_quaternion()
		return r

	## La muneca que deja lo que empuna en ese punto. lado: -1 la derecha, que tiene la palma hacia el otro lado
	func _mano(b: Basis, donde: Vector3, lado: float) -> Transform3D:
		return Transform3D(b, donde - b * Vector3(PALMA.x * lado, PALMA.y, PALMA.z))

	## Un hueso con ese giro sobre su postura de partida, colgado de donde este ya su padre
	func _pon(g: Dictionary, h: String, giro: Basis) -> void:
		g[h] = Transform3D(giro * (_parte[h] as Transform3D).basis, (g[_padre[h]] as Transform3D) * (_reposo[h] as Transform3D).origin)

	func _brazo(g: Dictionary, l: String, mano: Transform3D, polo: Vector3) -> void:
		var hombro: Vector3 = (g["clavicle_" + l] as Transform3D) * (_reposo["upperarm_" + l] as Transform3D).origin
		var a: float = _largo["upperarm_" + l]
		var b: float = _largo["lowerarm_" + l]
		var d := mano.origin - hombro
		var u := d.normalized()
		var lejos := clampf(d.length(), absf(a - b) + 0.02, (a + b) * RECTO)
		var pie := (a * a - b * b + lejos * lejos) / (2.0 * lejos)
		var n := (polo - u * polo.dot(u)).normalized()
		var codo := hombro + u * pie + n * sqrt(maxf(0.0, a * a - pie * pie))
		var muneca := hombro + u * lejos
		var y1 := (codo - hombro).normalized()
		var y2 := (muneca - codo).normalized()
		var x := y1.cross(y2).normalized()      # la bisagra del codo
		g["upperarm_" + l] = Transform3D(Basis(x, y1, x.cross(y1)), hombro)
		# el antebrazo reparte el giro de la mano: si no, la manga se retuerce en la muneca
		var m := mano.basis.x - y2 * mano.basis.x.dot(y2)
		var tuerce := x.signed_angle_to(m.normalized(), y2) if m.length() > 0.05 else 0.0
		var x2 := x.rotated(y2, tuerce * 0.5)
		g["lowerarm_" + l] = Transform3D(Basis(x2, y2, x2.cross(y2)), codo)
		g["hand_" + l] = Transform3D(mano.basis, muneca)
