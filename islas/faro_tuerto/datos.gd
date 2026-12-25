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
	[-31.089, 13.715, 3.093, 4.322, 0.100, 6.600],
	[-29.255, 6.259, 1.891, 1.820, 0.500, 3.400],
	[-25.700, 13.000, 2.900, 2.600, 0.000, 2.950],
	[-21.900, 15.000, 0.850, 0.250, 1.571, 0.850],
	[-25.600, 9.880, 1.150, 0.310, 0.000, 0.950],
	[-9.600, 34.600, 0.780, 0.450, 0.500, 0.900],
	[13.600, 34.000, 0.780, 0.450, -0.700, 0.900],
	[-1.600, 33.200, 1.650, 0.170, 0.120, 2.700],
	[10.600, 29.400, 1.900, 0.500, 0.350, 1.400],
	[7.000, 31.200, 1.050, 0.130, -0.200, 1.700],
	[-7.561, 26.954, 1.357, 0.605, -0.350, 1.420],
	[13.871, 16.483, 1.512, 0.575, 0.550, 1.450],
	[-8.587, 11.630, 1.345, 0.417, 0.300, 1.420],
	[9.409, 2.419, 1.325, 0.556, 0.450, 1.420],
	[-11.400, -3.578, 1.332, 0.595, 1.150, 1.400],
	[16.828, -10.608, 1.546, 0.548, 1.850, 1.450],
	[10.367, -15.698, 1.005, 0.758, 1.900, 1.700],
	[6.237, -26.329, 1.523, 0.903, 0.900, 1.900],
	[-8.976, -29.343, 1.474, 0.594, 0.500, 1.420],
	[-16.623, 3.016, 1.353, 0.402, 1.400, 1.420],
	[27.020, -4.613, 1.377, 0.575, 1.300, 1.420],
	[-20.694, -12.447, 1.287, 0.570, 0.150, 1.440],
	[23.634, -16.578, 1.331, 1.075, 0.400, 1.420],
	[-32.996, -9.366, 1.841, 0.937, 0.300, 0.600],
	[19.488, 7.208, 1.757, 1.031, 0.500, 0.620],
	[-14.458, 19.003, 1.267, 0.895, -0.500, 0.550],
	[6.458, 12.171, 1.648, 0.813, -0.400, 0.580],
	[-14.810, -9.004, 1.367, 0.891, 0.900, 0.560],
	[-25.312, 27.446, 1.732, 1.065, 0.800, 0.640],
	[26.465, 14.860, 1.467, 0.851, -0.800, 0.580],
	[27.482, -19.769, 1.200, 0.908, 0.900, 0.600],
	[-1.590, -33.190, 1.431, 0.765, 0.150, 0.600],
	[15.527, -31.615, 1.077, 0.670, 0.700, 0.580],
	[-20.978, -21.774, 1.619, 0.877, 0.820, 0.620],
	[8.492, -30.954, 1.185, 0.743, -0.300, 0.580],
	[-18.089, 30.787, 1.121, 0.661, 2.500, 1.725],
	[12.116, -23.912, 2.371, 1.076, -0.720, 3.300],
	[-28.816, -17.022, 2.987, 2.366, 0.500, 6.200],
	[-25.345, -18.361, 1.635, 1.482, 0.850, 3.285],
	[-12.338, -36.711, 2.129, 2.417, 0.200, 4.200],
	[-14.861, -35.666, 1.219, 1.415, -0.150, 2.248],
	[22.921, -27.763, 2.336, 1.785, -0.600, 5.600],
	[25.185, -25.788, 1.367, 1.278, -0.250, 2.528],
	[11.947, -35.639, 2.205, 1.577, 0.200, 4.200],
	[9.479, -34.633, 1.374, 0.904, -0.150, 1.891],
	[33.042, -11.491, 1.817, 2.210, 0.200, 4.400],
	[28.738, 20.636, 2.051, 1.891, 0.700, 3.600],
	[26.682, 22.829, 1.336, 1.226, 0.350, 1.532],
	[-15.734, 38.098, 2.063, 1.502, 0.300, 3.200],
	[-18.067, 39.115, 1.249, 1.030, -0.050, 1.569],
	[-4.200, -36.800, 1.075, 0.275, 0.350, 3.000],
	[25.625, 6.982, 1.066, 1.218, 2.200, 1.900],
	[26.650, 6.236, 0.360, 0.550, 2.200, 2.600],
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
	[-1.200, 17.800, 1.270, 1.420],
	[-13.600, -26.800, 1.220, 0.580],
	[13.700, -27.200, 0.100, 4.500],
	[9.000, 36.200, 0.160, 4.400],
	[-22.000, -14.600, 0.420, 1.500],
	[7.400, 21.600, 0.150, 3.300],
]
## toldos: solo paran a la camara. centro x, z, media anchura, medio fondo, desde y hasta que altura
const VUELOS := [
]
## un octeto por celda, por filas y comprimido: por donde anda un cuerpo con medio metro de hueco, y esas celdas mas su orilla
const ANDA := "eNrtndt2rSAMAMP///R56OqpewsIETSXmce22jUBQwh2VwQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA4ED5Ibf9kVz2eUPwXzRlAA6WJV8ADpalToqs15LP4p9UP7t/TTWNf2ukk/iXMf/fxSGxf8iJ0BQ8fTFkAKoj3Bz1cAEoo0jMABwFh/XjBODT7zoAwZJgN+NVV79QARhc8MKug916N34A/qb0pX7Elshh3Oce/b8Cwbf/7Na3UgsGGH6FfwmwDk7kvaN+lG3xRN4/XREgAOdN3VUAujvDqJuer/TfukFw/b/1MUQAyg0IAAGo3yNZAFzvBUq5GwDXm6FyF9+bwbIJR/t99VPuOgADG/2TSbAJoPBIFwB9vgipP5ExSl7/z5ZSKP2PC6VfFPvPfr0rm7c59RRD6X92e51OgPKEv9k1YOiMe8xf+i3CYnjsB+bB9Q3k4oDM8Mxf4e+tCho4xhz391cFDrzZNbX+OwtAecO/WNUfOvEc1e/cyOya/5B/sepfRDF7SyD/kbdaBvsfYj8Aukb2aAS6v8FBAK4e7jsJwIG/rPA3HgDFOd7AWedQNexj9m87DHk/ANpzvCD+E291ZPXfS059MfJq6JuDbsBfN2Rp/WWlv4EEoBwy/NdNf1f+Ja//4tXCxp/IvTT8Zgog7ZCl9A9YASfXxx9//DdkffHyNuCWZX9yagXzn322JKZ/yeo/e4mN/pe0zzhvbG28+Lcnw/5F8n3/3sOQwP+pcqj6wQjvn388VA62nrb3j/+eCMDx/rXUY/EBWNzu+/5tBX8rx9+7p/9nfMVK9/drSPavcbUCUcxMgN3Z31rzu7US7Gj1eviQ0HKMQ463H97vjLmz73xb3Sty49//tmbmuPSXNZ0vr/4jVZ7v9Kfr7ShPlQNl/9GrxfwHJK+vdKq9AIkXgKndQHh/ye0v0g2AxPZv3smo/3zrRwb+sqVdKrsfc32xbHL2T+Sw0e2Aq9pndlt3XS17qv3mi7pbqdLLg3+VxpT+rhoezR8Joj8QgOBtr+UvQXnb9s6X8cG6nrs7/da7Hs/50/LPHIDge1783eo/EQCR1AEQ6/6hP+tgSSWojpB4YcUJj2P91Wd87vR3+AfR174rFkd/Yo/n1F+WrXPeA3C3t+fVX261vfzry41MV71OxGEAFNngt4b2/68PdbVe/Qpx6q8p9qP4y60VwL++TPRx+6cG4pf5de5UAopvulXt1eiH4MbWR6JFYGpBlDgoml8Si6kNkUSkpHvulRGQuOS2H4iAxCe5vhj/LPu3ywPJHAP88ccff/zxxx9//PHHH3/88ccff/zxjxwA/PHHH3/88ccff/yTFL6Jj8Lx51UQ/PHnVSAAAAAAAAAAAAAAAAAAANDxDyBRM78="
const DENTRO := "eNrtnUmS20AMBAv//7RPjqBliSJ7EQFU5nEWxWT1DrZGEgAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAcib942x/xtneJIE7xtu8ewEHTMYC4Av74o+8p39f/k+r7r/fL4WNLe3SEj4IeIyGGcNRXxwButnm3AGLYPwwHv5oNgdfmdZsF5+zLB/C5a1sEECuo7j8dQ3X9y2ffZgHELf+zn6s8+G/4txoCF4q9n/RVP4CRWe68J9gsfOcVE4N1v34AYR5AEMB8AM4jIIpfkohNmOunD2DJea9wALGdTv5DibUqdg9ViFsEMNdryvvPDptW+jd+L7d/7PU/lhRb6V+vEGbuALHE//ML/VtTLrz0nZcLz/zTToHTE/i952S1t71f/KutgUu2sHV3gUsOMXWPAfGMf6TVv+KzpQ8laf0f+UfZ3n/j/JP+meiSOk4M+Udp/+Off/VGaMIAlpTyom4HmLjVErMTQIUAvv7I1wBS+2+p8JZZA6cuddX3j+fB31off0t9efuneI/QcJOZ+svaX+btv226qOIf3v6Bf7MA8Mef8Y8//vjvOt2mLgBs2vVK1v4LbhIl8jevf7X2v3Bjy8P/ydXwef9ndwOP+z+wHUrzH5IuPb9e1cxvR5vk0AGOr69s/tsngH/zfVl4kvjvn+PebxBTXH/4wehP+fj/0AEcl78E/srCQ9vATP5y9n+oLlbOf/iiZwf/me/27/9jT9U7jf/bvy3z+c/UX6n9tyfwcha2C+D15O3bAbo763yr1LzNVerDwlY/6NXtt5CW89f4G/9atP7UsKmi/uXtfwb+Z9XLBlvf1Yeacjv/HZdguk/9rc595vpUfWWub1/zlrn+7wLIWvIQ/tb6vwlAsg5A3v7Kz0zFq7z89wDGu4la+A/fFeqi37vz47/pyY+sAvj/dWQUwLvXUMEAhle6KK2vyZUuiuvf/tzHr9tDqWoAjq2P/9oAVJJltx1VlSVbQFVm8vSv+kwVP6R+CZjZDyegTji7DyQgOSegrnjbX0pA3THXV/rPcng0ELmCP/74448//vjjjz/++OOPP/74448//gYB4I8//vjjjz/+Rhsf20eh+HMVAH/88cefq0AAAAAAAAAAAAAAAAAAAEP8AcS3OkQ="
