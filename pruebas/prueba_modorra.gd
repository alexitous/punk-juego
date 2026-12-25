extends "res://pruebas/prueba_gente.gd"
## Lo de Modorra que no mira ninguna otra: que en ella no mande nadie, que el toldo caido no tape a quien juega, que el sereno haga su ronda, se le pueda hablar y no
## estorbe, y que el pueblo despierte de un golpe a la campana y se vuelva a dormir solo. PARTES=toldos,ronda,habla,campana

const D := preload("res://islas/modorra/vivo_datos.gd")
const CENTRO := Vector3(0.0, 0.0, -20.0)

var vivo: Node


func _corre() -> void:
	isla = "modorra"
	j = juego.jugador
	v = juego.viaje
	g = juego.gente
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_modorra_%d.json" % OS.get_process_id()
	Partida.borra()
	juego._ayuda.visible = false
	OS.set_environment("VECINOS", "1")
	v.donde = isla
	juego.pon_isla(isla)
	juego.empieza_carrera()
	j.progreso.talentos.pon_nivel(9)
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	j.intocable = true
	await _espera(6)
	vivo = juego.get_node("Vivo")
	_comprueba("en Modorra no manda nadie: ni dueno en su ficha ni pelea", not Islas.ficha(isla).has("dueno") and juego.duelo == null)
	var partes := OS.get_environment("PARTES").split(",", false)
	for par: Array in _partes():
		if partes.is_empty() or par[0] in partes:
			await par[1].call()
	Partida.borra()


func _partes() -> Array:
	return [["toldos", _toldos], ["ronda", _hace_la_ronda], ["habla", _se_le_habla], ["campana", _la_campana]]


## Ahi, mirando hacia `a`, con la camara a la espalda
func _pon(p: Vector3, a: Vector3) -> void:
	j.global_position = juego.escenario.sitio_libre(p, 0.45)
	j.velocity = Vector3.ZERO
	j.rumbo = atan2(a.x - p.x, a.z - p.z)
	j.reset_physics_interpolation()
	juego.camara.guinada = j.rumbo + PI
	juego.camara.coloca()


func _sereno() -> Vecino:
	return g.vecinos.filter(func(q: Vecino) -> bool: return q.quien == "sereno")[0]


## De espaldas a una fachada la camara se mete en la casa y no dibuja hasta la pared: tampoco el toldo caido, que cuelga justo ahi (VUELOS, en datos.gd)
func _toldos() -> void:
	var mal := []
	for i in D.TOLDOS.size():
		var t := D.TOLDOS[i]
		var lona: Transform3D = vivo._e.global_transform * vivo._e.get_bone_global_pose(vivo._h["t0"] + i)
		for lejos: float in [0.9, 1.5, 2.2]:
			for cab: float in [0.0, 0.12, 0.30]:
				var p := Vector3(t[0], 0.0, t[2])
				var fuera := Vector3(sin(t[3]), 0.0, cos(t[3]))
				juego.camara.cabeceo = cab
				_pon(p + fuera * lejos, p + fuera * 20.0)
				var m: Transform3D = juego.camara.lente.global_transform
				var suyo := (m.origin - (j.global_position + Vector3.UP * 1.2)).dot(m.basis.z)
				for k: Vector3 in [Vector3(-0.4, -0.05, 1.15), Vector3(0.4, -0.05, 1.15), Vector3(0.0, -0.29, 1.17), Vector3(0.0, -0.03, 0.6)]:
					var hondo := (m.origin - lona * k).dot(m.basis.z)
					if hondo > juego.camara.lente.near and hondo < suyo:
						mal.append("%d a %.1f m (%.1f): se dibuja a %.2f, y corta en %.2f" % [i, lejos, cab, hondo, juego.camara.lente.near])
						break
	_comprueba("de espaldas a una fachada, ningun toldo caido tapa a quien juega (%d de 45) %s" % [mal.size(), mal.slice(0, 3)], mal.is_empty())


## El sereno da la vuelta a la plaza con su farol, sin meterse en nada, y no estorba a quien juega
func _hace_la_ronda() -> void:
	var s := _sereno()
	_pon(CENTRO, CENTRO + Vector3.BACK)
	var pasa := {}
	var dentro := 0
	var n := 0
	while pasa.size() < s.ronda.size() and n < 60 * 180:
		await get_tree().process_frame
		n += 1
		for i in s.ronda.size():
			if s.global_position.distance_to(s.ronda[i]) < 0.3:
				pasa[i] = true
		if n % 10 == 0 and not juego.escenario.libre(s.global_position, 0.35):
			dentro += 1
	_comprueba("el sereno da la vuelta entera a la plaza en %.0f s (%d sitios de %d), sin meterse en nada (%d) y con su farol" % [n / 60.0, pasa.size(), s.ronda.size(), dentro],
		pasa.size() == s.ronda.size() and dentro == 0 and s._farol.global_position.distance_to(s.global_position + Vector3.UP) < 1.0)
	await _hasta(func() -> bool: return s._anda, 600)
	var va: Vector3 = (s.ronda[s._va] - s.global_position).normalized()
	_pon(s.global_position + va * 5.0, s.global_position)
	var p := j.global_position
	await _espera(480)
	_comprueba("a quien se le pone delante lo espera, a %.1f m, y no lo mueve (%.2f m)" % [g.lejos(s), j.global_position.distance_to(p)], g.lejos(s) > 3.5 and not s._anda and j.global_position.distance_to(p) < 0.02)
	_pon(CENTRO, CENTRO + Vector3.BACK)
	_comprueba("y cuando se aparta, sigue", await _hasta(func() -> bool: return s._anda, 600))


