class_name MacedoniaCoco
extends MoldeCae
## Un coco que se suelta del cocotero y cae a plomo. Bota una vez y se queda rodando un momento.

const ALTURA := 4.3

var ultimo := false
var _rueda := Vector3.ZERO


static func suelta(quien_: Luchador, de: Vector3, donde: Vector3, ultimo_: bool) -> MacedoniaCoco:
	var c := MacedoniaCoco.new()
	c.ultimo = ultimo_
	c.radio = 0.85
	c.alto = 2.6
	c.dano = 4.0
	c.empuje = 1.6
	c.aturde = 1.0 if ultimo_ else 0.0
	c.hunde = 0.25
	c.avisa = 0.22
	c.cae = 0.36
	c.altura = ALTURA
	c.queda = 0.75
	c.se_va = 0.22
	c.sacude = 0.028
	c.color = MacedoniaPiezas.PARDO
	c._rueda = Comun.llano(donde - de).normalized().rotated(Vector3.UP, randf_range(-0.9, 0.9)) * 1.5
	c.sale(quien_, "cocotero", donde)
	return c


func _forma() -> void:
	pieza = ComunMalla.pieza(MacedoniaPiezas.fruta(MacedoniaPiezas.COCO), 0.0055)
	pieza.scale = Vector3.ONE * 1.45


func _baja(u: float) -> void:
	pieza.rotation = Vector3(u * 5.0, u * 2.0, 0.0)


func _golpea(pillados: Array[Luchador]) -> void:
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.2, Comun.POLVO, 5, 0.18, 2.6, 0.4, 0.4)
	Efectos.aro(get_parent(), global_position + Vector3.UP * 0.02, radio + 0.3, MacedoniaPiezas.CREMA, 0.3, 0.24)
	for e in pillados:
		Efectos.chispas(get_parent(), e.global_position + Vector3.UP * (e.alto + 0.1), Vector3.UP, MacedoniaPiezas.CREMA, 9)
	if pillados.size() > 0:
		pieza.position.y = 1.8      # ha dado en la cabeza: rebota desde ahi


func _esta(_dt: float) -> void:
	var u := clampf(t / queda, 0.0, 1.0)
	pieza.position = _rueda * u + Vector3.UP * (0.34 + 0.85 * absf(sin(u * PI * 2.0)) * (1.0 - u))
	pieza.rotation = Vector3(u * 6.0, 0.0, -u * 3.0)


func _se_va(u: float) -> void:
	pieza.scale = Vector3.ONE * 1.45 * maxf(0.001, 1.0 - u)


func _rompe() -> void:
	ComunTrozos.revienta(get_parent(), global_position + Vector3.UP * (pieza.position.y if is_instance_valid(pieza) else 1.0), "cascara", [MacedoniaPiezas.PARDO, MacedoniaPiezas.CREMA], 8, 0.22, 3.4)
