class_name Muro
extends Losa
## Muro cuadrado delante de su duenno, clavado donde nace.

const LADO := 3.4
const LEJOS := 1.6                 ## metros por delante de su duenno
const ALEJA := 1.8                 ## metros que se retira la camara para que se vea entero
const ALEJA_VERTICAL := 2.6


func _ready() -> void:
	lado = LADO
	if duenno:
		sitio = delante(duenno, LEJOS)
		barre = LEJOS - 0.2
	super()


## Metros que hay que retirar la camara para que el muro quepa en esa pantalla
static func lejania(vista: Viewport) -> float:
	var v := vista.get_visible_rect().size
	return ALEJA if v.x >= v.y else ALEJA_VERTICAL


## Sitio delante de alguien, hacia donde mira, con el pie en el suelo
static func delante(quien: Luchador, lejos: float) -> Transform3D:
	var giro := Basis(Vector3.UP, quien.rotation.y)
	return Transform3D(giro, al_suelo(quien, quien.global_position + giro.z * lejos))
