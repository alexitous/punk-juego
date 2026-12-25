extends RefCounted
## Medidas de Ovillo. Lo escribe /root/punk-escenario/junta.py junto con las mallas y los mapas de luz: no se toca a mano.

## la cuadricula por la que se anda: x, z de la esquina, ancho y fondo en metros, y el lado de cada celda
const SUELO := [-112.0, -116.0, 224.0, 228.0]
const CELDA := 0.5
## barrio -> [nombre, x0, z0, x1, z1, primera textura del suelo, segunda]
const BARRIOS := {
	"ovillo": ["Ovillo", -112.0, -116.0, 112.0, 112.0, "hierba", "arena"],
}
## campo que se pierde alrededor y mar abierto: x0, z0, x1, z1
const FUERA := []
const MAR := [[-1012.0, -1016.0, -112.0, 1012.0], [112.0, -1016.0, 1012.0, 1012.0], [-112.0, -1016.0, 112.0, -116.0], [-112.0, 112.0, 112.0, 1012.0]]
const NIVEL_DEL_MAR := -0.25
## sitios con nombre: x, z. El primero, el muelle
const LUGARES := {"muelle": [-21.0, 68.4], "redil": [-31.0, 45.0], "pista": [-9.0, 9.5], "tras_ovillo": [-9.0, -32.0], "costurero": [-52.0, -30.0], "poniente": [-72.0, 14.0], "norte": [4.0, -48.0], "levante": [56.0, 2.0], "devanadera": [40.0, -30.0], "puente_norte": [50.0, 22.0], "puente": [50.0, 45.0], "puente_sur": [50.0, 68.0], "istmo": [4.0, 55.0], "telares": [54.0, 83.0], "calle": [80.0, 86.0], "tintes": [24.0, 74.0]}
## lo que se mueve: trozo -> [eje, radianes por segundo, metros que se mece]
const MOVILES := {
}
## casas, muros y cajones: centro x, z, media anchura, medio fondo, giro y alto
const CAJAS := [
	[25.000, 62.500, 3.800, 2.900, 0.000, 5.600],
	[37.400, 62.500, 3.800, 2.900, 0.000, 5.600],
	[63.000, 76.700, 3.800, 2.900, 0.000, 5.600],
	[73.600, 76.700, 3.800, 2.900, 0.000, 5.600],
	[84.200, 76.700, 3.800, 2.900, 0.000, 5.600],
	[96.700, 87.400, 3.800, 2.900, -1.571, 5.600],
	[35.900, 80.000, 3.800, 2.900, -1.571, 5.600],
	[68.900, 91.400, 3.800, 2.900, -1.571, 5.600],
	[-26.000, 30.000, 1.605, 0.330, 0.300, 1.560],
	[-18.644, 65.001, 3.218, 0.350, -1.573, 0.900],
	[-16.212, 67.894, 2.812, 0.350, -0.020, 0.900],
	[-13.069, 70.178, 1.911, 0.350, -1.561, 0.900],
	[-20.980, 72.431, 7.611, 0.350, -3.139, 0.900],
	[-28.913, 70.200, 1.930, 0.350, 1.571, 0.900],
	[-25.788, 67.894, 2.812, 0.350, 0.020, 0.900],
	[-23.381, 64.568, 3.652, 0.350, 1.579, 0.900],
	[-33.377, 59.369, 10.458, 0.350, 2.957, 0.900],
	[-49.894, 54.623, 6.823, 0.350, 2.716, 0.900],
	[-65.544, 44.052, 12.181, 0.350, 2.453, 0.900],
	[-80.639, 23.138, 14.247, 0.350, 1.977, 0.900],
	[-84.257, -8.164, 18.205, 0.350, 1.459, 0.900],
	[-76.202, -39.210, 14.236, 0.350, 1.134, 0.900],
	[-55.155, -57.743, 15.855, 0.350, 0.353, 0.900],
	[-23.066, -60.316, 17.341, 0.350, -0.169, 0.900],
	[9.885, -59.823, 16.213, 0.350, 0.150, 0.900],
	[37.925, -55.376, 13.675, 0.350, -0.524, 0.900],
	[57.057, -35.298, 14.984, 0.350, -1.069, 0.900],
	[66.355, -7.777, 14.469, 0.350, -1.427, 0.900],
	[66.684, 11.922, 5.557, 0.350, -1.889, 0.900],
	[58.266, 21.666, 7.878, 0.050, -2.521, 0.900],
	[52.242, 25.906, 0.360, 0.350, -0.190, 0.900],
	[52.850, 45.500, 19.218, 0.350, -1.571, 0.900],
	[52.162, 65.111, 0.444, 0.350, -2.947, 0.900],
	[54.703, 66.937, 3.697, 0.100, -0.633, 0.900],
	[58.181, 74.441, 5.304, 0.350, -1.527, 0.900],
	[74.376, 79.419, 16.343, 0.350, -0.003, 0.900],
	[92.439, 80.586, 1.912, 0.350, -0.600, 0.900],
	[94.141, 85.250, 3.343, 0.350, -1.572, 0.900],
	[90.134, 91.726, 4.850, 0.350, -2.500, 0.900],
	[80.133, 95.913, 6.157, 0.350, -2.938, 0.900],
	[62.288, 96.326, 11.810, 0.350, 3.071, 0.900],
	[42.631, 92.660, 8.333, 0.350, 2.796, 0.900],
	[18.618, 79.044, 19.418, 0.350, 2.553, 0.900],
	[-8.205, 65.093, 11.299, 0.200, 2.864, 0.900],
	[45.403, 61.110, 2.328, 0.150, -0.361, 0.900],
	[47.119, 45.032, 17.061, 0.350, 1.573, 0.900],
	[31.207, 33.931, 17.308, 0.250, -2.806, 0.900],
	[13.842, 43.521, 4.260, 0.350, -1.884, 0.900],
	[16.126, 50.230, 4.831, 0.350, -0.692, 0.900],
	[20.181, 59.531, 6.016, 0.350, -1.532, 0.900],
	[31.375, 65.183, 11.343, 0.350, -0.001, 0.900],
	[42.596, 62.954, 2.594, 0.350, 1.471, 0.900],
]
## torres, troncos, farolas y barriles: centro x, z, radio y alto
const CILINDROS := [
	[-9.000, -14.000, 6.200, 14.000],
	[-43.000, 15.000, 9.216, 3.700],
	[-37.000, -25.000, 8.640, 3.500],
	[24.000, 6.000, 9.024, 3.600],
	[22.000, -36.000, 9.408, 3.900],
	[-62.000, -4.000, 7.296, 3.000],
	[46.000, -12.000, 7.104, 3.100],
]
## toldos: solo paran a la camara. centro x, z, media anchura, medio fondo, desde y hasta que altura
const VUELOS := [
]
## un octeto por celda, por filas y comprimido: por donde anda un cuerpo con medio metro de hueco, y esas celdas mas su orilla
const ANDA := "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"
const DENTRO := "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"
