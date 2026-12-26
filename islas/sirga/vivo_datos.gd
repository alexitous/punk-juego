extends RefCounted
## Donde va cada cosa que se mueve en La Sirga. Lo escribe islas/sirga/mueve.py del generador: no se toca a mano

## el centro del cabrestante, y hacia donde van los cables: el eje r; w, a su derecha
const CENTRO := Vector3(-21.700, 0.000, 14.300)
const GIRO := 0.78540
const R_MULA := 17.050
const FONDO := -3.000
const MULAS := 8
## de donde cuelga cada pata, desde los pies de su mula
const CADERAS: Array[Vector3] = [Vector3(-0.190, 1.020, 0.460), Vector3(0.190, 1.020, 0.460), Vector3(-0.190, 1.020, -0.480), Vector3(0.190, 1.020, -0.480)]
## las poleas: su sitio y su radio
const POLEAS: Array[Vector4] = [Vector4(3.261, 6.900, 27.240, 1.750), Vector4(-2.750, 6.900, 33.250, 1.750), Vector4(-8.760, 6.900, 39.261, 1.750), Vector4(11.287, 9.500, 35.266, 1.300), Vector4(5.276, 9.500, 41.276, 1.300), Vector4(-0.734, 9.500, 47.287, 1.300)]
## por que w va cada cable, y por donde: r, alto, de que hueso cuelga y metros desde la boca
const LINEAS: Array[float] = [-8.50, 0.00, 8.50]
const CABLE: Array[Vector4] = [Vector4(21.500, 0.500, 0.000, 0.000), Vector4(24.400, 6.600, 0.000, 6.754), Vector4(25.500, 8.430, 0.000, 8.889), Vector4(26.800, 8.850, 0.000, 10.256), Vector4(28.200, 8.830, 0.000, 11.656), Vector4(30.600, 9.270, 1.000, 14.096), Vector4(32.900, 9.700, 2.000, 16.436), Vector4(35.200, 10.190, 3.000, 18.787), Vector4(37.100, 10.840, 0.000, 20.795), Vector4(38.150, 11.000, 0.000, 21.857), Vector4(39.500, 10.480, 0.000, 23.304), Vector4(45.500, 8.000, 4.000, 29.796), Vector4(53.500, 3.900, 5.000, 38.786), Vector4(64.000, -2.400, 0.000, 51.031)]
const TRAPOS := 6
## la cuna: los carriles (r y alto), donde se posa y a cuanto de su centro van las ruedas
const RIEL: Array[Vector2] = [Vector2(29.90, 0.86), Vector2(36.20, 0.86), Vector2(38.90, 1.96), Vector2(40.30, 1.84), Vector2(47.30, -2.76), Vector2(70.00, -17.00)]
const POSADA := 33.000
const BARCO_W := 4.250
const RUEDAS := Vector2(-3.0, 3.1)
const GOTAS := 8
const PALANCA := Vector3(-7.416, 0.600, 16.987)
const VACA := Vector3(-15.336, 4.700, -21.762)
## de donde sale el vapor, detras del labio; en y, lo grande que es
const VAPOR: Array[Vector3] = [Vector3(54.031, 1.075, -8.964), Vector3(48.206, 1.238, -3.258), Vector3(43.017, 1.165, 3.084), Vector3(37.828, 0.835, 9.426), Vector3(32.638, 0.880, 15.769), Vector3(27.449, 1.224, 22.111), Vector3(22.782, 0.703, 28.975), Vector3(18.276, 1.193, 36.000), Vector3(12.572, 1.178, 41.827), Vector3(6.868, 0.981, 47.655), Vector3(1.164, 0.882, 53.482), Vector3(-4.890, 0.867, 58.959), Vector3(-11.097, 0.853, 64.283), Vector3(-18.073, 0.967, 68.839)]
