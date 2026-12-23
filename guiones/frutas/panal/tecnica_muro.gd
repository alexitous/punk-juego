class_name TecnicaMuro
extends Tecnica
## Muro delante del personaje, clavado en el sitio mientras se mantiene pulsado el boton. Se puede andar para cubrirse
## detras, e incluso cruzarlo, pero no atacar.

const RECARGA := 0.35
const PASO := 0.9

var muro: Muro


func _init() -> void:
	super("muro", "Muro")
	espera = RECARGA


func pulsa(quien: Luchador) -> void:
	activa = true
	muro = Muro.new()
	muro.duenno = quien
	quien.get_parent().add_child(muro)
	(quien as Jugador).postura(true, Muro.lejania(quien.get_viewport()))


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	activa = false
	recarga = RECARGA
	muro.deshace()
	muro = null
	(quien as Jugador).postura(false)


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	var m := Muro.new()
	padre.add_child(m)
	m.remove_from_group(Barrera.GRUPO)
	m.set_process(false)
	m.set_physics_process(false)
