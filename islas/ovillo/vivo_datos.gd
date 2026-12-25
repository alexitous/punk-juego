extends RefCounted
## Donde va cada cosa que se mueve en Ovillo. Lo escribe islas/ovillo/mueve.py del generador: no se toca a mano

## donde pasta cada oveja (x, y, z), y por donde empieza su vuelta, en radianes
const OVEJAS: Array[Vector4] = [Vector4(-40.98, 3.06, 19.79, 2.16), Vector4(-40.46, 3.13, 10.78, 2.36), Vector4(27.92, 2.78, 1.72, 3.99), Vector4(18.73, 2.92, 5.40, 2.08), Vector4(20.58, 3.17, -41.36, 0.77), Vector4(43.38, 2.70, -9.85, 5.36), Vector4(-42.75, 6.54, -69.21, 4.11), Vector4(29.63, 6.92, -68.72, 5.08), Vector4(-92.90, 4.29, -14.65, 2.53), Vector4(-46.00, 0.00, 41.91, 0.91), Vector4(-40.61, 0.00, 39.83, 2.67), Vector4(-44.85, 0.00, 44.98, 3.46), Vector4(-40.20, 0.00, 43.93, 3.39), Vector4(33.85, 0.00, -35.64, 5.13), Vector4(37.90, 0.00, -33.90, 4.59), Vector4(32.66, 0.00, -32.55, 1.73), Vector4(-74.66, 0.00, -23.63, 5.05), Vector4(-70.22, 0.00, -24.42, 2.73), Vector4(-73.82, 0.00, -20.18, 4.63)]
const CUELLO := Vector3(0.00, 0.74, 0.40)
## el eje de lo de arriba de cada devanadera
const DEVANADERAS: Array[Vector3] = [Vector3(51.50, 5.20, 89.40), Vector3(37.50, 5.20, 6.40), Vector3(-60.00, 5.20, 20.00)]
## el pie de cada telar, por el medio, y hacia donde da su fachada, en radianes
const TELARES: Array[Vector4] = [Vector4(25.00, 0.00, 64.78, 0.000), Vector4(37.40, 0.00, 64.78, 0.000), Vector4(63.00, 0.00, 78.98, 0.000), Vector4(73.60, 0.00, 78.98, 0.000), Vector4(84.20, 0.00, 78.98, 0.000), Vector4(94.42, 0.00, 87.40, -1.571), Vector4(33.62, 0.00, 80.00, -1.571), Vector4(66.62, 0.00, 91.40, -1.571)]
## lo que mide de medio ancho por dentro, y a que altura va la tela
const ANCHO := 2.45
const TELA := 2.70
