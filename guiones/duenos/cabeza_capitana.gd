class_name CabezaCapitana
extends CabezaDueno
## La cabeza de la capitana de los cables. Baja una carga en cuanto puede y, mientras la hay en el aire, no canta otra cosa: solo va detras de quien pelea con ella, con el sable. Asi la
## carga es lo unico que hay que mirar, y es ella la que se pone debajo.

const GUSTA := 4.0
const SUYOS: Array[Vector2] = [Vector2(0.9, 1.5), Vector2(0.7, 1.2), Vector2(0.4, 0.8)]
const GUARDIA := 6.0           ## metros a los que levanta el sable


func _sin_cantar(t: Tecnica) -> bool:
	return t is TecnicaSable


func _respiros() -> Array[Vector2]:
	return SUYOS


func _cuanto_apetece(t: Tecnica, p: Dictionary, lejos: float) -> float:
	var hay := (_dueno as Capitana).arria().en_ello()
	if t is TecnicaArria:
		return GUSTA if t.recarga <= 0.0 and not hay else 0.0
	if hay and not t is TecnicaSable:
		return 0.0
	return super(t, p, lejos)


func _mirando() -> bool:
	var b := (_dueno as Capitana).arria().bulto
	return is_instance_valid(b) and b.fija()


## La carga va a caer: deja el sable y no se mueve hasta que caiga
func mira_la_carga() -> void:
	if _usa is TecnicaSable:
		_suelta_boton()
		_usa = null
		quien.repertorio.fisico[0].deja()
	_idea = null
	_pausa = maxf(_pausa, Bulto.SE_FIJA + Bulto.CAE + 0.15)


func _anda(lejos: float) -> void:
	if _mirando():
		_pon(Vector2.ZERO)
	else:
		super(lejos)


func _piensa(dt: float) -> void:
	super(dt)
	if _mirando():
		return
	if not quien.puede_actuar() or _cantada != null or quien.repertorio.en_marcha() in quien.repertorio.fruta:
		return
	var d := presa.global_position - quien.global_position if presa != null else Vector3.INF
	quien.postura(Vector2(d.x, d.z).length() < GUARDIA and _usa == null, 0.0, "sable/sable_guardia")


## Con los cables y el garfio, los pies quietos hasta que acaba
func _sigue(dt: float, lejos: float) -> void:
	if not (_usa is TecnicaTensa or _usa is TecnicaGarfio):
		super(dt, lejos)
		return
	_t += dt
	_pon(Vector2.ZERO)
	if not _usa.activa:
		_acaba()
