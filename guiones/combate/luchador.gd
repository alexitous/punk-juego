class_name Luchador
extends CharacterBody3D
## Cualquier personaje que pelea: vida, dano recibido y empujones.

signal golpeado(cantidad: float, direccion: Vector3)   ## acaba de recibir un golpe, ya con `encaja` aplicado

const GRUPO := "luchadores"
const GRAVEDAD := 18.0
const FRENA_EMPUJE := 16.0     ## metros por segundo que pierde un empujon cada segundo

var vida_maxima := 100.0
var vida := 100.0
var bando := 0                 ## los del mismo bando no se hacen dano
var radio := 0.34
var alto := 1.83
var empuje := Vector3.ZERO     ## velocidad anadida por los golpes; se frena sola
var marcador: Marcador         ## donde se escriben los numeros de dano
var techo := INF               ## altura libre sobre un preso: si no cabe de pie, se agacha
var preso := false:            ## encerrado por una habilidad: ni anda, ni ataca, ni lo mueven
	set(v):
		if v != preso:
			preso = v
			_al_encerrar()

# estados que ponen y quitan las habilidades
var de_charla := false         ## hablando con un vecino (Gente): nadie va a por el
var a_salvo := 0.0             ## segundos, recien levantado, en los que nada lo hiere
var intocable := false         ## no recibe dano ni empujones: bajo el suelo, convertido en rayo...
var encaja := 1.0              ## multiplica el dano que recibe: 0.3 con una coraza
var aplomo := 1.0              ## multiplica los empujones que recibe: 0 no lo mueve nada
var oculto := false            ## los enemigos no lo ven: van a donde lo vieron por ultima vez y se quedan mirando
var sin_senas := false         ## nada en la pantalla dice donde esta, ni se le puede elegir: ni marca, ni barra, ni mapa (Trile)
var premia := 1.0              ## multiplica la experiencia que da tumbarlo
var de_papel := false          ## no es nadie: sin barra de vida, y tumbarlo ni da experiencia ni cuenta para los encargos
var tempo := 1.0               ## velocidad de su tiempo: 0.25 a camara lenta, 0 congelado
var retiene := false:          ## guarda el dano en `retenido` en vez de perder vida
	set(v):
		if retiene and not v:
			_suelta_en = Engine.get_physics_frames()      # lo guardado ya llevaba contados los talentos de quien pego
		retiene = v
var retenido := 0.0
var temple := 0                ## de 0 a 10: energia de voluntad con que refuerza los golpes. Con 0 un golpe es corriente y no choca con nada
var puntos_fijos := 0          ## para probar (en la web, ?puntos=900): su puntuacion de poder es esta y no la que le toca
var dotes: Dotes               ## lo que hacen sus talentos en la pelea; null si no tiene ninguno, y entonces todo es como siempre
var _freno := 1.0
var _freno_t := 0.0
var _flojo := 1.0              ## parte de su dano que hace, si algo lo ha dejado flojo
var _flojo_t := 0.0
var _suelta_en := -1
var _poderio := 0              ## su puntuacion, ya calculada; 0: hay que volver a hacerlo


func _enter_tree() -> void:
	add_to_group(GRUPO)


func pecho() -> Vector3:
	return global_position + Vector3.UP * alto * 0.68


func en_pie() -> bool:
	return vida > 0.0


## Puntuacion de poder del personaje, de 1 a 1000: un soldado raso, 5-10; un almirante, 700-800; un emperador pirata, 800-950; un dios, 950-1000.
## Resume lo que sabe hacer (cuerpo, temple, espada, armas de fuego y fruta). Con el nivel de la habilidad decide cuanto rompe el escenario.
## Se llama a menudo: solo se recalcula cuando algo cambia (`cambia_poderio`)
func poderio() -> int:
	if puntos_fijos > 0:
		return puntos_fijos
	if _poderio == 0:
		_poderio = ficha().poderio()
	return _poderio


func cambia_poderio() -> void:
	_poderio = 0


## De donde sale su puntuacion. La de un muneco o un senuelo: algo mas que un raso, y sin saber nada
func ficha() -> FichaPoder:
	var f := FichaPoder.new()
	f.corpulencia = 0.4
	return f


