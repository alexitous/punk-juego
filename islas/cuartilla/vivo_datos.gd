extends RefCounted
## Donde va cada cosa que se mueve en Cuartilla. Lo escribe islas/cuartilla/mueve.py del generador: no se toca a mano

const RUEDA := Vector3(-56.00, 2.55, 19.60)
const HUMO := Vector3(-47.60, 13.80, 1.60)
const MAZOS: Array[Vector3] = [Vector3(-43.60, 0.80, 10.70), Vector3(-43.60, 0.80, 9.30), Vector3(-43.60, 0.80, 7.90), Vector3(-43.60, 0.80, 6.50)]
## x, y, z y hacia donde da
const MOLINILLOS: Array[Vector4] = [Vector4(-7.25, 1.86, 62.10, 0.00), Vector4(-11.35, 1.86, 61.10, 0.00), Vector4(7.25, 1.86, 62.10, 0.00), Vector4(11.35, 1.86, 61.10, 0.00), Vector4(-26.00, 1.86, 31.20, 0.90), Vector4(23.80, 1.86, 31.90, -1.20), Vector4(-16.00, 1.86, 42.60, 0.15)]
## de donde cuelga cada cinta y lo que mide
const CINTAS: Array[Vector4] = [Vector4(70.90, 11.30, 6.25, 7.40), Vector4(70.90, 11.30, 7.10, 9.00), Vector4(70.90, 12.20, 8.00, 10.20), Vector4(70.90, 11.30, 8.90, 8.40), Vector4(70.90, 11.30, 9.75, 7.00)]
const NUDOS := 8
