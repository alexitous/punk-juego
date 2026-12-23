class_name Muralla
extends Barrera
## Las paredes de la villa, vistas como una barrera mas. No es de nadie: para los ataques de todos.
## Con estar en el grupo basta: cualquier habilidad que pregunte por barreras (Barrera.detiene, o recorriendo Barrera.GRUPO) respeta las casas.
## Solo cuenta el centro del ataque, sea lo ancho que sea: si parase tambien el borde, pegado a una casa se perderian la mitad.

var casa: Escenario


func corta(a: Vector3, b: Vector3, _radio: float) -> Dictionary:
	return casa.corta(a, b, 0.0)
