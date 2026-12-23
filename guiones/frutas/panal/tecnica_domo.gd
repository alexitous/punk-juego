class_name TecnicaDomo
extends Tecnica
## Domo impenetrable: dura mientras se mantiene pulsado el boton. Se puede andar con el, pero no atacar.

var domo: Domo


func _init() -> void:
	super("domo", "Domo")


func pulsa(quien: Luchador) -> void:
	activa = true
	domo = Domo.new()
	domo.duenno = quien
	quien.get_parent().add_child(domo)
	(quien as Jugador).postura(true)


func suelta(quien: Luchador) -> void:
	if not activa:
		return
	activa = false
	recarga = 0.35
	domo.deshace()
	domo = null
	(quien as Jugador).postura(false)


func paso() -> float:
	return 0.72


func muestra(padre: Node3D) -> void:
	var d := Domo.new()
	padre.add_child(d)
	d.remove_from_group(Barrera.GRUPO)
	d.set_process(false)
	d.set_physics_process(false)