func recibe(cantidad: float, direccion: Vector3, fuerza := 3.0) -> void:
	if a_salvo > 0.0:
		return
	if not en_pie() or intocable:
		if intocable and dotes != null and dotes.voluntad.quiebro != null:      # le pasa por encima en pleno quiebro
			dotes.voluntad.esquiva(cantidad, Autoria.busca(self), direccion)
		return
	# quien pega y con que. Los talentos de los dos cambian el golpe; sin ellos llega tal cual
	var de := Autoria.busca(self)
	var rama := Autoria.rama
	var id := Autoria.id
	if de != null:
		if de.dotes != null and _suelta_en != Engine.get_physics_frames():
			cantidad = de.dotes.dano(self, cantidad, rama, id)
			fuerza *= de.dotes.empuja(rama)
		cantidad *= de._flojo
	var entero := cantidad
	if dotes != null:
		cantidad = dotes.encaja(cantidad, de, direccion)
		fuerza *= dotes.firme()
		if cantidad <= 0.0:
			return
	cantidad *= encaja
	if de != null and de.dotes != null:
		cantidad = de.dotes.atraviesa(entero, cantidad)
	Sonido.golpe(self, de, cantidad, fuerza, id)
	golpeado.emit(cantidad, direccion)
	if retiene:
		retenido += cantidad
		if marcador:
			marcador.texto(global_position + Vector3.UP * (alto + 0.15), "+%d" % roundi(retenido), Color(0.80, 0.52, 0.08))
		return
	var quita := minf(vida, cantidad)
	vida = maxf(0.0, vida - cantidad)
	direccion.y = 0.0
	empuje += direccion.normalized() * fuerza * aplomo
	if marcador:
		marcador.texto(global_position + Vector3.UP * (alto + 0.15), "-%d" % roundi(cantidad), Color(0.93, 0.27, 0.2))
	_al_recibir(cantidad)
	if de != null:
		de.ha_dado(self, quita, rama, id)
		Autoria.pon(de, rama, id)      # el mismo ataque puede estar dando a otros, y lo que hacen sus talentos firma por su cuenta
	ha_encajado(quita)
	if dotes != null and en_pie():
		dotes.tras_recibir(quita)


func _al_recibir(_cantidad: float) -> void:
	pass


## Quita vida sin interrumpir lo que este haciendo: sangrar o pisar tinta no es un golpe. El que lo tumba si va por recibe()
func desgasta(cantidad: float, color := Color(0.36, 0.32, 0.74)) -> void:
	if not en_pie() or intocable or a_salvo > 0.0:
		return
	var de := Autoria.busca(self)
	var rama := Autoria.rama
	var id := Autoria.id
	if de != null and de.dotes != null:
		cantidad = de.dotes.dano(self, cantidad, rama, id)
	var quita := cantidad * encaja
	if retiene or vida - quita <= 0.0:
		if de != null and de.dotes != null:
			Autoria.pon(de, rama, Autoria.ECO)      # ya lleva contados sus talentos
		recibe(cantidad, Vector3.ZERO, 0.0)
		return
	golpeado.emit(quita, Vector3.ZERO)
	vida -= quita
	if marcador:
		marcador.texto(global_position + Vector3.UP * (alto + 0.15), "-%d" % roundi(quita), color)
	if de != null:
		de.ha_dado(self, quita, rama, id)
		Autoria.pon(de, rama, id)


## Lo que ha perdido de un golpe
func ha_encajado(_quita: float) -> void:
	pass


## Lo que le ha quitado a otro
func ha_dado(_a: Luchador, _quita: float, _rama: StringName, _id: String) -> void:
	pass


## Lo deja flojo: durante esos segundos hace solo esa parte de su dano
func afloja(parte: float, dura: float) -> void:
	_flojo = parte
	_flojo_t = dura


## Cuanto mas deprisa se le recarga esa tecnica
func prisa(_t: Tecnica) -> float:
	return 1.0


## Recupera vida sin pasar del maximo
func cura(cantidad: float) -> void:
	if not en_pie():
		return
	var antes := vida
	vida = minf(vida_maxima, vida + cantidad)
	if marcador and vida - antes >= 0.5:
		marcador.texto(global_position + Vector3.UP * (alto + 0.15), "+%d" % roundi(vida - antes), Color(0.22, 0.52, 0.14))


## Anda mas despacio (0.4: al 40 %) durante `dura` segundos. Manda el freno mas fuerte; para que siga hay que renovarlo
func frena(factor: float, dura := 0.25) -> void:
	if _freno_t <= 0.0 or factor <= _freno:
		_freno = factor
		_freno_t = dura


func freno() -> float:
	return _freno if _freno_t > 0.0 else 1.0


## Lo deja sin moverse ni atacar esos segundos
func aturde(_dura: float) -> void:
	pass


## Sale despedido hacia arriba a esa velocidad (6 m/s: un metro de alto)
func eleva(_v: float) -> void:
	pass


## Acaba de quedar preso, o de salir
func _al_encerrar() -> void:
	pass


## Lo deja aplastado, con esa talla en sus propios ejes. Recupera la forma solo al cabo de `dura` segundos
func chafa(_talla: Vector3, _dura: float) -> void:
	pass


## Un senuelo de `de` lo llama: si iba a por `de`, ataca al senuelo mientras exista
func distrae(_senuelo: Luchador, _de: Luchador) -> void:
	pass


## No hay quien se lo lleve mas alla en esa direccion (Dueno, en el borde de su pista)
func se_planta(_hacia: Vector3) -> bool:
	return false


## La barrera lo aparta: `direccion` hacia fuera
func apartado(_barrera: Barrera, _direccion: Vector3, _de_golpe: bool) -> void:
	pass


func _frena_empuje(dt: float) -> void:
	empuje = empuje.move_toward(Vector3.ZERO, FRENA_EMPUJE * dt)
	_freno_t = maxf(0.0, _freno_t - dt)
	if _flojo_t > 0.0:
		_flojo_t -= dt
		if _flojo_t <= 0.0:
			_flojo = 1.0
