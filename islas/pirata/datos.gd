extends RefCounted
## Medidas de El barco pirata. Lo escribe /root/punk-escenario/junta.py junto con las mallas y los mapas de luz: no se toca a mano.

## la cuadricula por la que se anda: x, z de la esquina, ancho y fondo en metros, y el lado de cada celda
const SUELO := [-20.0, -32.0, 40.0, 64.0]
const CELDA := 0.5
## barrio -> [nombre, x0, z0, x1, z1, primera textura del suelo, segunda]
const BARRIOS := {
	"pirata": ["El barco pirata", -20.0, -32.0, 20.0, 32.0, "cubierta", "cubierta"],
}
## campo que se pierde alrededor y mar abierto: x0, z0, x1, z1
const FUERA := []
const MAR := [[-920.0, -932.0, -20.0, 932.0], [20.0, -932.0, 920.0, 932.0], [-20.0, -932.0, 20.0, -32.0], [-20.0, 32.0, 20.0, 932.0]]
const NIVEL_DEL_MAR := -2.5
## sitios con nombre: x, z. El primero, el muelle
const LUGARES := {"plancha": [-3.6, 9.0], "popa": [0.0, -13.4], "proa": [0.0, 11.4], "babor": [2.8, 0.0], "estribor": [-2.8, -6.0]}
## lo que se mueve: trozo -> [eje, radianes por segundo, metros que se mece]
const MOVILES := {
}
## casas, muros y cajones: centro x, z, media anchura, medio fondo, giro y alto
const CAJAS := [
	[0.000, -17.600, 5.859, 2.400, 0.000, 2.900],
	[0.000, -1.600, 0.975, 0.775, 0.000, 1.100],
	[2.620, 13.850, 0.450, 0.275, -2.200, 1.400],
	[0.000, 18.300, 0.900, 1.300, 0.000, 1.200],
	[-4.700, -8.200, 2.000, 0.750, 1.571, 1.100],
	[4.450, -14.450, 0.550, 0.700, 0.000, 2.600],
	[4.516, -4.600, 0.377, 0.840, 1.571, 0.820],
	[-4.466, 0.400, 0.377, 0.840, -1.571, 0.820],
	[4.950, -5.800, 0.380, 0.380, 0.000, 0.800],
	[-4.300, -12.400, 0.650, 0.425, 0.500, 1.000],
	[4.750, -11.100, 0.475, 0.475, 0.100, 0.900],
	[4.700, -12.100, 0.425, 0.425, -0.100, 0.750],
	[-4.700, -2.400, 0.475, 0.475, 0.000, 0.850],
	[-4.750, -3.400, 0.400, 0.400, 0.200, 0.700],
	[4.650, 5.000, 0.475, 0.475, 0.100, 0.850],
	[4.700, 6.000, 0.400, 0.400, -0.150, 0.700],
	[4.250, 9.200, 0.425, 0.300, 0.300, 0.400],
	[4.600, 10.100, 0.425, 0.300, -0.400, 0.400],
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
	[-1.000, 16.400, 0.160, 0.800],
	[1.000, 16.400, 0.160, 0.800],
	[0.000, 13.600, 0.720, 1.100],
	[4.850, -8.000, 0.330, 0.850],
	[4.950, -8.950, 0.330, 0.850],
	[4.150, -8.450, 0.330, 0.850],
	[-4.850, 4.000, 0.330, 0.850],
	[-4.900, 4.950, 0.330, 0.850],
	[-4.150, 4.450, 0.330, 0.850],
	[3.750, 11.600, 0.330, 0.850],
	[3.150, 12.300, 0.330, 0.850],
	[4.700, 1.600, 0.330, 0.850],
	[4.250, 3.200, 0.297, 0.765],
	[-3.350, 12.300, 0.440, 0.400],
	[4.700, 0.300, 0.440, 0.400],
	[-4.750, -5.450, 0.440, 0.400],
	[-4.750, -1.300, 0.440, 0.400],
	[4.600, 7.600, 0.440, 0.400],
]
## toldos: solo paran a la camara. centro x, z, media anchura, medio fondo, desde y hasta que altura
const VUELOS := [
]
## un octeto por celda, por filas y comprimido: por donde anda un cuerpo con medio metro de hueco, y esas celdas mas su orilla
const ANDA := "eNrtmDkOgDAQA73//zQFSFytIxk806QbBdlK2EgAAAAAAK3MkzTfS+n+5jifV2cOZNwB+/N1b3Ci8/2aL67RCu9zd/38x4GlLzd1lm/KfHUHavR9vtyXdhtRv58PIIt9ZX9X8eNC2ThjfkRQqu+yWLa3r/L6lOk7hLY4ZI73FFofxgQAAAAAf2ADawwDVw=="
const DENTRO := "eNrt2CsOgEAQBNGe+18agyFgSFoUTD2DK8F+s4kkSZL0EXNH782fe09J0oB8cTymvUTgvfL8628x67Yspx+ot2MHvKQX9MAnOnmBjPeDdo+1PbOn37rT3B6+h7+/7OqVHznabya13vkt98L7ffVe6L20e+kNriRJkt46AJewBFA="
