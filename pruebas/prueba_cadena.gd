extends "res://pruebas/prueba_viaje.gd"
## La cadena de Fuerte Cerrojo: al llegar cierra el paso; mientras la guarda la comandante no se puede tocar; al bajarla la rueda del cabrestante gira y la cadena se hunde
## en unos cuatro segundos mientras se mira desde el mar; se dice el premio, se abre la carta por La Bisagra, y quien vuelve a la isla la encuentra ya en el fondo.
## Mientras tanto las banderas ondean, y se arrian con ella. Al final, el cofre del huerto.
## Con pantalla deja las fotos del cabrestante, del boton y de la cadena cayendo.

const ISLA := "fuerte_cerrojo"

var l: Llave
var dicho := []


func _corre() -> void:
	j = juego.jugador
	v = juego.viaje
	l = juego.llave
	for e: Enemigo in juego.enemigos:
		e.queue_free()
	juego.enemigos.clear()
	Partida.archivo = "user://prueba_cadena_%d.json" % OS.get_process_id()
	Partida.borra()
	juego._ayuda.visible = false
	v.donde = ISLA
	juego.pon_isla(ISLA)
	juego.empieza_carrera()
	var pr := j.progreso
	pr.guarda = true
	pr.talentos.pon_nivel(20)
	pr.premia.connect(func(que: Array) -> void: dicho.append(que))
	juego.pon_auto()
	juego.listo = true
	juego._empezado = true
	juego.puebla(true)
	await _espera(6)
	var vivo: Node = juego.get_node_or_null("Vivo")
	_comprueba("la isla tiene su vivo.gd y sabe bajar la cadena", vivo != null and vivo.has_method("baja"))
	_comprueba("al llegar, la cadena cierra el paso (%.2f)" % vivo._t, not vivo.bajada and vivo._t == 0.0)
	var quieta := _punta(vivo)
	await _espera(12)
	_comprueba("las banderas ondean (la punta se ha movido %.2f m)" % _punta(vivo).distance_to(quieta), _punta(vivo).distance_to(quieta) > 0.05 and _punta(vivo).length() < 1.0)
	var f := Islas.ficha(ISLA)
	j.intocable = true
	_pon_en(f["cadena"])
	await _espera(6)
	_comprueba("mientras la guardan no hay boton", l.guardada() and not l._boton.visible)
	l.consigue()
	_comprueba("ni se baja por la fuerza", pr.llaves.is_empty() and not vivo.bajada)
	await _foto("1_cabrestante")
	juego.camara.guinada += PI      # y de espaldas, con la camara encima de la rueda: que no tape a quien juega
	juego.camara.coloca()
	await _espera(20)
	await _foto("1_de_espaldas")
	_pon_en(f["cadena"])
	await _espera(6)
	juego.duelo.dueno.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(8)
	_comprueba("con ella en el suelo sale el boton: %s" % l._boton.dice, l._boton.visible and l._boton.dice == "Bajar cadena")
	await _foto("2_boton")
	dicho.clear()
	_toca(0, l._boton.centro(), true)
	await _espera(3)
	_toca(0, l._boton.centro(), false)
	await _espera(4)
	_comprueba("al soltarla se mira y empieza a caer (%.2f)" % vivo._t, vivo.bajada and vivo._t < 0.3 and pr.llaves.is_empty())
	var alto: float = (vivo._huesos.get_bone_global_pose(vivo._mar[9]) as Transform3D).origin.y
	for k in 5:
		await _foto("3_cae_%d" % k)
		await _espera(50)
	_comprueba("a los cuatro segundos esta en el fondo (%.2f; el decimo eslabon, de %.1f a %.1f m)" % [vivo._t, alto, (vivo._huesos.get_bone_global_pose(vivo._mar[9]) as Transform3D).origin.y],
			vivo._t == 1.0 and (vivo._huesos.get_bone_global_pose(vivo._mar[9]) as Transform3D).origin.y < -0.75)
	_comprueba("y las banderas, arriadas contra el mastil (%s)" % _punta(vivo), _punta(vivo).distance_to(-vivo.VIENTO * vivo.TELA + Vector3.DOWN * 2.2) < 0.01)
	var ya := await _hasta(func() -> bool: return pr.llaves.has(ISLA), 200)
	_comprueba("y entonces es suya y se dice: %s" % [dicho], ya and dicho.size() == 1)
	await _espera(30)
	await _foto("4_dicho")
	var abre := await _hasta(func() -> bool: return v.carta != null and v.carta.abierta, 400)
	_comprueba("y se abre la carta por La Bisagra", abre and v.carta._elegida == "bisagra")
	await _espera(10)
	await _foto("5_carta")
	if v.carta != null:
		v.carta.cierra()
	await _espera(4)
	await juego.quita_isla()
	juego.pon_isla(Islas.PRIMERA)
	await _espera(8)
	await juego.quita_isla()
	juego.pon_isla(ISLA)
	await _espera(8)
	var puestas: int = juego.get_children().filter(func(n: Node) -> bool: return n is Escenario).size()
	_comprueba("solo hay una isla puesta (%d)" % puestas, puestas == 1)
	var otra: Node = juego.get_node_or_null("Vivo")
	_comprueba("quien vuelve la encuentra bajada, sin verla caer", otra != null and otra.bajada and otra._t == 1.0 and _punta(otra).y < -2.0)
	_pon_en(f["cadena"])
	await _espera(6)
	_comprueba("y no hay boton que valga", not l._boton.visible)
	# el cofre del huerto: a la vista desde la entrada, y se abre al acercarse
	var c: Vector3 = f["cofre"]
	var frente := Vector3(sin(f["cofre_mira"]), 0.0, cos(f["cofre_mira"]))
	j.global_position = juego.escenario.sitio_libre(c + frente * 3.6, 0.45)
	j.reset_physics_interpolation()
	juego.camara.guinada = atan2(frente.x, frente.z)
	juego.camara.coloca()
	await _espera(12)
	_comprueba("el cofre esta cerrado y se llega a el (%.1f m)" % j.global_position.distance_to(c), not pr.cofres.has(ISLA) and j.global_position.distance_to(c) < 4.2)
	await _foto("6_cofre")
	j.global_position = juego.escenario.sitio_libre(c + frente * 1.3, 0.45)
	j.reset_physics_interpolation()
	await _espera(30)
	_comprueba("y de cerca se abre", pr.cofres.has(ISLA))
	await _foto("7_abierto")
	Partida.borra()


## Cuanto se aparta de su sitio la punta de las banderas del primer juego
func _punta(vivo: Node) -> Vector3:
	return vivo._huesos.get_bone_pose_position(vivo._telas[0][vivo.COLUMNAS - 1])


func _pon_en(p: Vector3) -> void:
	j.global_position = juego.escenario.sitio_libre(p, 0.45)
	j.velocity = Vector3.ZERO
	var d: Vector3 = juego.get_node("Vivo").HACIA
	juego.camara.guinada = atan2(-d.x, -d.z)      # mirando a la torre
	j.reset_physics_interpolation()
	juego.camara.coloca()
