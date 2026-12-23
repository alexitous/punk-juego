class_name AzarCambiazo
extends Node3D
## Dos naipes gigantes, boca abajo, que se levantan delante de cada uno y los tapan; despues giran a su alrededor y se quedan detras,
## ya boca arriba. Solo dibuja: quien cambia de sitio a los dos es TecnicaCambiazo.

const TAPA := 0.26           ## lo que tardan en taparlos
const VUELTA := 0.36         ## en dar la vuelta
const QUEDA := [-0.10, 0.50] ## boca arriba detras de cada uno; la de el se vence antes de acabar la vuelta: queda entre los dos y tapa al rival
const SE_VA := 0.24
const TALLA := 3.9           ## agranda el naipe de 0,7 m: 2,7 de alto
const LEJOS := 0.62          ## de la carta al que tapa

var uno: Luchador
var otro: Luchador
var _t := 0.0
var _cartas: MultiMeshInstance3D
var _sitios := [Vector3.ZERO, Vector3.ZERO]


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_cartas = AzarPiezas.copias(AzarPiezas.carta(), 2, 0.0030)
	add_child(_cartas)
	_pinta()


func _physics_process(dt: float) -> void:
	_t += dt
	if _t >= TAPA + VUELTA + QUEDA[1] + SE_VA:
		queue_free()


func _process(_dt: float) -> void:
	_pinta()


func _pinta() -> void:
	var ojo := AzarPiezas.ojo(self)
	var sale := clampf(_t / TAPA, 0.0, 1.0)
	var alto := CARTA_ALTO * 0.5 + 0.06 - (1.0 - sale) * (1.0 - sale) * (CARTA_ALTO + 0.2) + 0.25 * sin(sale * PI)
	var gira := smoothstep(0.0, 1.0, (_t - TAPA) / VUELTA) * PI
	for i in 2:
		var cae := clampf((_t - TAPA - VUELTA - QUEDA[i]) / SE_VA, 0.0, 1.0)
		var e: Luchador = uno if i == 0 else otro
		if is_instance_valid(e):
			_sitios[i] = e.global_position
		var p: Vector3 = _sitios[i]
		var d := ojo - p
		var hacia := atan2(d.x, d.z)
		# de entre el y la camara, con el reverso a la vista, a su espalda y de cara
		var b := Basis(Vector3.UP, hacia + gira)
		var q := p + b.z * LEJOS + Vector3.UP * alto
		b = b * Basis(Vector3.UP, PI)
		if cae > 0.0:   # se vence hacia atras hasta el suelo
			var eje := Vector3.UP.cross(d).normalized()
			b = Basis(eje, -cae * cae * PI * 0.5) * b
			q.y = lerpf(q.y, 0.05, cae * cae)
			q -= Vector3(d.x, 0.0, d.z).normalized() * CARTA_ALTO * 0.5 * cae * cae
		_cartas.multimesh.set_instance_transform(i, global_transform.affine_inverse() * Transform3D(b.scaled_local(Vector3.ONE * TALLA * (1.0 - 0.95 * smoothstep(0.7, 1.0, cae))), q))
		_cartas.multimesh.set_instance_custom_data(i, Color(AzarPiezas.CORAZON if i == 0 else AzarPiezas.PICA, 0.0, 0.0, 0.0))


const CARTA_ALTO := 0.70 * TALLA


static func muestra(padre: Node3D) -> void:
	var m := AzarPiezas.copias(AzarPiezas.carta(), 1, 0.0030)
	m.multimesh.set_instance_custom_data(0, Color(3.0, 0.0, 0.0, 0.0))
	padre.add_child(m)
