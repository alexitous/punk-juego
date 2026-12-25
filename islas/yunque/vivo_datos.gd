extends RefCounted
## Donde va cada cosa que se mueve en Yunque. Lo escribe islas/yunque/mueve.py del generador: no se toca a mano

const GOLPE := Vector3(0.00, 1.84, -57.00)             ## donde da el mazo
const VIGA := 11.50                                 ## la altura de la que cuelgan sus cables
const MAZO := 4.35                                 ## lo que mide de alto, con las argollas
const CHISPAS := 12
const HOGAR := Vector3(-6.14, 0.78, -56.23)             ## la boca del horno
const HOGAR_MIRA := 0.420
const FUELLE := Vector3(7.23, 1.02, -58.79)             ## el gozne
const FUELLE_MIRA := -0.300
const PLIEGUES := 5
const FUEGOS: Array[Vector4] = [Vector4(-22.00, 0.80, 75.60, 1.00), Vector4(21.00, 0.80, 79.40, 1.00), Vector4(27.20, 0.80, 41.60, 1.00), Vector4(-47.60, 0.80, -52.80, 1.00), Vector4(36.40, 0.80, -68.00, 1.00), Vector4(-8.60, 5.62, -40.00, 1.45), Vector4(8.60, 5.62, -40.00, 1.45)]      ## braseros y hacheros: donde y su tamaño
## de donde sale cada humo y su tamaño
const HUMOS: Array[Vector4] = [Vector4(-25.00, 40.80, -56.00, 1.67),
	Vector4(-11.00, 46.80, -71.00, 1.92),
	Vector4(4.00, 37.30, -55.00, 1.49),
	Vector4(17.00, 42.80, -69.00, 1.61),
	Vector4(-17.08, 7.33, 89.49, 0.42),
	Vector4(-30.20, 7.00, 64.82, 0.42),
	Vector4(41.74, 7.80, 70.49, 0.42),
	Vector4(24.91, 7.05, 56.23, 0.42)]
const BOCANADAS := 5
const POLEA := Vector3(-45.00, 16.25, -61.00)
## los canales: a cuanto del eje, a que altura, de donde a donde corren, y cuantas costras y brillos lleva cada uno
const CANAL := 17.50
const HONDO := -0.140
const DE := -42.40
const A := 34.90
const COSTRAS := 10
const BRILLOS := 6
const POZO_Z := 36.00
const BURBUJAS := 2
## las seis camas: la compuerta de cada una, y hacia donde corre su reguero (-1 o 1 en x)
const CAMAS: Array[Vector4] = [Vector4(-15.88, -0.10, 12.00, 1.0), Vector4(-15.88, -0.10, 21.00, 1.0), Vector4(-15.88, -0.10, 30.00, 1.0), Vector4(15.88, -0.10, 12.00, -1.0), Vector4(15.88, -0.10, 21.00, -1.0), Vector4(15.88, -0.10, 30.00, -1.0)]
const LARGO := 9.30                                ## del reguero
const FONDO := -0.33                                ## del molde vacio
const LLENO := -0.10
