extends RefCounted
## Medidas de Faro Tuerto. Lo escribe /root/punk-escenario/junta.py junto con las mallas y los mapas de luz: no se toca a mano.

## la cuadricula por la que se anda: x, z de la esquina, ancho y fondo en metros, y el lado de cada celda
const SUELO := [-68.0, -68.0, 128.0, 140.0]
const CELDA := 0.5
## barrio -> [nombre, x0, z0, x1, z1, primera textura del suelo, segunda]
const BARRIOS := {
	"faro_tuerto": ["Faro Tuerto", -68.0, -68.0, 60.0, 72.0, "hierba", "tierra"],
}
## campo que se pierde alrededor y mar abierto: x0, z0, x1, z1
const FUERA := []
const MAR := [[-968.0, -968.0, -68.0, 972.0], [60.0, -968.0, 960.0, 972.0], [-68.0, -968.0, 60.0, -68.0], [-68.0, 72.0, 60.0, 972.0]]
const NIVEL_DEL_MAR := -0.25
## sitios con nombre: x, z. El primero, el muelle
const LUGARES := {"muelle": [4.0, 55.6], "llegada": [3.4, 29.0], "puerta": [3.3, -7.4], "escalera": [14.0, -5.0], "trasera": [1.0, -30.0], "rompiente": [-17.5, -19.5], "charcos": [-27.0, -3.0], "casa": [-17.5, 13.0], "boya": [27.5, 11.0], "grieta": [14.6, -28.6]}
## lo que se mueve: trozo -> [eje, radianes por segundo, metros que se mece]
const MOVILES := {
	"faro_tuerto_movil0": [[0.000, 1.000, 0.000], 0.000, 0.060],
	"faro_tuerto_movil1": [[0.000, 1.000, 0.000], 0.000, 0.070],
}
## casas, muros y cajones: centro x, z, media anchura, medio fondo, giro y alto
const CAJAS := [
	[0.000, -10.100, 1.400, 0.700, 0.000, 3.400],
	[3.380, -9.350, 1.050, 0.475, 0.000, 1.450],
	[1.550, -9.230, 0.475, 0.110, 0.250, 1.000],
	[-31.092, 13.752, 3.045, 4.295, 0.100, 6.400],
	[-29.248, 6.259, 1.984, 1.907, 0.500, 3.400],
	[-25.700, 13.000, 2.900, 2.600, 0.000, 2.950],
	[-21.900, 15.000, 0.850, 0.250, 1.571, 0.850],
	[-22.800, 19.200, 2.296, 0.100, -2.962, 1.750],
	[-25.600, 9.880, 1.150, 0.310, 0.000, 0.950],
	[-1.600, 33.200, 1.600, 0.170, 0.120, 2.700],
	[10.600, 29.400, 1.900, 0.500, 0.350, 1.400],
	[-7.561, 26.954, 1.357, 0.605, -0.350, 1.420],
	[15.071, 17.683, 1.512, 0.575, 0.550, 1.450],
	[-8.587, 11.630, 1.345, 0.417, 0.300, 1.420],
	[9.435, 2.472, 1.254, 0.513, 0.450, 1.420],
	[-11.400, -3.578, 1.332, 0.595, 1.150, 1.400],
	[16.877, -10.622, 1.463, 0.513, 1.850, 1.450],
	[11.000, -13.800, 1.045, 0.713, 0.900, 1.680],
	[10.590, -24.234, 1.335, 0.412, -0.500, 1.420],
	[-8.976, -29.343, 1.474, 0.594, 0.500, 1.420],
	[-16.623, 3.016, 1.353, 0.402, 1.400, 1.420],
	[27.020, -4.613, 1.377, 0.575, 1.300, 1.420],
	[-20.694, -12.447, 1.287, 0.570, 0.150, 1.440],
	[-28.562, -17.275, 2.930, 2.352, 0.500, 5.600],
	[-22.580, -24.319, 2.417, 2.171, 1.100, 4.200],
	[-12.323, -36.711, 2.226, 2.529, 0.200, 3.800],
	[21.733, -28.156, 2.629, 1.960, -0.600, 5.200],
	[12.351, -34.631, 2.252, 1.764, 0.200, 4.000],
	[33.043, -11.476, 1.898, 2.311, 0.200, 3.800],
	[28.724, 20.650, 2.172, 1.995, 0.700, 3.400],
	[-15.741, 38.104, 2.159, 1.571, 0.300, 3.000],
	[-4.200, -36.800, 1.075, 0.275, 0.350, 3.000],
	[25.906, 6.777, 1.141, 1.623, 2.200, 2.000],
	[-2.767, 39.935, 4.973, 0.350, 3.092, 0.900],
	[-14.654, 36.313, 7.619, 0.350, 2.685, 0.900],
	[-26.313, 26.059, 8.300, 0.350, 2.177, 0.900],
	[-33.236, 9.640, 9.772, 0.350, 1.794, 0.900],
	[-35.313, -2.077, 2.157, 0.350, 1.529, 0.900],
	[-33.412, -8.260, 4.343, 0.350, 1.145, 0.900],
	[-28.910, -15.645, 4.345, 0.350, 0.902, 0.900],
	[-21.716, -23.195, 6.120, 0.350, 0.744, 0.900],
	[-13.892, -31.894, 5.764, 0.350, 0.938, 0.900],
	[-6.656, -38.245, 4.069, 0.350, 0.410, 0.900],
	[1.659, -39.447, 4.489, 0.350, -0.098, 0.900],
	[14.754, -31.309, 11.408, 0.350, -0.733, 0.900],
	[27.605, -16.431, 8.420, 0.350, -1.029, 0.900],
	[32.556, -5.302, 3.886, 0.350, -1.421, 0.900],
	[31.828, 7.178, 8.691, 0.350, -1.722, 0.900],
	[23.140, 24.766, 11.511, 0.350, -2.261, 0.900],
	[10.786, 36.108, 5.510, 0.350, -2.689, 0.900],
	[6.061, 45.875, 7.718, 0.350, -1.570, 0.900],
	[8.331, 53.236, 2.639, 0.350, -0.009, 0.900],
	[11.287, 55.605, 2.025, 0.350, -1.571, 0.900],
	[3.976, 57.931, 6.991, 0.350, 3.139, 0.900],
	[-3.311, 55.582, 2.007, 0.350, 1.559, 0.900],
	[-0.331, 53.236, 2.639, 0.350, 0.009, 0.900],
	[1.884, 46.698, 6.897, 0.350, 1.578, 0.900],
	[-2.000, 54.600, 0.650, 0.450, 0.300, 1.000],
]
## torres, troncos, farolas y barriles: centro x, z, radio y alto
const CILINDROS := [
	[0.000, -15.000, 4.950, 24.000],
	[-22.200, 9.900, 0.314, 0.807],
	[7.400, 21.600, 0.150, 3.300],
]
## toldos: solo paran a la camara. centro x, z, media anchura, medio fondo, desde y hasta que altura
const VUELOS := [
]
## un octeto por celda, por filas y comprimido: por donde anda un cuerpo con medio metro de hueco, y esas celdas mas su orilla
const ANDA := "eNrtne1uq0AMBe33f+lKvVcVoUCB9YLtM/O3KskcvJ9sEjMAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAgAX+D237JVr2uhH8iEoGsLB0vQAWlr6NRK+3Jy8TgIsG4NoBuLC/n0Zcv2cA4v5+1d919ftVgbt2AEsnwQA+heQCWNmoNYG1i1on8Gki1wuuhnW1YcBv9v1dAvAAxPULB+AuHYC7dAC3VVsEMHSr6ycwWurFAxhu68UrYLS3K94L+hzwl9YvE4Cy//Hj3fYBhIx0dQO4ZdLH/65HjwAGLHoUwICEVgGE1k69ACK7Dj1/r+4fO3bUa/7ho0fpsf/3//99rV6D/+oCJy5Xe8U37u+F7f/yt3L+JzdwT45/5xLNe/dH/f1cQaUt/jNt4vgqn20hub/H+587M5G277tTvRcfhuXxj9nIOz4LmzmAqK3MG/5eWv9cAPinDiBwQ3/375nnAP4y+Evr4y+pb0m+PuHNm57AP+JIj5B/6GnYBB1AxKFG/AcPiIqWfzH/4NFivVlawr/dBOjuLZP0bzgDFtfHH3/8J/T6VuUozJRh/2JpNfO/2rasp78X8z/4vNLA2rbM/p/t+w8sbar475fs/EHyff+j3mCSf47l77fcC9OhLNsf32/j+fngRtNTKgDL628P6v9/sQSPf1/y93T+LzT/FOcfHl4Mf7xYBn9/3D+P/u+ecOJWb7rTD1szgScmvRn9X9kZK2cfHE4t//jiKOlv2v79u7/HnoGK9/55Pwas7m/44y+sr+g/Z5jL/eGf2ff86Lr9a/7wuv3bvJXyX727MP8C1T9rlVum8W+9ral9f9bif2jw113xZZ33qfvb/Ole7mn/c/5s+bPkZ80r6m8mHYCZdACm7W9WPgAb/12QygEMlUkb/84/hzrN36xDAN5d/9T6zS/3k2aNArix7206AWxdx0wmgPr6FnD/qzb+mALw2vqxCwHDXzkAK8rg493q+jFrIavN4FrY6iPY8GMSsD5o29+IwPqhbX8hAeuLtv2FGZFoAiaBuv9+IKYL/vjjjz/++OOPP/74448//vjjjz/++LcPAH/88ccff/zxxx9/kYmv8KNw/DkKgj/+HAUCAAAAAAAAAAAAAAAAAIB7fAFQcjZS"
const DENTRO := "eNrtnUFy4zAMBGf+/+k9pcqb1GZtChIJTPc9LveIEiGQDiUAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAeMVfZNu/km2fEoF/Jdt+egAvmokB+C3S/Z3ub/xz3Yf629kBhPv7U/9ZIXiJcP05ATg7ADs6ADs6gO86aQlcs28fwI9pPSsAV5Du73D9tgHY0QHY0QHYyQG4nJiif0AAFy90+wCuDvXmAfgu8I/WbxJAsr9vJlz/8ACc7b/iMieAVZFM/5q/bOtfFV3TAAqzy/PvH0DpzTPg8g8YAFe/fvMAHO1fUMI0roJKStgPF4p7v/T8/iFvfWTrd77/+He6A/7xxW6tfw7y9zZ/tx39H7z/nP5rqZo+zspq2BkB1HSyVhbDjgigqJWX7r/4ANgeQGE/t2Uz2NvBP1of/2x9/CP1le3/1y/pu7T80v0V7a/w63/b46KLv7P9jf+wAPDHn/sff/zxv+vt9ugGwE1VrxTt32cn3M6qH/+j+p+K9t85G+7331sObPd/vhzSEe2vL+fH68Eft17WANCh/lsu/xHL/w8//b7vFN4/AT7sf8zy/8sASJz+D/DXKWwqA0/yV7L/pr5YO//ieHr5148Oxn+0v/DHPzgBhQeAf+Ssd+Llxz9a/6YApCYHhT1u74CRLznav8fNbx79PPqj237h+nR9Fa4f3/NTuD4tD+Efrf9MAFJ0AMr2l9oHMPswyLcUkv2v7BWSRgTgwfocfFOm21O/7j+idfVXhX3X0V8SgNxaP/3gv/oApOgAhH9yAGrJ2iw/Rl+c/F1TCSk3AU0g2345AY0i215DDjd7JgFNJdv+rQQ0nXB9HX2Ww/ZAlAr++OOPP/74448//vjjjz/++OOPP/74BwSAP/74448//vgHFT6xS6H4sxUAf/zxx5+tQAAAAAAAAAAAAAAAAAAAS/wBj7Q7Xw=="
