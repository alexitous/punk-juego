extends "res://pruebas/base_prueba.gd"
## Pelea libre mirando los numeros de todo lo que hay en escena: ninguna pieza, hueso o copia puede acabar en un sitio o con una talla imposible.
## Una sola basta para tapar media pantalla. Hay que pasarla tambien a saltos, que es como va el juego en un aparato lento: --fixed-fps 10 y 4.
##   SEGUNDOS=<simulados, 60>  TRIO=<a,b,c>  FRUTA=<la del jugador>

const LEJOS := 400.0        ## metros del centro
const TALLA := 60.0         ## y lo que puede medir de mas una pieza

var _vistas := {}


func _mal(t: Transform3D) -> bool:
	return not t.is_finite() or t.origin.length() > LEJOS or t.basis.x.length() > TALLA or t.basis.y.length() > TALLA or t.basis.z.length() > TALLA


func _apunta(n: Node, que: String) -> void:
	var g: Script = n.get_script()
	var quien := String(n.get_path()).right(110) + (" [" + g.resource_path.get_file() + "]" if g else "")
	var p := n.get_parent()
	while p and p != juego:
		if p.get_script():
			quien += " < " + (p.get_script() as Script).resource_path.get_file()
		p = p.get_parent()
	var k := quien.left(140) + que.left(18)
	if not _vistas.has(k):
		_vistas[k] = true
		if _vistas.size() <= 25:
			print("IMPOSIBLE ", que, " | ", quien)


func _revisa() -> void:
	for n: Node in juego.find_children("*", "Node3D", true, false):
		var d := n as Node3D
		if not d.is_inside_tree() or d.is_queued_for_deletion():
			continue
		if _mal(d.global_transform):
			_apunta(d, "sitio %s" % d.global_transform)
		elif d is VisualInstance3D and _mal(d.get_global_transform_interpolated()):
			_apunta(d, "interpolado %s" % d.get_global_transform_interpolated())
		if d is Skeleton3D:
			var e := d as Skeleton3D
			for i in e.get_bone_count():
				if _mal(e.get_bone_global_pose(i)):
					_apunta(d, "hueso %s %s" % [e.get_bone_name(i), e.get_bone_global_pose(i)])
					break
		elif d is MultiMeshInstance3D and (d as MultiMeshInstance3D).multimesh:
			var m := (d as MultiMeshInstance3D).multimesh
			for i in (m.instance_count if m.visible_instance_count < 0 else m.visible_instance_count):
				if m.transform_format == MultiMesh.TRANSFORM_3D and _mal(m.get_instance_transform(i)):
					_apunta(d, "copia %d de %d %s" % [i, m.instance_count, m.get_instance_transform(i)])
					break
		if d is GeometryInstance3D and (d as GeometryInstance3D).material_override is ShaderMaterial:
			var s := (d as GeometryInstance3D).material_override as ShaderMaterial
			if s.shader:
				for u: Dictionary in s.shader.get_shader_uniform_list():
					var v: Variant = s.get_shader_parameter(u["name"])
					if (v is float and (not is_finite(v) or absf(v) > 1e5)) or (v is Vector3 and (not v.is_finite() or v.length() > 1e5)) or (v is Vector2 and not v.is_finite()):
						_apunta(d, "parametro %s = %s" % [u["name"], v])


func _corre() -> void:
	var segundos := float(OS.get_environment("SEGUNDOS")) if OS.get_environment("SEGUNDOS") != "" else 60.0
	var trio := Array(OS.get_environment("TRIO").split(",", false))
	var j: Jugador = juego.jugador
	for m: Enemigo in juego.enemigos:
		m.queue_free()
	juego.enemigos.clear()
	for i in 3:
		var b: Bot = juego._bot(trio[i] if trio.size() == 3 else "", Vector3(3.0 * (i - 1), 0.0, -6.0))
		b.pelea = true
	if OS.get_environment("FRUTA") != "":
		await _come(OS.get_environment("FRUTA"))
	j.repertorio.cambia(Repertorio.Modo.FRUTA)
	var t := 0.0
	var cuadros := 0
	var toca := 0.0
	var i := 0
	while t < segundos:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		cuadros += 1
		toca -= dt
		j.vida = maxf(j.vida, 40.0)
		for b: Bot in juego.bots:
			if trio.size() == 3 and b.vida < 40.0:
				b.vida = 100.0
			for h in b.repertorio.fruta:
				h.recarga = maxf(0.0, h.recarga - dt)
		if toca <= 0.0:
			toca = 0.7
			juego.botonera._suelta(i % 5)
			i += 1
			juego.botonera._pulsa(i % 5)
		_revisa()
	_comprueba("%d cuadros de pelea a saltos de %.3f s y nada en un sitio imposible (%d piezas)" % [cuadros, get_process_delta_time(), _vistas.size()], _vistas.is_empty())
