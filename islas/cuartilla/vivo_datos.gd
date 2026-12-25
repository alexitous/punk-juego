extends RefCounted
## Donde va cada cosa que se mueve en Cuartilla. Lo escribe islas/cuartilla/mueve.py del generador: no se toca a mano

const RUEDA := Vector3(-56.00, 2.55, 19.60)
const HUMO := Vector3(-47.60, 13.80, 1.60)
const MAZOS: Array[Vector3] = [Vector3(-43.60, 0.80, 10.70), Vector3(-43.60, 0.80, 9.30), Vector3(-43.60, 0.80, 7.90), Vector3(-43.60, 0.80, 6.50)]
## x, y, z y hacia donde da
const MOLINILLOS: Array[Vector4] = [Vector4(-7.21, 1.86, 61.94, 0.00), Vector4(-11.31, 1.86, 60.94, 0.00), Vector4(7.29, 1.86, 62.26, 0.00), Vector4(11.39, 1.86, 61.26, 0.00), Vector4(-25.87, 1.86, 31.10, 0.90), Vector4(23.95, 1.86, 31.84, -1.20), Vector4(-15.93, 1.86, 42.46, 0.15)]
## de donde cuelga cada cinta y lo que mide
const CINTAS: Array[Vector4] = [Vector4(70.90, 11.30, 6.25, 7.40), Vector4(70.90, 11.30, 7.10, 9.00), Vector4(70.90, 12.20, 8.00, 10.20), Vector4(70.90, 11.30, 8.90, 8.40), Vector4(70.90, 11.30, 9.75, 7.00)]
const NUDOS := 8
