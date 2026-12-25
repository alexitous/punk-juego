extends RefCounted
## Donde va cada cosa que se mueve en Candil. Lo escribe islas/candil/mueve.py del generador: no se toca a mano

const LLAMA := Vector3(-3.36, 26.97, -41.89)             ## el pie de la llama
const ALTO := 9.0                                ## lo que mide
const ANILLOS: Array[float] = [0.00, 0.10, 0.24, 0.42, 0.60, 0.79, 1.00]
const LENGUAS := 3
const CHISPAS := 9
const HOGAR := Vector3(-2.41, 1.08, 53.72)              ## el fuego de la fragua
## de donde sale cada humo y su tamaño
const HUMOS: Array[Vector4] = [Vector4(-0.81, 11.10, 56.64, 1.00), Vector4(4.47, 13.02, 17.73, 0.42), Vector4(-69.62, 9.23, -11.38, 0.42)]
const BOCANADAS := 5
## los reflejos en la cala: donde y su medio ancho. ATRAVIESA: hacia donde se alargan
const RAYAS: Array[Vector4] = [Vector4(-49.29, -0.48, 26.55, 0.53), Vector4(-48.17, -0.48, 26.20, 0.59), Vector4(-47.64, -0.48, 25.30, 0.92), Vector4(-47.33, -0.48, 24.20, 0.84), Vector4(-46.57, -0.48, 23.51, 1.16), Vector4(-45.57, -0.48, 23.04, 1.13), Vector4(-45.03, -0.48, 22.16, 1.42), Vector4(-44.35, -0.48, 21.40, 1.54), Vector4(-42.94, -0.48, 21.31, 1.69)]
const ATRAVIESA := -0.7490
const PILA := Vector3(-22.17, 0.66, -3.44)
const BRASEROS: Array[Vector3] = [Vector3(-17.67, 0.98, 2.79), Vector3(-27.54, 0.98, -6.39), Vector3(-62.01, 0.98, 20.32), Vector3(-41.80, 0.98, 39.12)]
const CHORRO: Array[Vector3] = [Vector3(-22.00, 2.65, -3.36), Vector3(-22.17, 0.64, -3.44)]      ## de donde a donde cae el aceite
const GOTAS := 4
const ONDAS := 2
const CANDIL := Vector3(15.00, 32.54, -44.15)             ## alrededor de donde vuelan
const VENCEJOS := 5
