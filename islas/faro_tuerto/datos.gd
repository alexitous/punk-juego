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
const LUGARES := {"muelle": [4.0, 55.6], "llegada": [3.4, 29.0], "puerta": [3.3, -7.4], "escalera": [14.0, -5.0], "trasera": [1.0, -30.0], "rompiente": [-17.5, -19.5], "charcos": [-27.0, -3.0], "casa": [-17.5, 13.0], "boya": [27.5, 11.0], "grieta": [17.6, -25.2]}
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
	[-31.092, 13.752, 2.910, 4.104, 0.100, 6.400],
	[-29.248, 6.259, 1.896, 1.822, 0.500, 3.400],
	[-25.700, 13.000, 2.900, 2.600, 0.000, 2.950],
	[-21.900, 15.000, 0.850, 0.250, 1.571, 0.850],
	[-22.800, 19.200, 2.296, 0.100, -2.962, 1.750],
	[-25.600, 9.880, 1.150, 0.310, 0.000, 0.950],
	[-9.600, 34.600, 0.780, 0.450, 0.500, 0.900],
	[13.600, 34.000, 0.780, 0.450, -0.700, 0.900],
	[-1.600, 33.200, 1.600, 0.170, 0.120, 2.700],
	[10.600, 29.400, 1.900, 0.500, 0.350, 1.400],
	[-7.561, 26.954, 1.357, 0.605, -0.350, 1.420],
	[15.071, 17.683, 1.512, 0.575, 0.550, 1.450],
	[-8.587, 11.630, 1.345, 0.417, 0.300, 1.420],
	[9.430, 2.463, 1.325, 0.509, 0.450, 1.420],
	[-11.400, -3.578, 1.332, 0.595, 1.150, 1.400],
	[16.867, -10.619, 1.546, 0.509, 1.850, 1.450],
	[10.367, -15.698, 1.005, 0.758, 1.900, 1.700],
	[6.237, -26.329, 1.523, 0.903, 0.900, 1.900],
	[-8.976, -29.343, 1.474, 0.594, 0.500, 1.420],
	[-16.623, 3.016, 1.353, 0.402, 1.400, 1.420],
	[27.020, -4.613, 1.377, 0.575, 1.300, 1.420],
	[-20.694, -12.447, 1.287, 0.570, 0.150, 1.440],
	[12.079, -23.893, 2.412, 1.071, -0.720, 3.300],
	[-28.824, -17.024, 2.987, 2.367, 0.500, 5.600],
	[-22.431, -24.509, 2.226, 2.047, 1.100, 4.200],
	[-12.150, -36.508, 1.910, 2.101, 0.200, 3.800],
	[22.640, -28.225, 2.419, 1.961, -0.600, 5.200],
	[12.271, -35.247, 2.052, 1.475, 0.200, 4.000],
	[33.093, -11.289, 1.914, 2.460, 0.200, 3.800],
	[28.503, 20.766, 2.155, 1.756, 0.700, 3.400],
	[-15.602, 37.887, 2.087, 1.557, 0.300, 3.000],
	[-4.200, -36.800, 1.075, 0.275, 0.350, 3.000],
	[25.625, 6.982, 1.066, 1.218, 2.200, 1.900],
	[26.747, 6.165, 0.400, 0.650, 2.200, 2.600],
	[20.286, 27.497, 1.504, 0.961, 0.750, 0.950],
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
	[-19.400, 7.000, 0.140, 7.600],
	[-22.200, 9.900, 0.314, 0.807],
	[-22.000, -14.600, 0.420, 1.500],
	[7.400, 21.600, 0.150, 3.300],
]
## toldos: solo paran a la camara. centro x, z, media anchura, medio fondo, desde y hasta que altura
const VUELOS := [
]
## un octeto por celda, por filas y comprimido: por donde anda un cuerpo con medio metro de hueco, y esas celdas mas su orilla
const ANDA := "eNrtnduOpDAMBe3//+mVZrUrYLgkwUDsU/U6gqZO557QYwYAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAsMD/om2/RMteN4L/opIBLCxdL4CFpe8j0eodyVcPwFtQ93dx/aIBeDvi+vL+BTNwlw7AXToAd+0Alk6CAayF5ALY2KhVga2LWiOwNpFrBdcmF6r1AvD2tr/kmlB3Qa8VgEf4u5r+ryvl9EsE0N/PHVcEjRn/yjR3IzAy39uIZg7Ab1AhANcOwD0kgLQDAQ8JIO1AyD0igKQjQQ/QTzwZ9EcppV9wQWjIpI7/qEeNAG5YiPnHXpsvgNCyk8//aqW0egE4u7ThPtn9T6/N7O/v+PvU9tcxXPsnDKB5m+vCP2cB6Njma/DP1gc2zFzb/fONAZo3shr7/2QB+Bf+Pqt+0zmXVv2TG03b57/k77P6N63/NZb++f1jFvK6D4VME0DUUuaAv6fWbwsA/6kDCFzQP/67V/bPvR0i7u/4K/t/aK3sv/jsNPqRaSX1t0j/CRqAwa8M/7jin8rfdf2De4vtK3Up/MsNgAKOs+n4FxwBi+vjjz/+D7T6luUw3CPdfmfRKubfW7espr+r+vdeMsf619EzD1X/dOufx4Xh+U7ye/+zyiDg/8FwaJLlj5/HeH84uFP1viwAbwdgk/kfVYCH4th8Fv5zdwBPBTDT+YcPW/85zn+8vBQwk/7vnuDBpd7pTj/sjQReLQ42Kdr+7+0D5fKPLxwp/U3bv37z99oeqHjrn/412LL+hj/+wvqK/s90c3O//PP0V3524/pF/vTG9au8pfHfebrwlc40+nHFIU3l33usR9v+Wev+S52/7oxv1nGfuH7gqx34s+jDmg9zXvyT6b8RgJl0AKbtb5Y+gPGQLAV3pvQF9Ft/97Gqfuvv1pbVbysBhfWb5m/e2U5arQD6172VAti7j+kEkF/fAr7/tM1fSAHw3PqxEwHDXzkAS8rN7d1/e6iWl5v+tn67rkICtv03AXlOtwQk0NkwWLUEulpGq8PA4pcVo+9cnNXD5er9YAJWF237jhGRaAImgbr/6fDAlDPAH3/88ccff/zxxx9//PHHH3/88ccf/8oB4I8//vjjjz/++OMvMvAV3grHn6Mg+OPPUSAAAAAAAAAAAAAAAAAAABjjD2AzNeI="
const DENTRO := "eNrtnctuwzAMBJf//9M9FXBTxPCDtkjuzDktOmtJpmillgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAABgS/zibb/F294lgtjF2356ABtNxwDiEO7+4e4f5vojA4gzmOvb+4/LIMI6gAjrACK8AwjvACKsA4iwDuBTxy2Be/btA/hrYjcHIgN3/zDR//55m13fqADOj/JRU+CGvvoHcGWV2x8JNgv/t19gc9/rH0B4B5BT8fQNIKfka+ufU/M2rQPiUcz1ywcQYR1AePsnrfJNA7gq4umf85Nt/bOia+qfmF3LAPLmTkv/1MkzzF9Nj4nevH7nHpNNWvz/D4B2/gklzJHDwUUDSClh+1aBKZuYvtuAWOMfZfWP+Dwyhopc/Zf8o+3oP7H/qf5MNKePs/ex2gMgp5N10T9a62/+/EuHQgb5X1wAlgeQ2M9tOQFiOfhb6+PvrY+/pb68/T+6xT1afu7+svaX+fV/bLno4h/e/oH/sADwx5/5jz/++D+1uy3dAHio6pWs/fuchFtZ9eNfqv8pa/+Vd8P1/murgeX+C8qhEu2vzwBeveKVHv++PABUzf/lBeDjxlPEf9Hsr3H8YemTsAoDAH9P/b9BLCiDKvnL2X9RX6ydf3I8vfzzRwfj39pf+ONvnIDMA8Df8q5X8fLjb62vxxR77P1ftzfQL/7Vx5UrX6XJHyz93ku/zPVlrv92AOY9L3d/86YPW37rAMz9JesAJOsA5O0vtQ9g9rswD0nM1T/2jYjJLwN2nflPB2Dnr6b+af8Rrat/yquf+o7/hAC6v/vPePV7JgDJOgDh7xyAWnLpLj9HP6UOiObvfr+5+1d/bjU/pHkJmNlfTkCj8LaX5G1/KgFNxdv+UAKajrm+JHf/vUDkCv74448//vjjjz/++OOPP/74448//vgbBIA//vjjjz/++BsVPraPQvHnKAD++OOPP0eBAAAAAAAAAAAAAAAAAAAu8QN83Ts/"
