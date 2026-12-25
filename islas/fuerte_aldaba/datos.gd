extends RefCounted
## Medidas de Fuerte Aldaba. Lo escribe /root/punk-escenario/junta.py junto con las mallas y los mapas de luz: no se toca a mano.

## la cuadricula por la que se anda: x, z de la esquina, ancho y fondo en metros, y el lado de cada celda
const SUELO := [-120.0, -112.0, 240.0, 248.0]
const CELDA := 0.5
## barrio -> [nombre, x0, z0, x1, z1, primera textura del suelo, segunda]
const BARRIOS := {
	"fuerte_aldaba": ["Fuerte Aldaba", -120.0, -112.0, 120.0, 136.0, "tierra", "losa"],
}
## campo que se pierde alrededor y mar abierto: x0, z0, x1, z1
const FUERA := []
const MAR := [[-1020.0, -1012.0, -120.0, 1036.0], [120.0, -1012.0, 1020.0, 1036.0], [-120.0, -1012.0, 120.0, -112.0], [-120.0, 136.0, 120.0, 1036.0]]
const NIVEL_DEL_MAR := -0.25
## sitios con nombre: x, z. El primero, el muelle
const LUGARES := {"muelle": [0.0, 119.0], "arco": [0.0, 95.0], "guardia": [0.0, 72.0], "cocinas": [20.5, 44.0], "balas": [-18.5, 17.5], "patio": [0.0, -19.0], "aldaba": [3.0, -37.0], "despacho": [22.0, -29.0], "barracones": [-22.0, 78.0], "campo": [31.0, 74.0], "huerto": [24.0, 88.0], "taller": [26.0, 8.0], "pinar": [-28.0, 44.0], "poterna": [-83.0, -13.0], "levante": [72.0, -14.0]}
## lo que se mueve: trozo -> [eje, radianes por segundo, metros que se mece]
const MOVILES := {
	"fuerte_aldaba_movil0": [[0.000, 1.000, 0.000], 0.000, 0.040],
	"fuerte_aldaba_movil1": [[0.000, 1.000, 0.000], 0.000, 0.040],
}
## casas, muros y cajones: centro x, z, media anchura, medio fondo, giro y alto
const CAJAS := [
	[-105.953, -10.231, 12.649, 0.850, 0.554, 40.000],
	[-86.433, -21.993, 10.719, 0.850, 0.528, 40.000],
	[-67.576, -31.296, 10.839, 0.850, 0.389, 40.000],
	[-47.247, -38.474, 11.262, 0.850, 0.291, 40.000],
	[-23.662, -43.910, 13.482, 0.850, 0.173, 40.000],
	[23.662, -43.910, 13.482, 0.850, -0.173, 40.000],
	[47.247, -38.474, 11.262, 0.850, -0.291, 40.000],
	[67.576, -31.296, 10.839, 0.850, -0.389, 40.000],
	[86.433, -21.993, 10.719, 0.850, -0.528, 40.000],
	[105.953, -10.231, 12.649, 0.850, -0.554, 40.000],
	[0.000, -44.050, 12.650, 0.850, 0.000, 1.350],
	[0.000, -47.600, 10.300, 0.850, 0.000, 28.000],
	[6.808, 56.100, 6.901, 0.340, 0.939, 1.900],
	[13.101, 60.707, 6.901, 0.340, -2.203, 1.900],
	[5.908, 38.800, 4.042, 0.340, 2.545, 1.900],
	[-1.192, 33.976, 4.042, 0.340, 2.545, 1.900],
	[-7.216, 29.882, 2.742, 0.340, 2.545, 1.900],
	[9.216, 31.618, 2.742, 0.340, -0.597, 1.900],
	[3.192, 27.524, 4.042, 0.340, -0.597, 1.900],
	[-3.908, 22.700, 4.042, 0.340, -0.597, 1.900],
	[-11.902, 3.335, 4.182, 0.340, 0.883, 1.900],
	[-7.098, -2.508, 2.882, 0.340, 0.883, 1.900],
	[-5.051, 7.284, 2.882, 0.340, -2.259, 1.900],
	[-0.247, 1.441, 4.182, 0.340, -2.259, 1.900],
	[8.181, 76.724, 3.279, 0.340, -2.094, 1.900],
	[9.304, 70.360, 3.279, 0.340, -1.396, 1.900],
	[0.000, 62.553, 3.279, 0.340, -0.000, 1.900],
	[-6.073, 64.763, 3.279, 0.340, 0.698, 1.900],
	[-8.181, 76.724, 3.279, 0.340, 2.094, 1.900],
	[24.054, 53.765, 3.607, 0.340, -2.793, 1.900],
	[30.734, 42.195, 3.607, 0.340, -1.396, 1.900],
	[27.180, 36.039, 3.607, 0.340, -0.698, 1.900],
	[20.500, 33.608, 3.607, 0.340, -0.000, 1.900],
	[-14.946, 27.265, 3.607, 0.340, -2.793, 1.900],
	[-8.266, 15.695, 3.607, 0.340, -1.396, 1.900],
	[-18.500, 7.108, 3.607, 0.340, -0.000, 1.900],
	[-25.180, 9.539, 3.607, 0.340, 0.698, 1.900],
	[-28.734, 15.695, 3.607, 0.340, 1.396, 1.900],
	[-22.054, 27.265, 3.607, 0.340, 2.793, 1.900],
	[-6.600, 97.000, 1.250, 1.250, 0.000, 9.000],
	[6.600, 97.000, 1.250, 1.250, 0.000, 9.000],
	[-7.000, 118.900, 0.740, 0.500, 0.300, 1.300],
	[-15.407, 100.959, 12.896, 0.350, 3.050, 0.900],
	[-33.851, 95.718, 6.794, 0.350, 2.509, 0.900],
	[-44.442, 79.320, 13.268, 0.350, 1.960, 0.900],
	[-49.929, 59.270, 7.730, 0.350, 1.628, 0.900],
	[-48.502, 37.454, 14.216, 0.350, 1.439, 0.900],
	[-48.104, 19.047, 4.768, 0.350, 1.889, 0.900],
	[-56.990, 9.255, 9.333, 0.350, 2.514, 0.900],
	[-75.367, -0.039, 11.634, 0.350, 2.801, 0.900],
	[-88.899, -6.403, 3.478, 0.350, 2.368, 0.900],
	[-92.799, -13.043, 4.336, 0.350, 1.889, 0.900],
	[90.677, -10.650, 7.304, 0.350, -2.102, 0.900],
	[73.576, 0.829, 14.201, 0.350, -2.776, 0.900],
	[54.565, 11.196, 8.000, 0.350, -2.401, 0.900],
	[47.522, 22.323, 6.101, 0.350, -1.781, 0.900],
	[48.188, 38.436, 10.521, 0.350, -1.386, 0.900],
	[49.928, 56.821, 8.032, 0.350, -1.595, 0.900],
	[47.246, 73.342, 8.816, 0.350, -1.856, 0.900],
	[40.861, 88.221, 7.482, 0.350, -2.118, 0.900],
	[33.256, 97.100, 4.380, 0.350, -2.556, 0.900],
	[16.013, 100.737, 13.536, 0.350, -3.055, 0.900],
	[2.864, 109.688, 8.155, 0.350, -1.573, 0.900],
	[5.224, 117.506, 2.749, 0.350, -0.016, 0.900],
	[8.287, 120.000, 2.130, 0.350, -1.571, 0.900],
	[-0.024, 122.431, 7.991, 0.350, 3.139, 0.900],
	[-8.311, 119.977, 2.111, 0.350, 1.560, 0.900],
	[-5.224, 117.506, 2.749, 0.350, 0.016, 0.900],
	[-2.881, 109.802, 8.042, 0.350, 1.575, 0.900],
]
## torres, troncos, farolas y barriles: centro x, z, radio y alto
const CILINDROS := [
	[-10.150, -8.850, 0.920, 3.000],
	[10.150, -8.850, 0.920, 3.000],
	[-10.150, -29.150, 0.920, 3.000],
	[-15.600, -42.400, 0.780, 2.000],
	[-19.267, -41.700, 0.827, 2.120],
	[-22.933, -41.000, 0.780, 2.700],
	[-26.600, -40.300, 0.749, 1.920],
	[-30.267, -39.600, 0.820, 2.600],
	[-33.933, -38.900, 0.811, 2.080],
	[-37.600, -38.200, 0.780, 2.000],
	[-5.600, 118.900, 0.270, 0.600],
	[5.600, 118.900, 0.270, 0.600],
	[7.000, 118.800, 0.420, 0.400],
]
## toldos: solo paran a la camara. centro x, z, media anchura, medio fondo, desde y hasta que altura
const VUELOS := [
]
## un octeto por celda, por filas y comprimido: por donde anda un cuerpo con medio metro de hueco, y esas celdas mas su orilla
const ANDA := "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"
const DENTRO := "eNrt3dtuIzcQRdHS//90ggATIEDGY/eFrDpc+9GQL+Aym2zKlqokSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZIkSZKkL/v83arP0nLaz3XfD+T2srd9KbeWfciXck/Z30Ddykg3oK33fCHvvhz/M/yfBRn/1bK/Pr6El/LClfblCzLkTba7YRm/OnF/fbQBL+JnzyzazFvET9o2uiAzfn7iVmtYxPePLmb4Ir56eDEqisG4iONxEafbMj4AF3E87uHEn2OCi5guYbqE4SKmSxguYrqnCCNNJt40goST5+6Aqwbce6PnMm3ZJQwXMd2jhIElE7OKFgaVDEwpWZhQtDCeZGA2ycJckoWZRAsDSQamkSxMIloYQzIwg2Rh458sbOyjhQ18MrBRTxY24tHChjsa2GBnAxtrvuKrphsso81X7o/U9ITDeGcfYBlw55Oa6ws4m5cvX83lBRzOy5fv9mF59nFH8Y548bCHH3iWb3/gxx94FK8lON0XcDYv4HBewOm+gLN5Aaf7As7mHQBceJOJC66rNNypxEU3mbjgJhMX3WTigmu7BTdJuOimENcQ3hob3mDczcQjeCsh62wwbqfdVtFNIW5+da7E8AbjLhXuzFvRHb63qvgcQRKOnNJ1TCcuvnVSeAkn8dZ5vTZ49lVRwI6Zo4Wr/69AFWC8hPGeBmztdZiFd6hw4U0GxhsNbOmNFq7+vwVQbwD390V6R7i9L89bwN19ad4Dbu7L8h5w85eGJXkTuLcvx2hfjNG+FO8DN/ZleN/3BxO9+A707XtOjfABYL58+UY8keRJQcB8+eKd6lt8AfOdfIEuvtkLcPEN32EV3uwddPENv0Mqvtl3wMU3/ISj8GafYBXf8BPK4jvG9/eP/eKrFN9B0/f/Hv+nr1F8J12e//sp3/kChXfU8vvvZ1Xt/McVdu9tr368dPMN2D7Xlb0Z3zm3R7VyCrPbcPtbgLNPNxZOYXpbTq+WTWF6e04nV01hertOn9dMYXrbnl1YM4XxbXv2qFZMYXzbfP19TrrvN4Hv/Dz4NvJenMLFd4zv28D8NvteEgY8yPddYIDbfa8IF99Bvi/eKQHs4PveFAbYghdwuu8F4eI7yfcdYIRtfH8szHeY76f4Rvv+8HTZAjzO9/HXsmTYy9cFGi9fvnz58p3vC3iwrwkc7esCzZcvX7yT48iXL1++fPny5QuYL1+8fPnyxct33x/Z8R3n61XsXJ/5jvUtvsm+33k9/+I71beexeU7av298kOBbORbX0NZf2f7vvEGDSDdH/Gde9gBsotvvXIzDLKJr7epO+4CXXxjfOulGc2xhe9bvHxb+HoNyuPW3+Ib41vvzWiO+31ffRsP7fZ99Ttx7Lj+ehOzHN96dUZz3OK75Rtp0bD/4Rt5l9jZvrVwv8Vxue9KXr6Nnz/iO8+3bj+Ab2Pf1bx8lwLjjfYty2+yb9leHb6BLr588fLlewQww2hfhN2A+fLlOxeYL1+8LtB8D5jA+KJ96TUE5suXb0PfWu3LriGw6XvAITTf1Ans7sgExtvVt0zfo4EdPvPFOxbY9LXD4tvbtzy1bwLj5cv3aGBk0b7EsoGB8dVYX17RwLT4aiwwK74a64sqGhgUX40FxsRXY30pRQMz4quxwISifQHx1VhgPHw1FhhONDCabGEw0cBYsoGpRAsjiQYGEi1MIxkYRRfgLz7t+q8MiDbCL/hCaAT8uC+BVsBP+xr/5G2WsY8GNvLJwIY90NkY50kbzUBq45ZHbYAyqY1GtrCx4Cu+4iu+4iu+fPnyFV/xFV/xFV/x5Su+4iu+4iu+4stXfMVXfMVXfMWXr/iKrzrI+i9vvgrAhXyCLl++4iu+4itJkiRJkiRJkiRJkiRJkiRJkiRJ6/oLeE/8Nw=="
