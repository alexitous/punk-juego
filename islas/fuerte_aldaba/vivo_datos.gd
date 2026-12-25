extends RefCounted
## Donde va cada cosa que se mueve en Fuerte Aldaba. Lo escribe islas/fuerte_aldaba/mueve.py del generador: no se toca a mano

## el gozne de cada hoja, a ras de suelo: la de poniente y la de levante, que es la que lleva la mano
const GOZNES: Array[Vector3] = [Vector3(-10.000, 0.000, -46.150), Vector3(10.000, 0.000, -46.150)]
## el eje de la mano, medido desde el gozne de su hoja, y el centro de la bola desde el eje
const MANO := Vector3(-5.000, 20.300, 0.950)
const BOLA := Vector3(0.000, -11.450, 1.850)
const R_BOLA := 2.550
## donde da la bola en la hoja, con el porton cerrado
const PLACA := Vector3(5.000, 8.850, -45.950)
## las ventanas que se encienden al llamar, en el orden en que lo hacen: x, y, z y giro
const VENTANAS: Array[Vector4] = [Vector4(0.000, 34.320, -45.797, -0.0000), Vector4(-7.400, 34.320, -46.467, -0.0000), Vector4(7.400, 34.320, -43.411, -0.0000), Vector4(-15.693, 27.020, -44.890, 0.1725), Vector4(15.656, 27.020, -45.047, -0.1725), Vector4(-20.814, 27.020, -42.821, 0.1725), Vector4(-18.013, 34.320, -44.221, 0.1725), Vector4(17.922, 34.320, -44.065, -0.1725), Vector4(20.946, 27.020, -43.945, -0.1725), Vector4(-26.988, 27.020, -42.133, 0.1725), Vector4(-23.886, 34.320, -42.394, 0.1725), Vector4(24.356, 34.320, -44.875, -0.1725), Vector4(27.322, 27.020, -44.422, -0.1725), Vector4(-30.383, 34.320, -42.980, 0.1725), Vector4(30.318, 34.320, -42.972, -0.1725), Vector4(-33.468, 27.020, -43.208, 0.1725), Vector4(33.166, 27.020, -41.842, -0.1725)]
const POLVO := 10
## las cestas que suben a la bateria: la garrucha de cada una y, en w, hasta que altura baja
const CESTAS: Array[Vector4] = [Vector4(-22.900, 23.400, -41.000, 3.0000), Vector4(20.200, 23.400, -41.200, 3.4000)]
## de donde sale humo, con su tamaño en w, y las bocanadas de cada sitio
const HUMOS: Array[Vector4] = [Vector4(27.000, 1.900, 40.000, 0.7500), Vector4(16.400, 1.900, 36.600, 0.5500)]
const BOCANADAS := 4
