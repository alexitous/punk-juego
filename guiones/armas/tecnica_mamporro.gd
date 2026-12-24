class_name TecnicaMamporro
extends Tecnica
## Un golpe que se decide entero en una tabla: el gancho, el pisoton, el remolino y el ultimo tajo son esto con otros numeros.
## toma, ritmo: la animacion y a que velocidad va. golpes: segundos en que da. alcance, coseno: hasta donde y con que arco (-1, todo alrededor).
## avanza: metros que se echa encima del rival. vueltas: las que da el cuerpo mientras tanto. corte: en vez de pegar, suelta una media luna.

const GANCHO := {"id": "gancho", "nombre": "Gancho", "icono": "gancho", "rama": Autoria.CUERPO, "toma": "gancho", "golpes": [0.20], "dura": 0.50, "alcance": 1.75, "coseno": 0.25,
	"dano": 18.0, "empuje": 2.0, "eleva": 5.4, "aturde": 0.8, "avanza": 1.3, "recarga": 5.0, "sacude": 0.05, "color": RamaTemple.COLOR}
const PISOTON := {"id": "pisoton", "nombre": "Pisotón", "icono": "onda", "rama": Autoria.CUERPO, "toma": "mazazo", "golpes": [0.46], "dura": 0.85, "alcance": 3.5, "coseno": -1.0,
	"dano": 17.0, "empuje": 5.0, "aturde": 0.5, "frena": 0.5, "recarga": 8.0, "sacude": 0.09, "color": RamaTemple.COLOR, "suelo": true}
const REMOLINO := {"id": "remolino", "nombre": "Remolino", "icono": "remolino", "rama": Autoria.ESPADAS, "toma": "s_tajo1", "golpes": [0.18, 0.46, 0.74], "dura": 0.92, "alcance": 2.4, "coseno": -1.0,
	"dano": 6.5, "empuje": 1.5, "recarga": 6.0, "sacude": 0.02, "color": RamaEspadas.COLOR, "vueltas": 3, "paso": 0.75}
const TAJO_FINAL := {"id": "tajofinal", "nombre": "Último tajo", "icono": "tajofinal", "rama": Autoria.ESPADAS, "toma": "s_tajo3", "golpes": [0.72], "dura": 1.15, "alcance": 2.2, "coseno": 0.3,
	"dano": 30.0, "empuje": 9.0, "recarga": 13.0, "sacude": 0.10, "color": RamaEspadas.COLOR, "corte": [11.0, 1.7, 8]}

const SALE := 0.12             ## segundos antes del golpe en que ya puede chocar

var d: Dictionary
var _t := 0.0
var _dados := 0
var _ficha: Choque.Ataque


func _init(datos: Dictionary) -> void:
	d = datos
	super(d["id"], d["nombre"])
	rama = d["rama"]
	espera = d["recarga"]


func pulsa(quien: Luchador) -> void:
	var j := quien as Jugador
	activa = true
	_t = 0.0
	_dados = 0
	j.encara(4.5)
	if d["toma"].begins_with("s_") and j.arsenal != null:      # la misma toma del sable, que puede venir a otro ritmo
		j.arsenal.recorta({"toma": d["toma"], "desde": 0.0, "ritmo": 0.92 if d["id"] == "tajofinal" else 1.5})
	j.gesto(d["toma"])
	_ficha = Choque.suelto(j, id, _poder(j), _anula.bind(j), Choque.GOLPE)
	if d.has("avanza"):
		var b := j.blanco(5.0)
		var lejos := j.global_position.distance_to(b.global_position) - 1.1 if b != null else 0.6
		j.empuje += Vector3(sin(j._encarar), 0.0, cos(j._encarar)) * sqrt(32.0 * clampf(lejos, 0.0, d["avanza"]))
	if d["id"] == "tajofinal":
		Efectos.aro(j.get_parent(), j.global_position, 1.6, d["color"], 0.6, 0.2)


