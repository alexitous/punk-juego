class_name FichaPoder
extends RefCounted
## Lo que sabe hacer un personaje y la formula que lo resume en su puntuacion de poder, de 1 a 1000. Una sola para todos: jugador, marines, rivales y mandos.
##     poder = 478 cuerpo + 171 temple + 98 espadas + 98 armas de fuego + 49 fruta/10 + 105 dominio (0,5 + fruta/20)
## Cada parte va de 0 a 1. Resume, no multiplica: los talentos mejoran el dano, el aguante o las recargas, y por eso sube.
## Los pesos de las ramas estan en sus archivos (PESO): si se annade una quinta, los mil puntos se reparten entre todas. Con ellos, un punto gastado sube lo
## mismo en cualquiera. Cuanto mas hay que aprender, menos llena de todo quien juega (99 puntos de 172): por eso el cuerpo pesa casi la mitad.

const CUERPO := 680.0          ## la vida y la fuerza que da el nivel
const FRUTA := 70.0            ## llevar una fruta de nivel 10 sin saber usarla
const MEDIA := 0.5             ## parte del dominio que cuenta aunque la fruta sea de las flojas
const NOVATO := 3.2            ## el cuerpo de alguien de nivel 1 vale lo que cuatro de los cien niveles

## hasta que puntuacion llega cada grado
const GRADOS := [[10, "Raso"], [70, "Cabo"], [150, "Sargento"], [300, "Capitán"], [499, "Comandante"], [699, "Mariscal"], [799, "Almirante"], [949, "Emperador pirata"], [1000, "Dios"]]

var nivel := 1
var corpulencia := 1.0         ## 1: cien de vida y pegada de jugador a nivel 1. Un marine raso, con menos de la mitad de cada, 0,24
var ramas := {}                ## rama -> lo que sabe de ella, de 0 a 1. La de la fruta es cuanto domina la suya
var fruta := 0                 ## nivel de su fruta, de 1 a 10. 0: no tiene


## La de quien juega a ese nivel, con esa fruta y los puntos repartidos entre la fruta y otras dos ramas. Para medir la experiencia
static func de_jugador(n: int, fruta_: int) -> FichaPoder:
	var f := FichaPoder.new()
	f.nivel = n
	f.fruta = fruta_
	var quedan := n - 1
	for r: Script in [RamaFruta, RamaTemple, RamaEspadas]:
		var pone := mini(quedan, Ramas.caben(r))
		f.ramas[r.ID] = float(pone) / Ramas.caben(r)
		quedan -= pone
	return f


func cuerpo() -> float:
	return corpulencia * (nivel + NOVATO) / (Talentos.NIVEL_MAXIMO + NOVATO)


## De donde sale la puntuacion: [nombre, puntos, los que podria tener], en el orden en que se ensena
func partes() -> Array:
	var k := 1000.0 / total()
	var r := [["Cuerpo", k * CUERPO * cuerpo(), k * CUERPO, &"cuerpo"]]
	for rama: Script in Ramas.TODAS:
		var peso: float = rama.PESO
		var sabe: float = clampf(ramas.get(rama.ID, 0.0), 0.0, 1.0)
		if rama.ID == Autoria.FRUTA:
			var con := FRUTA * fruta / 10.0 + peso * sabe * (MEDIA + (1.0 - MEDIA) * fruta / 10.0) if fruta > 0 else 0.0
			r.append([rama.CORTO, k * con, k * (FRUTA + peso), rama.ID])
		else:
			r.append([rama.CORTO, k * peso * sabe, k * peso, rama.ID])
	return r


static func total() -> float:
	var t := CUERPO + FRUTA
	for rama: Script in Ramas.TODAS:
		t += float(rama.PESO)
	return t


func poderio() -> int:
	var s := 0.0
	for p: Array in partes():
		s += p[1]
	return clampi(roundi(s), 1, 1000)


static func grado(puntos: int) -> String:
	for g: Array in GRADOS:
		if puntos <= g[0]:
			return g[1]
	return GRADOS[-1][1]