func _se_le_habla() -> void:
	var s := _sereno()
	await _hasta(func() -> bool: return s._anda, 600)
	_ante(s, 2.0)
	await _espera(200)
	var donde := s.global_position
	_comprueba("al lado se para y sale el boton: %s" % g._boton.dice, not s._anda and g._boton.visible and g._boton.dice == "Hablar")
	await _pulsa()
	var fr: Array = g._frases.duplicate()
	_comprueba("se le puede hablar: %s" % [fr], g.con == s and g._cual == 0 and fr.size() > 1 and not fr.any(func(f: String) -> bool: return "pele" in f or "tumb" in f or "mando" in f))
	for i in fr.size() * 2:
		await _pulsa()
	await _espera(10)
	_comprueba("lo cuenta entero, sin irse (%.2f m), y se despide" % s.global_position.distance_to(donde), g._cual < 0 and s.global_position.distance_to(donde) < 0.05
		and j.progreso.oidas.get("sereno", 0) == Charlas.numero("sereno", Charlas.toca("sereno", j.progreso)))


## Cuantas persianas estan echadas y cuantas palomas volando
func _como_esta() -> Array:
	var echadas := 0
	for i in D.PERSIANAS.size():
		echadas += int(vivo._e.get_bone_pose_scale(vivo._h["p0"] + i).y > D.PERSIANAS[i][5] * 0.5)
	var vuelan := 0
	for i in D.PALOMAS.size():
		vuelan += int(vivo._e.get_bone_pose_position(vivo._h["v0"] + i * 3).y > 9.0)
	return [echadas, vuelan]


func _un_golpe() -> int:
	var antes: int = vivo.toques
	j.repertorio.modo = Repertorio.Modo.FISICO
	j.repertorio.lanza(j.repertorio.fisico[0], j)
	await _espera(70)
	return vivo.toques - antes


func _la_campana() -> void:
	var todas := D.PERSIANAS.size()
	var nodos := vivo.find_children("*", "", true, false).size()
	var fuente := Vector3(D.CAMPANA.x, 0.0, D.CAMPANA.z)
	var fuera := Vector3(sin(D.CAMPANA_MIRA), 0.0, cos(D.CAMPANA_MIRA))
	var dormida := [todas, 0]
	_comprueba("dormida: las %d persianas echadas y las palomas posadas %s" % [todas, _como_esta()], not vivo.despierto() and _como_esta() == dormida)
	_pon(CENTRO, CENTRO + Vector3.BACK)
	var al_aire := await _un_golpe()
	_pon(fuente + fuera * 2.1, fuente + fuera * 9.0)
	al_aire += await _un_golpe()
	Destrozos.actual.alcanza.emit(Vector2(fuente.x, fuente.z), Vector2(fuente.x, fuente.z), 1.0, 1)
	_comprueba("ni un golpe al aire, ni de espaldas a la fuente, ni uno que no sea de quien juega la tocan (%d)" % al_aire, vivo.toques == 0 and not vivo.despierto())
	_pon(fuente - fuera * 1.1, fuente)
	var detras := await _un_golpe()
	vivo._queda = 0.0
	await _espera(60 * 16)
	_comprueba("por detras tambien suena (%d)" % detras, detras > 0 and _como_esta() == dormida)
	_pon(fuente + fuera * 2.1, fuente)
	var suena := await _un_golpe()
	await _espera(110)
	var medio := _como_esta()
	_comprueba("un golpe a la fuente toca la campana (%d) y el pueblo despierta, una casa detras de otra: a los 3 s quedan %d echadas" % [suena, medio[0]], suena > 0 and vivo.despierto() and medio[0] > 3 and medio[0] < todas - 3)
	_comprueba("y los vecinos cuentan otra cosa", ["tendero", "sereno"].all(func(q: String) -> bool: return Charlas.toca(q, j.progreso) == 0))
	await _espera(720)
	_comprueba("al rato, ninguna, y las %d palomas arriba %s, sin un nodo mas" % [D.PALOMAS.size(), _como_esta()], _como_esta() == [0, D.PALOMAS.size()] and vivo.find_children("*", "", true, false).size() == nodos)
	vivo._queda = 0.5
	j.de_charla = true
	await _espera(90)
	_comprueba("a media charla no se duerme nadie", vivo.despierto())
	j.de_charla = false
	await _espera(60 * 4)
	var cae := _como_esta()
	_comprueba("y al acabar se van durmiendo: a los 4 s, %d echadas" % cae[0], not vivo.despierto() and cae[0] > 3 and cae[0] < todas)
	vivo.toca()
	await _espera(720)
	_comprueba("a medio dormirse, otro toque los levanta a todos %s" % [_como_esta()], vivo.despierto() and _como_esta() == [0, D.PALOMAS.size()])
	var s := 0
	while vivo.despierto() and s < 60 * 120:
		await get_tree().process_frame
		s += 1
	await _espera(60 * 14)
	_comprueba("solos, se duermen %.0f s despues, y todo queda como estaba %s" % [s / 60.0 + 12.0, _como_esta()], _como_esta() == dormida and Charlas.toca("tendero", j.progreso) == 1)
	vivo.toca()
	await juego.quita_isla()
	juego.pon_isla(isla)
	await _espera(8)
	vivo = juego.get_node("Vivo")
	_comprueba("si se va y vuelve, la encuentra dormida", not vivo.despierto() and _como_esta() == dormida and Charlas.pasa.is_empty())