## Los de los punos chocan con el temple; los del sable, algo mas que un tajo corriente
func _poder(j: Jugador) -> int:
	return j.temple + 1 if rama == Autoria.CUERPO else TecnicaSable.PODER + 1


func _anula(punto: Vector3, _por: Choque.Ataque, j: Jugador) -> void:
	_dados = d["golpes"].size()
	Choque.recula(j, punto)


func suelta(quien: Luchador) -> void:
	if activa and not (quien as Jugador).puede_actuar():
		_acaba(quien as Jugador)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa:
		return
	var j := quien as Jugador
	_t += dt
	if d.has("vueltas"):
		j.vuelta = -TAU * float(d["vueltas"]) * clampf(_t / float(d["dura"]), 0.0, 1.0)
	if _dados < d["golpes"].size():
		var toca: float = d["golpes"][_dados]
		if _t >= toca - SALE:
			_ficha.arco(j.global_position, j.global_basis.z, d["alcance"], d["coseno"])
		if _t >= toca:
			_dados += 1
			if _ficha.ahora():
				if _dados == d["golpes"].size():
					_ficha.vivo = false
				_pega(j)
			if d.has("vueltas") and _dados < d["golpes"].size():
				j.gesto(d["toma"])
	if _t >= float(d["dura"]):
		_acaba(j)


func _pega(j: Jugador) -> void:
	j.camara.sacude(d["sacude"], 0.25)
	var mundo := j.get_parent()
	if d.get("suelo", false):
		Efectos.aro(mundo, j.global_position, d["alcance"], d["color"], 0.45, 0.3)
		Efectos.humo(mundo, j.global_position + Vector3.UP * 0.1, Color(0.82, 0.76, 0.68), 12, 0.26, 4.2, 0.6, 0.6)
	elif d.has("vueltas"):
		Efectos.aro(mundo, j.global_position + Vector3.UP * 0.9, d["alcance"], RamaEspadas.ACTIVA.darkened(0.15), 0.25, 0.18)
	if d.has("corte"):
		var c: Array = d["corte"]
		MediaLuna.lanza(j, d["dano"], c[0], c[1], c[2], id, d["empuje"])
	for e in Cuchillas.al_alcance(j, float(d["alcance"]) + 0.1, d["coseno"]):
		if d.get("suelo", false) and e.global_position.y > j.global_position.y + 0.9:      # en el aire no lo nota
			continue
		if Barrera.detiene(j.get_tree(), j.pecho(), e.pecho(), 0.0, j, 1.0, _ficha) != null:
			continue
		var hacia := e.global_position - j.global_position
		hacia.y = 0.0
		hacia = hacia.normalized() if hacia.length() > 0.05 else j.global_basis.z
		e.recibe(float(d["dano"]) * (0.8 if d.has("corte") else 1.0), hacia, d["empuje"])
		Efectos.chispas(mundo, e.pecho() - hacia * 0.25, Vector3.UP * 0.6 - hacia, Color(1.0, 0.93, 0.7), 12)
		if not e.en_pie():
			continue
		if d.has("eleva"):
			e.eleva(d["eleva"])
		if d.has("aturde"):
			e.aturde(d["aturde"])
		if d.has("frena"):
			e.frena(d["frena"], 2.0)


func _acaba(j: Jugador) -> void:
	activa = false
	recarga = espera
	if d.has("vueltas"):
		j.vuelta = 0.0
	j.deja_gesto(d["toma"])
	if d["toma"].begins_with("s_"):      # el sable vuelve a poner su ritmo en el siguiente tajo
		var s := j.tecnica("sable") as TecnicaSable
		if s != null:
			s.olvida_ritmo()


func paso() -> float:
	return d.get("paso", 0.12)


func icono(l: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	return IconosTalentos.pinta(l, [d["icono"]], c, r, col)


func muestra(padre: Node3D) -> void:
	MediaLuna.muestra(padre)
