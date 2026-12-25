class_name TecnicaCazo
extends MoldeGolpes
## Cazo: tres golpes con un cazo de excavadora en el brazo. De lado, hacia arriba y aplastando; el tercero arranca un trozo del suelo si no lleva ninguno.

const GUARDA := 0.45           ## segundos que se queda el cazo puesto tras el ultimo golpe

var _cazo: ComunPegada
var _sobra := 0.0


func _init() -> void:
	super("cazo", "Cazo")
	busca = 4.4
	cerca = 1.5
	echa = 1.3
	golpes = [
		{"toma": "tajo1", "ritmo": 0.80, "da": 0.20, "acaba": 0.38, "dano": 8.0, "empuje": 2.6, "alcance": 2.6, "cono": 0.05, "sacude": 0.030},
		{"toma": "gancho", "ritmo": 1.0, "da": 0.17, "acaba": 0.38, "dano": 8.0, "empuje": 1.8, "alcance": 2.4, "cono": 0.35, "sacude": 0.034, "eleva": 4.6},
		{"toma": "mazazo", "ritmo": 1.15, "da": 0.36, "acaba": 0.76, "dano": 12.0, "empuje": 6.0, "alcance": 2.6, "cono": 0.30, "sacude": 0.055},
	]


func _al_golpear(j: Jugador, _i: int) -> void:
	_sobra = GUARDA
	DerriboCascote.de(j)
	if not is_instance_valid(_cazo) or _cazo._fin >= 0.0:
		_cazo = ComunPegada.pon(j, "hand_r", DerriboPiezas.cazo(), Transform3D(), 0.0, 0.0058)


func _dano(j: Jugador, i: int) -> float:
	return roundf(golpes[i]["dano"] * DerriboCascote.factor(j))


func _pega(j: Jugador, i: int, _cuantos: int) -> void:
	var p := Comun.llano(j.global_position) + j.global_basis.z * 1.5
	if i < 2:
		Efectos.chispas(j.get_parent(), j.pecho() + j.global_basis.z * 1.3, j.global_basis.z, DerriboPiezas.AMARILLO, 5)
		return
	Comun.hunde(ficha, p, 1.5, 0.6)
	var g := ComunSuelo.grieta(1.7)
	j.get_parent().add_child(g)
	g.global_position = p + Vector3.UP * ComunSuelo.ALTO
	g.despide(0.9)
	Efectos.aro(j.get_parent(), p + Vector3.UP * 0.02, 2.2, DerriboPiezas.AMARILLO, 0.30, 0.22)
	Efectos.humo(j.get_parent(), p + Vector3.UP * 0.1, Comun.POLVO, 8, 0.24, 3.8, 0.55, 0.5)
	ComunTrozos.revienta(j.get_parent(), p, "cascote", [DerriboPiezas.PIEDRA, Comun.POLVO], 7, 0.20, 4.2)
	var c := DerriboCascote.de(j)
	if c.cuantos == 0:
		c.suma(1, p, [DerriboPiezas.PIEDRA])


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if activa:
		return
	_sobra = maxf(0.0, _sobra - dt)
	if _sobra <= 0.0 and is_instance_valid(_cazo):
		_cazo.quita()
		_cazo = null


func deja() -> void:
	super()
	if is_instance_valid(_cazo):
		_cazo.queue_free()
	_cazo = null


func muestra(padre: Node3D) -> void:
	Comun.muestra(padre)
	DerriboPiezas.muestra(padre)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var hueco := DerriboPiezas.calado(activa)
	# brazo y cazo de lado, con sus dientes
	l.draw_line(c + r * Vector2(-0.96, -0.86), c + r * Vector2(-0.16, -0.46), col, r * 0.30, true)
	l.draw_colored_polygon(PackedVector2Array([c + r * Vector2(-0.52, -0.40), c + r * Vector2(0.22, -0.66), c + r * Vector2(0.92, 0.34), c + r * Vector2(0.40, 0.66), c + r * Vector2(-0.30, 0.56), c + r * Vector2(-0.70, 0.12)]), col)
	l.draw_circle(c + r * Vector2(-0.16, -0.44), r * 0.13, hueco)
	for i in 3:
		var p := c + r * Vector2(0.36 + 0.25 * i, 0.70 - 0.16 * i)
		l.draw_colored_polygon(PackedVector2Array([p + r * Vector2(-0.12, -0.02), p + r * Vector2(0.10, -0.14), p + r * Vector2(0.14, 0.30)]), col)
	return true
