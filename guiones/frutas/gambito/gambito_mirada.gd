class_name GambitoMirada
extends RefCounted
## Deja la camara apartada un rato para que se vea caer lo que se ha lanzado, aunque la habilidad ya haya acabado.
## Si empieza otra habilidad, que tambien coloca la camara, le devuelve solo lo que ella no haya tocado.

var _queda := 0.0
var _lado := 0.0
var _aleja := 0.0


func pon(j: Jugador, lado: float, aleja: float, dura: float) -> void:
	_queda = dura
	_lado = lado
	_aleja = aleja
	j.camara.lado = lado
	j.camara.aleja = aleja


## En cada paso de la habilidad que la puso
func sigue(j: Jugador, dt: float, mia: Tecnica) -> void:
	if _queda <= 0.0:
		return
	_queda -= dt
	var otra := j.repertorio.en_marcha()
	if _queda <= 0.0 or (otra != null and otra != mia):
		quita(j)


func quita(j: Jugador) -> void:
	_queda = 0.0
	if j.camara.lado == _lado:
		j.camara.lado = 0.0
	if j.camara.aleja == _aleja:
		j.camara.aleja = 0.0
