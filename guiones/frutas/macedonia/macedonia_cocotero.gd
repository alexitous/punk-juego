class_name MacedoniaCocotero
extends MoldeBrota
## Cocotero que brota al lado del rival, vencido hacia el, y lo sacude hasta que se le caen los tres cocos: cada uno cae donde este en ese momento.

const COCOS := 3
const PRIMERO := 0.16
const CADA := 0.40
const LARGO := 1.35            ## metros del pie a donde cuelgan los cocos
const PILLA := 4.2             ## metros a los que todavia le caen encima

var blanco: Luchador
var meta := Vector3.ZERO       ## si no hay nadie
var _van := 0
var _sacude := 0.0


static func planta(j: Jugador, donde: Vector3, hacia: Vector3, e: Luchador) -> MacedoniaCocotero:
	var c := MacedoniaCocotero.new()
	c.blanco = e
	c.meta = donde + hacia * LARGO
	c.alto = 5.4
	c.tarda = 0.30
	c.queda = PRIMERO + CADA * COCOS + 0.45
	c.baja = 0.42
	c.sale(j, "", donde, hacia)
	return c


func _forma() -> void:
	pieza = ComunMalla.pieza(MacedoniaPiezas.cocotero(), 0.0068)


func _sale_ya(_pillados: Array[Luchador]) -> void:
	ComunTrozos.revienta(get_parent(), global_position + Vector3.UP * 0.2, "cascote", [Comun.POLVO, MacedoniaPiezas.MADERA], 8, 0.24, 4.2)


func _esta(dt: float) -> void:
	_sacude = maxf(0.0, _sacude - dt / 0.36)
	if _van < COCOS and t >= PRIMERO + CADA * _van:
		_suelta_uno()


func _suelta_uno() -> void:
	_van += 1
	_sacude = 1.0
	var ahi := meta
	if is_instance_valid(blanco) and blanco.en_pie() and Comun.llano(blanco.global_position - global_position).length() < PILLA:
		ahi = Comun.llano(blanco.global_position) + Comun.llano(blanco.velocity).limit_length(4.0) * 0.45
	else:
		ahi += Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5)) * float(_van - 1)
	MacedoniaCoco.suelta(quien, global_position, ahi, _van == COCOS)


func _process(_dt: float) -> void:
	if not is_instance_valid(pieza):
		return
	# se cimbrea: al salir, y cada vez que suelta uno
	var nace := exp(-vida * 4.0) * sin(vida * 17.0) * 0.16 if vida < 1.0 else 0.0
	var s := _sacude * sin(_sacude * 21.0) * 0.13
	pieza.rotation = Vector3(0.10 + nace + s, 0.0, s * 0.7)
	ComunMalla.despeja(pieza, 0.45, 0.0, 0.0)


func _al_hundirse() -> void:
	Efectos.humo(get_parent(), global_position + Vector3.UP * 0.1, Comun.POLVO, 6, 0.24, 3.0, 0.5, 0.4)
