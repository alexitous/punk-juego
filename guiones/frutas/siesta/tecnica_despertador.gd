class_name TecnicaDespertador
extends Tecnica
## Despertador: se apunta manteniendo pulsado y, al soltar, le da cuerda y lo deja en el suelo. El reloj se va andando hacia alli y a los dos segundos suena.

const ESPERA := 12.0
const ALCANCE := 11.0
const TOQUE := 0.20            ## si se suelta antes, va derecho al rival
const LIBRE := 0.45

var reloj: SiestaReloj
var _apunte: Apunte
var _t := 0.0
var _soltado := false


func _init() -> void:
	super("despertador", "Despertador")
	espera = ESPERA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_soltado = false
	_t = 0.0
	_apunte = Apunte.crea(j, SiestaReloj.RADIO, SiestaMalla.CORAL, ALCANCE)
	j.postura(true, 1.6, "alza")


func suelta(quien: Luchador) -> void:
	if not activa or _soltado:
		return
	var j := quien as Jugador
	var donde := _apunte.punto() if is_instance_valid(_apunte) else j.global_position + j.global_basis.z * 4.0
	var b := j.blanco(ALCANCE)
	if b != null and _t < TOQUE:
		donde = b.global_position
	if is_instance_valid(_apunte):
		_apunte.queue_free()
	_apunte = null
	_soltado = true
	_t = 0.0
	recarga = ESPERA
	var d := donde - j.global_position
	d.y = 0.0
	d = d.normalized() if d.length() > 0.2 else j.global_basis.z
	var derecha := d.cross(Vector3.UP)
	if Barrera.tapado(j, j.pecho(), j.pecho() + d * 0.70 + derecha * 1.2):   # con una casa a ese lado, por el otro
		derecha = -derecha
	reloj = SiestaReloj.lanza(j, j.global_position + d * 0.70 + derecha * 0.85, donde, b)
	j.postura(false)
	j._encarar = atan2(d.x, d.z)
	j.gesto("lanza")


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if not _soltado:
		if is_instance_valid(_apunte):
			var d := _apunte.punto() - j.global_position
			if Vector2(d.x, d.z).length() > 0.2:
				j.apunta = atan2(d.x, d.z)
		return
	j.apunta = NAN
	if _t >= LIBRE:
		activa = false


func paso() -> float:
	return 0.3 if _soltado else 0.6


func muestra(padre: Node3D) -> void:
	padre.add_child(SiestaMalla.nodo(SiestaPiezas.reloj()))
	var s := SiestaAro.sombra(1.0)
	(s.material_override as ShaderMaterial).set_shader_parameter("tipo", 1)
	padre.add_child(s)
	for m: ArrayMesh in [SiestaPiezas.rayo(), SiestaPiezas.campana()]:
		var g := SiestaMalla.grupo(m, 1)
		g.multimesh.set_instance_transform(0, Transform3D())
		padre.add_child(g)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var o := c + Vector2(0.0, r * 0.12)
	var oscuro := Color(0.10, 0.10, 0.24, col.a * 0.85)
	for s: float in [-1.0, 1.0]:
		var d := Vector2(s * 0.62, -0.80).normalized()
		var n := d.orthogonal()
		var p := PackedVector2Array()
		for i in 11:
			var a := PI * i / 10.0
			p.append(o + d * r * 0.76 + (n * cos(a) + d * sin(a) * 0.95) * r * 0.34)
		l.draw_colored_polygon(p, col)
		l.draw_line(o + Vector2(s * 0.34, 0.50) * r, o + Vector2(s * 0.56, 0.90) * r, col, r * 0.17, true)
	l.draw_circle(o, r * 0.66, col)
	l.draw_circle(o, r * 0.48, oscuro)
	l.draw_line(o, o + Vector2(0.0, -0.36) * r, col, r * 0.10, true)
	l.draw_line(o, o + Vector2(0.24, 0.10) * r, col, r * 0.10, true)
	return true
