class_name DerriboParapeto
extends MoldeEscudo
## La valla de obra con el cascote amontonado: tapa por delante. Aguanta tres golpes, y uno mas por cada dos trozos que lleve.

const DELANTE := 0.95

var pieza: MeshInstance3D
var _golpe := 0.0


static func planta(j: Jugador) -> DerriboParapeto:
	var p := DerriboParapeto.new()
	p.ancho = 1.25
	p.alto = 1.7
	p.mira = 0.15
	p.aguanta = 3 + DerriboCascote.lleva(j) / 2
	p.color = DerriboPiezas.AMARILLO
	p.letrero = "¡CLONC!"
	p.pon(j)
	return p


func _forma() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pieza = ComunMalla.pieza(DerriboPiezas.valla(), 0.0060)
	add_child(pieza)
	_coloca()


func _coloca() -> void:
	var u := clampf(t / 0.18, 0.0, 1.0)
	pieza.position = Vector3(0.0, -1.7 * pow(1.0 - u, 2.0), DELANTE - 0.16 * _golpe)
	pieza.rotation.x = -0.16 * _golpe


func _process(dt: float) -> void:
	_golpe = maxf(0.0, _golpe - dt / 0.24)
	if is_instance_valid(duenno):
		var g := duenno.get_global_transform_interpolated()
		global_transform = Transform3D(g.basis.orthonormalized(), g.origin)
	_coloca()


func _encaja(punto: Vector3, _van: int) -> void:
	_golpe = 1.0
	ComunTrozos.revienta(get_parent(), punto, "cascote", DerriboPiezas.DE_CASA, 5, 0.20, 3.2, global_basis.z * 1.5)
	Comun.sacude(duenno, global_position, 0.03, 0.2)


func _se_rompe() -> void:
	ComunTrozos.revienta(get_parent(), global_position + global_basis.z * DELANTE + Vector3.UP * 0.6, "cascote", DerriboPiezas.DE_CASA, 14, 0.30, 4.4)
	ComunTrozos.revienta(get_parent(), global_position + global_basis.z * DELANTE + Vector3.UP * 1.0, "astilla", [DerriboPiezas.AMARILLO, DerriboPiezas.NEGRO], 8, 0.42, 4.8)
	queue_free()
