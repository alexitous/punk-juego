extends "res://pruebas/prueba_lamina.gd"
## Lo que anade cada habilidad a lo que ya se dibujaba, en su peor momento. Cuenta las piezas que han aparecido y se ven, con sus copias y su sombra: en seco no dibuja
## nadie, y lo que dice el motor cambia con la distancia al rival. El tope, el de docs/HACER_UNA_FRUTA.md. FRUTA=<fruta> para una sola; DESGLOSA=1 escribe tambien de que son.

const DIBUJOS := 10
const TRIANGULOS := 8000

var _habia := {}
var _de_malla := {}


func _corre() -> void:
	for fruta: String in _frutas():
		await _prepara(fruta)
		if CUANDO.has(_t(0).id):      # las de antes tienen sus propias pruebas
			await _de_una(fruta)


func _de_una(fruta: String) -> void:
	for i in 5:
		var id := _t(i).id
		var peor := [Vector2i.ZERO, "", 0, ""]      # dibujos y triangulos; de que eran los que mas dibujos y los que mas triangulos
		for vez in (5 if id == "frutazo" else 1):
			if id == "frutazo":
				(_t(0) as TecnicaFrutazo).pon(vez)
			await _juega(i, func(k: int, _en: Array) -> void:
				if k == 0:
					_habia.clear()
					for n in juego.find_children("*", "GeometryInstance3D", true, false):
						_habia[n.get_instance_id()] = true
					return
				var g := _cuenta()
				var p: Vector2i = peor[0]
				if g[0] > p.x:
					peor[1] = "paso %d: %s" % [k, g[2]]
				if g[1] > p.y:
					peor[3] = "paso %d: %s" % [k, g[2]]
				peor[0] = Vector2i(maxi(p.x, g[0]), maxi(p.y, g[1])))
			await _hasta(func() -> bool: return j.repertorio.en_marcha() == null, 300)
			await _espera(60)
		var q: Vector2i = peor[0]
		_comprueba("%s, %s: %d dibujos y %d triangulos como mucho" % [fruta, id, q.x, q.y], q.x <= DIBUJOS and q.y <= TRIANGULOS)
		if q.x > DIBUJOS or OS.get_environment("DESGLOSA") != "":
			print("     dibujos, ", peor[1])
		if q.y > TRIANGULOS or OS.get_environment("DESGLOSA") != "":
			print("     triangulos, ", peor[3])
		if id in ["babazo", "reptar", "carrera", "yaviene"]:
			await _espera(600)


## [dibujos, triangulos, de que son]
func _cuenta() -> Array:
	var dibujos := 0
	var triangulos := 0
	var son := {}
	for n: GeometryInstance3D in juego.find_children("*", "GeometryInstance3D", true, false):
		if _habia.has(n.get_instance_id()) or not n.is_visible_in_tree() or n.is_queued_for_deletion():
			continue
		var m: Mesh = null
		var veces := 1
		if n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm := (n as MultiMeshInstance3D).multimesh
			m = mm.mesh
			veces = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		elif n is CPUParticles3D:
			m = (n as CPUParticles3D).mesh
			veces = (n as CPUParticles3D).amount
		if m == null or veces == 0:
			continue
		var sombra := 2 if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 1
		var t := _triangulos(m) * veces * sombra
		dibujos += m.get_surface_count() * sombra
		triangulos += t
		var quien := n
		var nombre := ""
		for paso in 3:      # el primero con clase propia, el o quien lo lleva
			if quien.get_script() != null:
				nombre = (quien.get_script() as Script).get_global_name()
				break
			if not quien.get_parent() is Node3D or quien.get_parent() == juego:
				break
			quien = quien.get_parent() as GeometryInstance3D if quien.get_parent() is GeometryInstance3D else quien
			if quien == n:
				nombre = (n.get_parent().get_script() as Script).get_global_name() if n.get_parent().get_script() != null else ""
				break
		if nombre == "":
			nombre = n.get_class()
		var x: Array = son.get(nombre, [0, 0])
		son[nombre] = [x[0] + m.get_surface_count() * sombra, x[1] + t]
	return [dibujos, triangulos, son]


func _triangulos(m: Mesh) -> int:
	var id := m.get_instance_id()
	if not _de_malla.has(id):
		var t := 0
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var ind: Variant = a[Mesh.ARRAY_INDEX]
			t += ((ind as PackedInt32Array).size() if ind != null and (ind as PackedInt32Array).size() > 0 else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		_de_malla[id] = t
	return _de_malla[id]
