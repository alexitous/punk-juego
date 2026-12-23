extends "res://pruebas/base_prueba.gd"
## La calidad automatica con moviles de mentira: el que va justo de tarjeta grafica tiene que ganar fluidez bajando la resolucion;
## el que va justo de procesador, quedarse con la imagen nitida, que bajandola no gana nada

const SEGUNDOS := 240


## Cuadros por segundo de un movil al que el procesador le cuesta `cpu` ms por cuadro y la tarjeta `gpu` ms a resolucion completa
func _da(cpu: float, gpu: float, escala: float, msaa: bool) -> float:
	var g := gpu * (0.12 + 0.88 * escala * escala) * (1.15 if msaa else 1.0)
	return minf(60.0, 1000.0 / maxf(cpu, g)) * randf_range(0.93, 1.07)


func _simula(cpu: float, gpu: float, vaiven := 0.0) -> Dictionary:
	var c := Calidad.new()
	var v := SubViewport.new()
	v.msaa_3d = Viewport.MSAA_2X
	juego.add_child(v)
	v.add_child(c)
	c._vista = v
	c.fija = false
	c.set_process(false)
	c._pon(0.70)
	var suma_e := 0.0
	var suma_f := 0.0
	var espera := 0.0
	for s in SEGUNDOS:
		var carga := 1.0 + (vaiven if (s / 20) % 2 == 1 else 0.0)      # ratos tranquilos y ratos de pelea
		var f := _da(cpu * carga, gpu * carga, v.scaling_3d_scale, v.msaa_3d != Viewport.MSAA_DISABLED)
		if espera > 0.0:       # el rato que no mide tras cada cambio
			espera -= 1.0
		else:
			var e := v.scaling_3d_scale
			c.mide(f)
			espera = 1.0 if v.scaling_3d_scale != e else 0.0
		if s >= SEGUNDOS / 2:
			suma_e += v.scaling_3d_scale
			suma_f += f
	v.queue_free()
	return {"escala": suma_e / (SEGUNDOS * 0.5), "fps": suma_f / (SEGUNDOS * 0.5)}


func _corre() -> void:
	seed(5)
	await _espera(2)
	for caso: Array in [["va justo de tarjeta", 9.0, 60.0], ["muy justo de tarjeta", 9.0, 110.0], ["justo de procesador", 29.0, 20.0], ["muy justo de procesador", 45.0, 24.0], ["sobrado", 8.0, 14.0],
			["con peleas, justo de tarjeta", 9.0, 70.0, 0.35], ["con peleas, justo de procesador", 27.0, 20.0, 0.35]]:
		var peor := {"escala": 9.0, "fps": 99.0}
		var mejor := {"escala": 0.0, "fps": 0.0}
		for k in 40:
			var r := _simula(caso[1], caso[2], caso[3] if caso.size() > 3 else 0.0)
			for x: String in r:
				peor[x] = minf(peor[x], r[x])
				mejor[x] = maxf(mejor[x], r[x])
		var sin: float = 1000.0 / maxf(caso[1], caso[2] * (0.12 + 0.88 * 0.49) * 1.15)
		print("-- %s: escala de %.2f a %.2f, fps de %.0f a %.0f (sin tocar nada, %.0f)" % [caso[0], peor["escala"], mejor["escala"], peor["fps"], mejor["fps"], minf(60.0, sin)])
		if "tarjeta" in caso[0]:
			_comprueba("%s: baja la resolucion y gana fluidez" % caso[0], mejor["escala"] < 0.62 and peor["fps"] > sin * 1.25)
		elif "procesador" in caso[0]:
			_comprueba("%s: se queda nitido, que bajar no da nada" % caso[0], peor["escala"] > 0.64)
		else:
			_comprueba("%s: no baja" % caso[0], peor["escala"] >= 0.69 and peor["fps"] > 55.0)
