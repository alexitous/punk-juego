class_name Escalafon
extends RefCounted
## A quien manda la marina: gente a la altura de quien juega. Cada marine que vuelve trae el nivel que le toca. Los rasos, un poco por debajo del suyo; y en
## cuanto sabe pelear, uno de ellos puede ser un mando: un cuerpo como el de quien juega y su arma bien aprendida. Sin experiencia (las pruebas, el
## entrenamiento o el nivel 1) son los rasos de siempre.

const RASO := 0.8              ## nivel de la tropa, en partes del de quien juega
const MANDO := 0.6             ## y el de un mando
const DESDE := 6               ## nivel de quien juega desde el que viene alguno
const TOCA := 0.5              ## probabilidad de que lo sea quien vuelve, si no queda otro en pie
const VIDA_MANDO := 100.0      ## la de quien empieza, antes de lo que da el nivel
## El primer talento de cada arma la pone a la altura de una fruta, porque quien juega la deja para empunnarla. Un mando no deja nada: le llega solo una
## parte, que crece hasta entera en ese nivel suyo
const MANO := 0.3
const MANO_ENTERA := 50.0
const ORO := Color(0.90, 0.62, 0.12)      ## el panuelo de un mando


## Le pone a ese marine el nivel y lo aprendido con que vuelve. Se llama con el arma ya en la mano
static func prepara(m: Marine) -> void:
	if m is Pirata:      # los piratas ya vienen con lo suyo
		(m as Pirata).se_prepara()
		return
	var suyo := m.humano.talentos.nivel if m.humano != null and m.humano.talentos != null else 1
	var ficha := Islas.ficha(Escenario.actual.datos.id) if Escenario.actual != null else {}
	var de_aqui: Vector2i = ficha.get("nivel", Vector2i.ZERO)
	m.nombre = ""
	if de_aqui != Vector2i.ZERO:      # fuera de Albada la tropa es la del sitio, llegue quien llegue. Si alguien la manda, viene de vez en cuando
		m.mando = m.manda or ficha.has("cabo") and not _hay_mando(m) and randf() < TOCA
		if m.mando:
			m.nombre = ficha["manda" if m.manda else "cabo"]
		pon(m, de_aqui.y if m.mando else randi_range(de_aqui.x, de_aqui.y), ficha.get("aguanta", 1.0))
		return
	if suyo <= 1 and m.talentos == null:
		return
	m.mando = suyo >= DESDE and not _hay_mando(m) and randf() < TOCA
	pon(m, roundi(suyo * (MANDO if m.mando else RASO)))


## De ese nivel, raso o mando. aguanta: por cuanto se multiplica su vida (Islas.CUBIERTAS)
static func pon(m: Marine, nivel: int, aguanta := 1.0) -> void:
	m.corpulencia = 1.0 if m.mando else Marine.CORPULENCIA
	m.vida_base = (VIDA_MANDO if m.mando else Marine.RASO) * aguanta
	if nivel <= 1 and m.talentos == null and not m.mando:
		return
	var t := Talentos.new()
	t.pon_nivel(nivel)
	if m.mando:
		var suya: Script = RamaFuego if m.arma == Marine.Arma.FUSIL else RamaEspadas
		t.sigue_plan(_plan(suya, true))
		t.sigue_plan(_plan(RamaTemple, false))
		var clave := "dano_" + String(suya.ID)
		t._suma[clave] = t.v(clave) - float(suya.TALENTOS[suya.TECNICAS[0]]["da"][clave]) * (1.0 - MANO) * (1.0 - clampf(t.nivel / MANO_ENTERA, 0.0, 1.0))
	m.pon_talentos(t)


static func _hay_mando(m: Marine) -> bool:
	return m.get_tree().get_nodes_in_group(Luchador.GRUPO).any(func(n: Node) -> bool: return n is Marine and n != m and (n as Marine).mando and (n as Marine).en_pie())


## Lo que aprende de esa rama, a su aire. Con el arma en la mano no puede lanzar las habilidades de los punos
static func _plan(r: Script, habilidades: bool) -> Array:
	var plan: Array = r.TALENTOS.keys()
	if not habilidades:
		plan = plan.filter(func(id: String) -> bool: return not r.TALENTOS[id].get("tecnica", false) and not r.TALENTOS[id].has("de"))
	plan.shuffle()
	return plan
