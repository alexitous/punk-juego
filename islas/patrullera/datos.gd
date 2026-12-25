extends RefCounted
## Medidas de La patrullera. Lo escribe /root/punk-escenario/junta.py junto con las mallas y los mapas de luz: no se toca a mano.

## la cuadricula por la que se anda: x, z de la esquina, ancho y fondo en metros, y el lado de cada celda
const SUELO := [-20.0, -32.0, 40.0, 64.0]
const CELDA := 0.5
## barrio -> [nombre, x0, z0, x1, z1, primera textura del suelo, segunda]
const BARRIOS := {
	"patrullera": ["La patrullera", -20.0, -32.0, 20.0, 32.0, "cubierta", "cubierta"],
}
## campo que se pierde alrededor y mar abierto: x0, z0, x1, z1
const FUERA := []
const MAR := [[-920.0, -932.0, -20.0, 932.0], [20.0, -932.0, 920.0, 932.0], [-20.0, -932.0, 20.0, -32.0], [-20.0, 32.0, 20.0, 932.0]]
const NIVEL_DEL_MAR := -2.5
## sitios con nombre: x, z. El primero, el muelle
const LUGARES := {"plancha": [-4.0, 9.0], "popa": [0.0, -13.6], "proa": [0.0, 14.6], "babor": [4.2, 0.0], "estribor": [-4.2, -6.0]}
## lo que se mueve: trozo -> [eje, radianes por segundo, metros que se mece]
const MOVILES := {
}
## casas, muros y cajones: centro x, z, media anchura, medio fondo, giro y alto
const CAJAS := [
	[0.000, -17.600, 5.859, 2.400, 0.000, 2.900],
	[2.900, 4.600, 2.000, 0.750, 1.571, 1.100],
	[-3.000, -8.200, 2.000, 0.750, 1.571, 1.100],
	[-4.400, -2.600, 0.450, 0.450, 0.100, 0.800],
	[-3.600, -2.500, 0.450, 0.450, 0.300, 0.800],
	[4.400, -9.600, 0.450, 0.450, 0.000, 0.800],
	[3.400, -4.200, 0.450, 0.450, 0.500, 0.800],
	[-1.800, 6.600, 0.450, 0.450, 0.300, 0.800],
	[0.062, -15.900, 4.780, 0.350, -0.000, 0.900],
	[5.128, -15.897, 0.343, 0.350, -0.008, 0.900],
	[5.829, -15.476, 0.218, 0.350, -1.250, 0.900],
	[5.982, -11.946, 3.281, 0.350, -1.548, 0.900],
	[5.930, -3.429, 5.282, 0.350, -1.595, 0.900],
	[5.673, 3.897, 2.097, 0.350, -1.633, 0.900],
	[5.348, 7.482, 1.543, 0.350, -1.700, 0.900],
	[4.744, 10.766, 1.826, 0.350, -1.797, 0.900],
	[3.853, 13.754, 1.308, 0.350, -1.949, 0.900],
	[2.458, 16.608, 1.889, 0.350, -2.078, 0.900],
	[1.230, 18.653, 0.506, 0.350, -2.235, 0.900],
	[0.519, 19.275, 0.365, 0.350, -2.677, 0.900],
	[-0.374, 19.322, 0.364, 0.350, 2.780, 0.900],
	[-1.141, 18.740, 0.510, 0.350, 2.279, 0.900],
	[-2.550, 16.466, 2.166, 0.350, 2.090, 0.900],
	[-3.950, 13.699, 0.946, 0.350, 1.923, 0.900],
	[-4.775, 10.657, 2.228, 0.350, 1.799, 0.900],
	[-5.410, 7.483, 1.039, 0.350, 1.702, 0.900],
	[-5.673, 3.893, 2.596, 0.350, 1.621, 0.900],
	[-5.929, -4.993, 6.344, 0.350, 1.591, 0.900],
	[-5.932, -13.396, 2.096, 0.350, 1.511, 0.900],
	[-5.124, -15.840, 0.420, 0.350, 0.145, 0.900],
]
## torres, troncos, farolas y barriles: centro x, z, radio y alto
const CILINDROS := [
	[0.000, -1.600, 0.420, 17.000],
	[4.600, -8.700, 0.363, 0.935],
	[-4.500, 3.400, 0.363, 0.935],
	[-4.400, 4.200, 0.363, 0.935],
	[1.900, 12.400, 0.363, 0.935],
	[4.500, 9.000, 0.363, 0.935],
	[-2.400, 12.600, 0.500, 0.400],
	[4.400, -1.000, 0.500, 0.400],
]
## toldos: solo paran a la camara. centro x, z, media anchura, medio fondo, desde y hasta que altura
const VUELOS := [
]
## un octeto por celda, por filas y comprimido: por donde anda un cuerpo con medio metro de hueco, y esas celdas mas su orilla
const ANDA := "eNrtl8sNwzAMxZ73X7qXwA0cnyqmEGByAEKyok8SEREREZFTGRv06fufb7GWv+fDfYP2wfXt5kv3fNdmQ30zYs6XVr5Hd9Rbbhtk2XezMrpLCKVK+2a+9P3iPdTIl/J8ee5KsMT6avUNMJ7nFuJ8gX3jLR9zsLET8O2B2nL5ksLTfPmeLsCwugeZ5j7k9dC/t/3GBIUNX2+9UkFh2voC63BfYJ2IiIjI73wAc3EDmQ=="
const DENTRO := "eNrt2EkOgCAUBNHm/pd2ZeLAgoTSfLTqAC+KMoTEzMzMzGyRWjc9Pb3du6jT8+1hr9EePH56zrdxL99+375Zx3th/Ojzi+chvWEvIXbM44Ohv2A57/4hFvDmRy8PecyBjVwBF/RKbSDRq+UF5nprKvqAsJfaXrmvcfboWzb42i5FvcAc7gXmzMzM7FdttxEEzQ=="
