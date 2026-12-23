class_name TecnicaArpon
extends Tecnica
## Arpon: el antebrazo derecho sale disparado atado a una cadena, se clava en un enemigo y lo trae de un tiron, aturdido.
## Basta un toque. El disparo entero lo lleva la clase Arpon; aqui solo quedan el bloqueo y la recarga.

const ACIERTA := 5.0           ## segundos de recarga si da a alguien
const FALLA := 2.5
const PASO := 0.15             ## plantado mientras dura

var arpon: Arpon


func _init() -> void:
	super("arpon", "Arpón")
	espera = ACIERTA


func pulsa(quien: Luchador) -> void:
	activa = true
	arpon = Arpon.new()
	arpon.quien = quien as Jugador
	arpon.blanco = arpon.quien.blanco(Arpon.ALCANCE)
	quien.get_parent().add_child(arpon)


func sigue(quien: Luchador, dt: float) -> void:
	super(quien, dt)
	if not activa or (is_instance_valid(arpon) and not arpon.libre):
		return
	activa = false
	espera = ACIERTA if is_instance_valid(arpon) and arpon.acierto else FALLA
	recarga = espera


func paso() -> float:
	return PASO


func muestra(padre: Node3D) -> void:
	Arpon.muestra(padre)


## Un arpon en diagonal con dos barbas, y tres eslabones detras
func icono(lienzo: CanvasItem, c: Vector2, r: float, col: Color) -> bool:
	var d := Vector2(1.0, -1.0).normalized()
	var n := d.orthogonal()
	var g := maxf(3.0, r * 0.13)
	var p := c + d * r * 1.02
	lienzo.draw_colored_polygon(PackedVector2Array([p, c + d * r * 0.12 + n * r * 0.52, c + d * r * 0.40, c + d * r * 0.12 - n * r * 0.52]), col)
	lienzo.draw_line(c + d * r * 0.45, c - d * r * 0.10, col, g * 1.5, true)
	for i in 3:
		var o := c - d * r * (0.27 + 0.33 * i)
		if i % 2 == 1:
			lienzo.draw_line(o + d * r * 0.17, o - d * r * 0.17, col, g * 1.25, true)
			continue
		var aro := PackedVector2Array()
		for k in 17:
			var a := TAU * k / 16.0
			aro.append(o + d * cos(a) * r * 0.21 + n * sin(a) * r * 0.15)
		lienzo.draw_polyline(aro, col, g * 0.85, true)
	return true
