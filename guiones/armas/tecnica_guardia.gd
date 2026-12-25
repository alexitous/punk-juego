class_name TecnicaGuardia
extends Tecnica
## Ponerse delante de un golpe. Plantar cara aguanta un rato casi todo lo que venga de frente; el quite solo vale un instante, pero lo para entero y
## deja vendido a quien lo da.

const PLANTAR := {"id": "plantar", "nombre": "Plantar cara", "icono": "aspa", "rama": Autoria.CUERPO, "toma": "cruz", "dura": 1.3, "para": 0.85, "recarga": 7.0, "coseno": -0.25, "color": RamaTemple.COLOR,
	"aparta": 2.8, "dano": 9.0}
const QUITE := {"id": "quite", "nombre": "Quite", "icono": "quite", "rama": Autoria.ESPADAS, "toma": "sable/sable_guardia", "dura": 0.55, "para": 1.0, "recarga": 4.5, "coseno": -0.5, "color": RamaEspadas.COLOR,
	"aturde": 1.0, "premio": 0.5}
const CERCA := 4.5             ## a quien pega desde mas lejos el quite no lo aturde

var d: Dictionary
var parados := 0
var _t := 0.0


func _init(datos: Dictionary) -> void:
	d = datos
	super(d["id"], d["nombre"])
	rama = d["rama"]
	espera = d["recarga"]


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	parados = 0
	_t = 0.0
	j.encara(6.0)
	j.postura(true, 0.0, d["toma"])
	if j.dotes != null:
		j.dotes.guardia = self
	Efectos.aro(j.get_parent(), j.global_position, 1.1, d["color"], 0.3)


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba(quien as Jugador)


func deja() -> void:
	activa = false


## Lo que pasa de un golpe a traves de la guardia
func para(dotes: Dotes, cantidad: float, de: Luchador, direccion: Vector3) -> float:
	var j := dotes.quien
	var viene := Vector3(direccion.x, 0.0, direccion.z)
	if not activa or viene.length() > 0.05 and viene.normalized().dot(j.global_basis.z) > -float(d["coseno"]):      # por la espalda no vale
		return cantidad
	parados += 1
	Sonido.para(j)
	Efectos.chispas(j.get_parent(), j.pecho() + j.global_basis.z * 0.45, j.global_basis.z, d["color"].lightened(0.3), 12)
	j.camara.sacude(0.03, 0.15)
	if j.marcador:
		j.marcador.texto(j.global_position + Vector3.UP * (j.alto + 0.2), "¡QUITE!" if d["id"] == "quite" else "AGUANTA", d["color"])
	if d["id"] == "quite":
		dotes.quite_hecho()
		if is_instance_valid(de) and de.global_position.distance_to(j.global_position) < CERCA:
			de.aturde(d["aturde"])
		_acaba(j, d["premio"])
	else:
		dotes.gana_latidos(1)
	return cantidad * (1.0 - float(d["para"]))


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	_t += dt
	if _t >= float(d["dura"]):
		_acaba(quien as Jugador)


func _acaba(j: Jugador, parte := 1.0) -> void:
	activa = false
	recarga = espera * parte
	j.postura(false)
	if j.dotes != null and j.dotes.guardia == self:
		j.dotes.guardia = null
	if d.has("aparta") and j.puede_actuar():
		Efectos.aro(j.get_parent(), j.global_position, d["aparta"], d["color"], 0.35, 0.3)
		for e in Cuchillas.al_alcance(j, d["aparta"]):
			if Barrera.detiene(j.get_tree(), j.pecho(), e.pecho(), 0.0, j) == null:
				e.recibe(float(d["dano"]) + 3.0 * parados, e.global_position - j.global_position, 8.0)


func paso() -> float:
	return 0.35


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, [d["icono"]], c, r, col)
