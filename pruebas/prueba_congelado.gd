extends "res://pruebas/base_prueba.gd"
## Congelar a alguien en medio de cualquier habilidad, como hace la Pausa del Pendulo: con su tiempo a cero nada puede dividir entre cero.
## Una posicion imposible deja la pantalla en negro. FRUTA=<una> para probar solo esa

const ANTES := [3, 14, 30]      ## cuadros desde que la lanza hasta que lo congelan
const PARADO := [12, 330]       ## cuadros congelado. Mas de cinco segundos: a lo que tenga vida propia le da tiempo a acabarse antes de que el vuelva


func _bien(j: Jugador) -> bool:
	return j.global_position.is_finite() and j.velocity.is_finite() and j.empuje.is_finite() and is_finite(j.rumbo) and juego.camara.lente.global_transform.is_finite()


func _corre() -> void:
	var j: Jugador = juego.jugador
	var b: Botonera = juego.botonera
	var malas := []
	var trabadas := []
	var veces := 0
	await _espera(40)
	for id: String in _frutas():
		for i in 5:
			for caso: Array in ANTES.map(func(a: int) -> Array: return [a, PARADO[0]]) + ANTES.map(func(a: int) -> Array: return [a, PARADO[1]]):
				var antes: int = caso[0]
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
				for k: int in caso[1]:
					await _espera(1)
					bien = bien and _bien(j)
				j.tempo = 1.0
				b._suelta(i)
				for k in 30:
					await _espera(1)
					bien = bien and _bien(j)
				veces += 1
				if not bien:
					malas.append("%s/%s a los %d, %d parado" % [id, j.repertorio.fruta[i].id, antes, caso[1]])
					j.global_position = Vector3.ZERO
					j.velocity = Vector3.ZERO
					j.empuje = Vector3.ZERO
				# y al volver la acaba: no se queda con ella puesta para siempre
				var n := 0
				while j.repertorio.en_marcha() != null and n < 900:
					await _espera(1)
					n += 1
				if n >= 900:
					trabadas.append("%s/%s a los %d, %d parado" % [id, j.repertorio.fruta[i].id, antes, caso[1]])
					j.repertorio.fruta[i].suelta(j)
	_comprueba("%d veces congelado a media habilidad y siempre en un sitio posible %s" % [veces, malas], malas.is_empty() and veces > 0)
	_comprueba("y todas acaban al volver %s" % [trabadas], trabadas.is_empty())
