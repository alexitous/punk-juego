class_name Muralla
extends Barrera
## Las paredes de la villa, vistas como una barrera mas. No es de nadie: para los ataques de todos.
## Con estar en el grupo basta: cualquier habilidad que pregunte por barreras (Barrera.detiene, o recorriendo Barrera.GRUPO) respeta las casas.
## Solo cuenta el centro del ataque, sea lo ancho que sea: si parase tambien el borde, pegado a una casa se perderian la mitad.

var casa: Escenario


func corta(a: Vector3, b: Vector3, _radio: float) -> Dictionary:
	return casa.corta(a, b, 0.0)


## Un ataque de `de` va de `a` a `b` y ha dado en `c`: rompe lo que pueda y, si le sobra fuerza, sigue. Devuelve lo que lo para de verdad, o {}
func encaja(c: Dictionary, a: Vector3, b: Vector3, de: Luchador, ficha: Choque.Ataque) -> Dictionary:
	if ficha == null:      # quien pregunta sin ficha solo mira si hay algo en medio
		return c
	var hacia := (b - a).normalized()
	for vez in 4:
		var pasa := casa.destrozos.da_en(casa.cual, c, hacia, de, ficha)
		if not pasa:
			return c
		c = casa.corta(a, b, 0.0, true)
		if c.is_empty():
			break
	return c


## Lo mismo para quien busca por su cuenta donde se para (rayos y chorros): lo que hay de `a` a `b` encaja el ataque
func alcanza(a: Vector3, b: Vector3, de: Luchador, ficha: Choque.Ataque) -> void:
	var c := casa.corta(a, b, 0.0, true)
	if not c.is_empty():
		encaja(c, a, b, de, ficha)
