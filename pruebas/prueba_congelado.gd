extends "res://pruebas/base_prueba.gd"
## Congelar a alguien en medio de cualquier habilidad, como hace la Pausa del Pendulo: con su tiempo a cero nada puede dividir entre cero.
## Una posicion imposible deja la pantalla en negro. FRUTA=<una> para probar solo esa

const ANTES := [3, 14, 30]      ## cuadros desde que la lanza hasta que lo congelan
const PARADO := 12


func _bien(j: Jugador) -> bool:
	return j.global_position.is_finite() and j.velocity.is_finite() and j.empuje.is_finite() and is_finite(j.rumbo) and juego.camara.lente.global_transform.is_finite()


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var malas := []
	var veces := 0
	await _espera(40)
	for id: String in _frutas():
		for i in 5:
			for antes: int in ANTES:
				for k in 900:
					if j.repertorio.en_marcha() == null:
						break
					await _espera(1)
				await _come("panal" if id != "panal" else "geoda")
				await _come(id)
				j.repertorio.cambia(Repertorio.Modo.FRUTA)
				j.vida = 100.0
				for e: Enemigo in juego.enemigos:
					e.vida = 80.0
				await _espera(2)
				b._pulsa(i)
				await _espera(antes)
				j.tempo = 0.0
				var bien := true
				for k in PARADO:
					await _espera(1)
					bien = bien and _bien(j)
				j.tempo = 1.0
				b._suelta(i)
				for k in 30:
					await _espera(1)
					bien = bien and _bien(j)
				veces += 1
				if not bien:
					malas.append("%s/%s a los %d" % [id, j.repertorio.fruta[i].id, antes])
					j.global_position = Vector3.ZERO
					j.velocity = Vector3.ZERO
					j.empuje = Vector3.ZERO
	_comprueba("%d veces congelado a media habilidad y siempre en un sitio posible %s" % [veces, malas], malas.is_empty() and veces > 0)
