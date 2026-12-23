class_name ZarzaGesto
extends RefCounted
## Gestos del personaje que empiezan por la mitad o van mas deprisa. Al cortarlos, la toma vuelve a quedar como estaba para las demas frutas.

static var _turno := {}      ## toma -> cuantas veces se ha lanzado


static func lanza(j: Jugador, toma: String, desde := 0.0, ritmo := 1.0) -> void:
	_turno[toma] = int(_turno.get(toma, 0)) + 1
	var a := _nodo(j, toma)
	a.use_custom_timeline = true
	a.stretch_time_scale = true
	a.timeline_length = (j._modelo.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation(toma).length / ritmo
	a.start_offset = desde / ritmo
	j.gesto(toma)


static func deja(j: Jugador, toma: String) -> void:
	j.deja_gesto(toma)
	var turno: int = _turno.get(toma, 0)
	# despues del fundido, que con otra linea de tiempo daria un salto
	j.get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if is_instance_valid(j) and _turno.get(toma, 0) == turno:
			_nodo(j, toma).use_custom_timeline = false)


static func _nodo(j: Jugador, toma: String) -> AnimationNodeAnimation:
	return (j._arbol.tree_root as AnimationNodeBlendTree).get_node(toma) as AnimationNodeAnimation
