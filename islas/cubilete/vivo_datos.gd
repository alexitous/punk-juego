extends RefCounted
## Donde va cada cosa que se mueve en Cubilete, y cuanto mide. Lo escribe islas/cubilete/mueve.py del generador: no se toca a mano

## el pie de cada ficha de domino, por su arista de delante, y hacia donde cae, en radianes: de la boca del cubilete al muelle
const FICHAS: Array[Vector4] = [Vector4(-31.200, 0.564, 7.400, -1.3764), Vector4(-32.820, 0.564, 7.662, -1.4168), Vector4(-34.438, 0.564, 7.940, -1.3624), Vector4(-36.033, 0.564, 8.326, -1.2971), Vector4(-37.579, 0.564, 8.876, -1.1681), Vector4(-39.081, 0.564, 9.539, -1.1422), Vector4(-40.557, 0.564, 10.258, -1.0825), Vector4(-41.993, 0.564, 11.053, -1.0275), Vector4(-43.375, 0.564, 11.938, -0.9582), Vector4(-44.681, 0.564, 12.932, -0.8715), Vector4(-45.898, 0.564, 14.033, -0.8055), Vector4(-47.047, 0.564, 15.205, -0.7505), Vector4(-48.129, 0.564, 16.439, -0.6942), Vector4(-49.140, 0.564, 17.732, -0.6349), Vector4(-50.073, 0.564, 19.082, -0.5712), Vector4(-50.920, 0.564, 20.488, -0.5016), Vector4(-51.673, 0.564, 21.947, -0.4403), Vector4(-52.349, 0.564, 23.443, -0.3856), Vector4(-52.947, 0.564, 24.971, -0.3586), Vector4(-53.472, 0.564, 26.527, -0.3041), Vector4(-53.922, 0.564, 28.105, -0.2471), Vector4(-54.294, 0.564, 29.704, -0.1857), Vector4(-54.573, 0.564, 31.322, -0.1527), Vector4(-54.758, 0.564, 32.953, -0.0889), Vector4(-54.860, 0.564, 34.591, -0.0311), Vector4(-54.885, 0.564, 36.232, -0.0036), Vector4(-54.830, 0.564, 37.873, 0.0494), Vector4(-54.706, 0.564, 39.510, 0.1012), Vector4(-54.513, 0.564, 41.140, 0.1532), Vector4(-54.244, 0.564, 42.759, 0.1797), Vector4(-53.897, 0.564, 44.364, 0.2396), Vector4(-53.473, 0.564, 45.949, 0.2954), Vector4(-52.975, 0.564, 47.514, 0.3208), Vector4(-52.414, 0.564, 49.056, 0.3672), Vector4(-51.800, 0.564, 50.579, 0.4087), Vector4(-51.133, 0.564, 52.079, 0.4277), Vector4(-50.421, 0.564, 53.558, 0.4630), Vector4(-49.659, 0.564, 55.012, 0.5150), Vector4(-48.833, 0.564, 56.430, 0.5402), Vector4(-47.953, 0.564, 57.816, 0.5820), Vector4(-47.034, 0.564, 59.176, 0.6140), Vector4(-46.080, 0.564, 60.513, 0.6267), Vector4(-45.103, 0.564, 61.832, 0.6457), Vector4(-44.109, 0.564, 63.139, 0.6564), Vector4(-43.096, 0.564, 64.431, 0.6738), Vector4(-42.028, 0.564, 65.677, 0.7254), Vector4(-40.917, 0.564, 66.886, 0.7561), Vector4(-39.784, 0.564, 68.074, 0.7654), Vector4(-38.651, 0.564, 69.261, 0.7520), Vector4(-37.543, 0.564, 70.473, 0.7131), Vector4(-36.496, 0.564, 71.737, 0.6503), Vector4(-35.526, 0.564, 73.061, 0.6051), Vector4(-34.608, 0.564, 74.422, 0.5752), Vector4(-33.726, 0.564, 75.807, 0.5564), Vector4(-32.865, 0.564, 77.205, 0.5481), Vector4(-32.000, 0.564, 78.600, 0.5689)]
## de una a la siguiente, y lo que mide cada una de alto y de grueso
const PASO := 1.641
const ALTO := 1.860
const GRUESO := 0.240
## a cuanto se queda la ultima de la caja de los pagares, en la que se apoya
const APOYO := 0.430
## el eje de la rueda de la suerte y hacia donde da
const RUEDA := Vector3(39.500, 5.150, 10.000)
const RUEDA_MIRA := -1.4508
## la caja de los pagares: su pie, hacia donde da, las bisagras de las dos puertas y el centro de cada punado de papeles, en su marco
const CAJA := Vector3(-31.400, 0.000, 80.400)
const CAJA_MIRA := 1.8208
const BISAGRAS: Array[Vector3] = [Vector3(-1.330, 0.250, 0.430), Vector3(1.330, 0.250, 0.430)]
const PAPELES: Array[Vector3] = [Vector3(-0.450, 1.670, 0.220), Vector3(-0.113, 1.789, 0.220), Vector3(-0.112, 2.028, 0.220), Vector3(0.225, 1.432, 0.220), Vector3(-0.113, 1.670, 0.220), Vector3(-0.225, 1.193, 0.220), Vector3(0.112, 1.908, 0.220), Vector3(0.675, 1.789, 0.220), Vector3(0.000, 1.551, 0.220)]
