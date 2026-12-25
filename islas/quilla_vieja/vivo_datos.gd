extends RefCounted
## Donde va cada cosa que se mueve en Quilla Vieja. Lo escribe islas/quilla_vieja/mueve.py del generador: no se toca a mano

const GRUA := Vector3(20.50, 6.75, -30.00)
## la punta de la pluma: metros del eje y de alto
const PUNTA := Vector2(14.60, 8.70)
## de donde sale cada humo, y su talla
const HUMOS: Array[Vector4] = [Vector4(62.42, 8.10, 23.00, 0.80), Vector4(63.55, 1.75, 33.71, 0.45), Vector4(34.40, 1.15, 14.20, 0.62), Vector4(-24.60, 1.15, 24.60, 0.62), Vector4(-40.15, 4.95, -32.30, 0.50)]
const BOCANADAS := 5
## de donde cuelga cada vela, y lo que mide de alto; y hacia donde va su verga, en radianes
const VELAS: Array[Vector4] = [Vector4(-44.85, 8.92, 20.58, 4.68), Vector4(-54.84, 10.06, 34.98, 5.28), Vector4(-68.28, 9.64, 29.85, 5.05), Vector4(-58.59, 8.06, 49.36, 4.24), Vector4(-84.44, 7.19, -0.12, 3.79)]
const VERGAS: Array[float] = [-0.692, -1.387, -0.451, -0.206, -0.729]
const FILAS := 4
## el pie del asta, el ancho de la bandera y sus nudos
const ASTA := Vector3(4.00, 13.80, -14.50)
const PANO := 3.80
const NUDOS := 6
