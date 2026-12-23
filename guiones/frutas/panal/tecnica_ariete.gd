class_name TecnicaAriete
extends Tecnica
## Muro lanzado: un toque y sale disparado al instante, hacia el enemigo elegido o, si no hay ninguno, hacia donde mira.
## No se queda activa: mientras el muro vuela ya se puede hacer otra cosa.

const ALCANCE := 14.0
const RECARGA := 5.0


func _init() -> void:
	super("ariete", "Muro lanzado")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	var e := j.blanco(ALCANCE)
	if e:
		var d := e.global_position - j.global_position
		j.rumbo = atan2(d.x, d.z)
		j.rotation.y = j.rumbo
	var a := Ariete.new()
	a.duenno = quien
	quien.get_parent().add_child(a)
	recarga = RECARGA
	j.gesto("lanza")
	j.camara.sacude(0.03, 0.2)
	j.camara.aleja = Muro.lejania(quien.get_viewport()) * 0.7   # la devuelve el muro al romperse


func muestra(padre: Node3D) -> void:
	var a := Ariete.new()
	padre.add_child(a)
	a.remove_from_group(Barrera.GRUPO)
	a.set_process(false)
	a.set_physics_process(false)
