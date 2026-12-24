class_name Tecnica
extends RefCounted
## Un ataque o habilidad. La interfaz y el jugador solo conocen esto: da igual si es fisica, de temple o de fruta.

var id := ""
var nombre := ""
var lista := true        ## false: hueco reservado; sale bloqueado en la interfaz
var espera := 0.0        ## segundos de recarga
var recarga := 0.0
var activa := false      ## mientras esta activa no se puede lanzar ninguna otra
var rama := Autoria.FRUTA      ## la de los talentos que la mejoran


func _init(id_ := "", nombre_ := "", lista_ := true) -> void:
	id = id_
	nombre = nombre_
	lista = lista_


func puede() -> bool:
	return lista and not activa and recarga <= 0.0


func pulsa(_quien: Luchador) -> void:
	pass


func suelta(_quien: Luchador) -> void:
	pass


## Quien la tiene cambia de fruta: quita lo que le haya puesto, que nadie va a llamar ya a `sigue`.
## No vale hacerlo en NOTIFICATION_PREDELETE: llamar desde ahi al personaje tumba el motor
func deja() -> void:
	pass


## Se llama en cada paso de fisica, este activa o no
func sigue(quien: Luchador, dt: float) -> void:
	recarga = maxf(0.0, recarga - dt * quien.prisa(self))


## Multiplica la velocidad del personaje mientras esta activa
func paso() -> float:
	return 1.0


## Ultima palabra sobre la velocidad del personaje mientras esta activa (volar, embestir, quedarse clavado)
func mueve(_quien: Luchador, v: Vector3, _dt: float) -> Vector3:
	return v


## Pone en `padre` una copia quieta de sus efectos: se dibujan una vez, diminutos, durante la carga para compilar los sombreadores
func muestra(_padre: Node3D) -> void:
	pass


## Si el icono cambia segun como vaya la habilidad, algo que cambie a la vez: el boton solo se repinta cuando es distinto.
## No hace falta para `activa` ni para lo que se mueva mientras lo esta, que ya se repinta diez veces por segundo
func cara() -> Variant:
	return 0


## Dibuja su icono en el boton. false: que lo dibuje la botonera segun el id
func icono(_lienzo: CanvasItem, _c: Vector2, _r: float, _col: Color) -> bool:
	return false
