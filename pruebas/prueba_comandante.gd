extends "res://pruebas/prueba_duelo.gd"
## La pelea con la comandante del Cerrojo: lo comun a todos los duenos, de prueba_duelo, y lo suyo. En cada fase ensena una rama de Temple: de bronce por delante, se aparta
## del primer golpe, y una onda de la que se sale detras de algo o pegado a ella. PARTES=basico,avisos,ramas,ataques,onda,deja,gana,pierde,embarca,fotos.
## ISLA=fuerte_cerrojo: en la suya; sin ella, en la plaza de Albada.

const FICHA := {"dueno": {"es": "comandante", "quien": "La comandante del Cerrojo", "nivel": 20}, "pista": Vector3(0.0, 0.0, 4.0)}

var ella: Comandante


## La suya, pero que se este quieta cuando hace falta
class Paciente extends CabezaComandante:
	var quieta := false

	func paso(dt: float) -> void:
		if quieta:
			quien.entrada.vector = Vector2.ZERO
		else:
			super(dt)


func _partes() -> Array:
	return [["basico", _basico], ["avisos", _avisos], ["ramas", _las_ramas], ["ataques", _los_ataques], ["onda", _la_onda], ["deja", _se_va], ["gana", _la_tumba], ["pierde", _lo_tumba], ["embarca", _embarca_peleando], ["fotos", _fotos]]


func _de_mentira() -> Dictionary:
	return FICHA


func _nivel() -> int:
	return 20


func _bien_caida() -> bool:
	return duelo.dueno._modelo.visible


# ---------------------------------------------------------------- los avisos

func _escucha() -> void:
	oidos.clear()
	hechos.clear()
	_hacia = null
	duelo.dueno.canta.connect(func(que: String, c: Color, _s: float) -> void:
		if c != Dueno.NEUTRO:
			oidos.append({"que": que, "tinte": c, "cuando": _cuadro, "fase": duelo.dueno.fase}))
	_oye = true


func _avisos() -> void:
	await _otra_visita()
	ella = duelo.dueno
	juego.entrada.set_process(false)
	_escucha()
	_a(8.0)
	for f in 3:
		if f > 0:
			ella.fase = f - 1
			ella.vida = ella.vida_maxima * (float(Comandante.PARTES[f - 1]) + 0.01)
			ella._abre = 1.0      # sin guardia, que el golpe llegue entero
			ella.recibe(ella.vida_maxima * 0.02, Vector3.FORWARD, 0.0)
			_comprueba("cambia de fase (%d) y se lee: %s" % [ella.fase, juego.barra_dueno._consejo], ella.fase == f and juego.barra_dueno._consejo != "")
			oidos.clear()
			hechos.clear()
		for k in 3:
			ella.vida = maxf(ella.vida, ella.vida_maxima * ([1.0, 0.59, 0.24][f] as float))
			await _corretea(20.0)
		_mira_lo_oido(["con Armadura", "con Observación", "con Conquistador"][f], f, false)
	_oye = false
	juego.entrada.set_process(true)


func _mira_lo_oido(como: String, en_fase: int, _miente: bool) -> void:
	var de_sable := hechos.filter(func(h: Dictionary) -> bool: return h["cual"] is TecnicaSable)
	var suyos := hechos.filter(func(h: Dictionary) -> bool: return h["fase"] == en_fase and not h["cual"] is TecnicaSable and not h["aviso"].is_empty())
	var mal := suyos.filter(func(h: Dictionary) -> bool: return h["aviso"]["tinte"] != ella.tinte(h["cual"]) or h["aviso"]["que"] != "¡%s!" % h["cual"].nombre)
	var tarde := suyos.filter(func(h: Dictionary) -> bool: return h["cuando"] - h["aviso"]["cuando"] < CabezaDueno.AVISA[en_fase] * 60.0 - 2.0 or h["cuando"] - h["aviso"]["cuando"] > 120)
	var distintas := {}
	for h: Dictionary in suyos:
		distintas[h["cual"].id] = distintas.get(h["cual"].id, 0) + 1
	_comprueba("%s: %d ataques cantados %s y %d de sable" % [como, suyos.size(), JSON.stringify(distintas), de_sable.size()], suyos.size() >= 8 and distintas.size() == (3 if en_fase == 2 else 2))
	_comprueba("%s: la palabra y el color son los del ataque que viene (%d mal) y avisa con tiempo (%d tarde)" % [como, mal.size(), tarde.size()], mal.is_empty() and tarde.is_empty())


# ---------------------------------------------------------------- las tres ramas

func _pega(cuanto := 12.0, fuerza := 0.0) -> float:
	var antes := ella.vida
	Autoria.pon(j, Autoria.CUERPO, "golpe")
	ella.recibe(cuanto, (ella.global_position - j.global_position).normalized(), fuerza)
	Autoria.quita()
	return antes - ella.vida


## Quieta, en su sitio, mirando a +Z, y quien juega a esa distancia y en ese angulo de su cara
func _quieta(metros := 1.6, angulo := 0.0) -> void:
	if not ella.cabeza is Paciente:
		ella.cabeza = Paciente.new(ella)
	ella.cabeza.olvida()
	ella.cabeza.quieta = true
	for t in ella.repertorio.todas():
		t.deja()
		t.recarga = 99.0
	ella._aturdido = 0.0
	ella._abre = 0.0
	ella._aparta_en = 0.0
	ella.a_salvo = 0.0
	ella.empuje = Vector3.ZERO
	ella.global_position = duelo.global_position
	ella.apunta = 0.0
	j.intocable = true
	j.regenera = 0.0
	j.entrada.vector = Vector2.ZERO
	j.global_position = duelo.global_position + Vector3(sin(angulo), 0.0, cos(angulo)) * metros
	j.velocity = Vector3.ZERO
	j.reset_physics_interpolation()
	await _espera(40)


func _las_ramas() -> void:
	await _otra_visita()
	ella = duelo.dueno
	_a(6.0)
	await _espera(60)
	# Armadura
	await _quieta()
	_comprueba("en guardia se pone de bronce (%.2f)" % ella._duro, ella.firme() and ella._duro > 0.95)
	var donde := ella.global_position
	var de_frente := _pega(12.0, 6.0)
	ella.aturde(2.0)
	await _espera(12)
	_comprueba("de frente apenas le llega (%.2f), ni la mueve (%.2f m) ni la aturde" % [de_frente, ella.global_position.distance_to(donde)], de_frente > 0.0 and ella.global_position.distance_to(donde) < 0.05 and ella._aturdido <= 0.0 and ella.paradas > 0)
	await _quieta(1.6, PI)
	var por_detras := _pega()
	await _quieta()
	ella._abre = 1.0
	await _espera(2)
	var abierta := _pega()
	_comprueba("por la espalda, %.2f veces lo de cuando esta abierta; de frente, %.2f" % [por_detras / abierta, de_frente / abierta], is_equal_approx(snappedf(por_detras / abierta, 0.01), Comandante.ESPALDA) and absf(de_frente / abierta - Comandante.DE_FRENTE) < 0.02)
	await _espera(70)
	_comprueba("y al rato vuelve a cubrirse", ella.firme() and ella._abre <= 0.0)
	# despues de lo que canta se queda abierta; despues de un tajo, no
	await _quieta(5.0)
	ella.cabeza.quieta = false
	ella.cabeza.manda(ella.repertorio.fruta[1], j)
	await _hasta(func() -> bool: return ella.repertorio.fruta[1].activa, 300)
	_comprueba("mientras ataca no esta cubierta", not ella.firme())
	await _hasta(func() -> bool: return not ella.repertorio.fruta[1].activa, 300)
	await _espera(2)
	_comprueba("y al acabar sigue abierta %.1f s" % ella._abre, ella._abre > 1.4 and not ella.firme())
	# Observacion
	ella.fase = 1
	await _quieta()
	_comprueba("con Observacion ya no es de bronce (%.2f), y se le ve en el contorno" % ella._duro, ella._duro < 0.05 and ella._canto != Color(0.05, 0.04, 0.047))
	donde = ella.global_position
	var primero := _pega()
	await _espera(24)
	var salto := ella.global_position.distance_to(donde)
	var segundo := _pega()
	_comprueba("del primero se aparta (%.1f, %.2f m) y el segundo le llega entero (%.2f)" % [primero, salto, segundo / abierta], primero == 0.0 and salto > 0.8 and salto < 3.0 and absf(segundo / abierta - 1.0) < 0.02)
	_comprueba("lo de sangrar o pisar un charco no la hace saltar", ella.apartes == 1)
	await _espera(roundi(Comandante.OTRA_VEZ * 60.0))
	await _quieta()
	_comprueba("y al rato puede otra vez", ella.lista_para_apartarse() and _pega() == 0.0)
	# Conquistador
	ella.fase = 2
	await _quieta()
	_comprueba("con Conquistador no se cubre de nada (%.2f)" % (_pega() / abierta), not ella.firme() and not ella.lista_para_apartarse())
	j.intocable = false


# ---------------------------------------------------------------- lo que hace

## Lo que le quita a quien juega ese ataque, puesto ahi cuando se fija
func _le_hace(cual: Tecnica, metros: float, al_lado: float, se_fija := true) -> float:
	await _quieta(metros)
	j.vida = j.vida_maxima
	j.intocable = false
	j.a_salvo = 0.0
	ella.cabeza.quieta = false
	ella.cabeza.manda(cual, j)
	await _hasta(func() -> bool: return (ella.cabeza as CabezaDueno)._cantada == cual, 200)
	if se_fija and al_lado != 0.0:      # cuando el carril ya no se mueve
		await _hasta(func() -> bool: return ella._carril._queda <= Carril.SE_FIJA - 0.03 if cual is TecnicaAFondo else cual.activa, 200)
		var d := (j.global_position - ella.global_position)
		d.y = 0.0
		j.global_position += d.normalized().cross(Vector3.UP) * al_lado
		j.reset_physics_interpolation()
	await _hasta(func() -> bool: return cual.activa, 200)
	var antes := j.vida_maxima
	for k in 110:
		await get_tree().physics_frame
		if not cual.activa and k > 60:
			break
	var quita := antes - j.vida
	ella.cabeza.quieta = true
	j.intocable = true
	return quita


func _los_ataques() -> void:
	await _otra_visita()
	ella = duelo.dueno
	_a(6.0)
	await _espera(60)
	var fondo: Tecnica = ella.repertorio.fruta[0]
	var lunas: Tecnica = ella.repertorio.fruta[1]
	var de_lleno := await _le_hace(fondo, 6.0, 0.0)
	var recorre := ella.global_position.distance_to(duelo.global_position)
	var de_lado := await _le_hace(fondo, 6.0, 2.0)
	_comprueba("a fondo: %.0f en el carril, %.0f a dos metros, y recorre %.1f m" % [de_lleno, de_lado, recorre], de_lleno > 5.0 and de_lado == 0.0 and recorre > 6.0 and recorre < 10.5)
	_comprueba("el carril se va con ella", not ella._carril.visible)
	var en_medio := await _le_hace(lunas, 8.0, 0.0)
	var entre := await _le_hace(lunas, 8.0, 1.75)
	_comprueba("lunas: %.0f en el centro y %.0f entre una y otra" % [en_medio, entre], en_medio > 3.0 and entre == 0.0)
	ella.fase = 1
	entre = await _le_hace(lunas, 8.0, 1.75)
	_comprueba("desde la segunda fase, por el hueco viene otra (%.0f)" % entre, entre > 3.0)
	ella.fase = 0
	_comprueba("nada mata de un golpe a quien esta a su altura: %.0f de %.0f" % [maxf(de_lleno, en_medio), j.vida_maxima], maxf(de_lleno, en_medio) < j.vida_maxima * 0.5)


## Desde donde la suelta y donde esconderse de ella: algo de por medio entre los dos. La plaza de Albada es muy abierta: se mira tambien cerca de su centro
func _un_escondite() -> Array:
	for corre: float in [0.0, 4.0, 8.0, 12.0]:
		for q in (1 if corre == 0.0 else 12):
			var c := duelo.global_position + Vector3(sin(TAU * q / 12.0), 0.0, cos(TAU * q / 12.0)) * corre
			if not juego.escenario.libre(c, 0.6):
				continue
			for metros: float in [9.0, 11.0, 13.0, 7.0]:
				for k in 48:
					var p := c + Vector3(sin(TAU * k / 48.0), 0.0, cos(TAU * k / 48.0)) * metros
					if juego.escenario.libre(p, 0.5) and juego.escenario.tapa(c + Vector3.UP * 1.1, p + Vector3.UP * 1.0, 0.0):
						return [c, p]
	return []


func _la_onda() -> void:
	await _otra_visita()
	ella = duelo.dueno
	_a(6.0)
	await _espera(60)
	ella.fase = 2
	var onda: Tecnica = ella.repertorio.fruta[2]
	var fuera := await _le_hace(onda, 7.0, 0.0)
	_comprueba("la onda: a 7 m, %.0f y %s" % [fuera, "de rodillas" if j._aturdido > 0.0 or fuera > 0.0 else "nada"], fuera > 5.0 and fuera < j.vida_maxima * 0.5)
	var pegado := await _le_hace(onda, 1.5, 0.0)
	_comprueba("pegado a ella le pasa por encima (%.0f)" % pegado, pegado == 0.0)
	# detras de algo
	await _quieta(6.0)
	var alli := _un_escondite()
	_comprueba("hay donde esconderse %s" % [alli], not alli.is_empty())
	if not alli.is_empty():
		ella.global_position = alli[0]
		j.vida = j.vida_maxima
		j.intocable = false
		ella.cabeza.quieta = false
		ella.cabeza.manda(onda, j)
		await _hasta(func() -> bool: return onda.activa, 300)
		_comprueba("reuniendola no se la puede parar", ella.firme())
		j.global_position = Vector3(alli[1].x, 0.0, alli[1].z)
		j.reset_physics_interpolation()
		await _hasta(func() -> bool: return onda._fuera, 200)
		await _espera(54)
		_comprueba("detras de algo no le llega (%.0f)" % (j.vida_maxima - j.vida), j.vida == j.vida_maxima)
	# si la tumban o se va a media carga, no queda nada
	await _quieta(6.0)
	ella.cabeza.quieta = false
	ella.cabeza.manda(onda, j)
	await _hasta(func() -> bool: return onda.activa, 300)
	await _espera(20)
	_a(29.0)
	await _espera(6)
	var sellos := juego.get_children().filter(func(n: Node) -> bool: return n is SelloTemple and not n.is_queued_for_deletion())
	_comprueba("si quien juega se va a media carga, no se queda el sello en el suelo ni ella con los brazos abiertos", sellos.is_empty() and not onda.activa and duelo.fase == Duelo.Fase.ESPERA)
	j.intocable = false


# ---------------------------------------------------------------- fotos

func _encuadra(metros := 6.0) -> void:
	var c := ella.global_position
	var d := j.global_position - c
	d.y = 0.0
	j.global_position = juego.escenario.sitio_libre(c + (d.normalized() if d.length() > 0.1 else Vector3.BACK) * metros, 0.5)
	j.reset_physics_interpolation()
	j.camara.guinada = atan2(j.global_position.x - c.x, j.global_position.z - c.z)
	j.camara.coloca()


func _fotos() -> void:
	if DisplayServer.get_name() == "headless":
		return
	juego._ayuda.visible = false
	await _otra_visita()
	for b: Bot in _demas():
		b.pelea = false
	ella = duelo.dueno
	_a(11.0)
	ella.llama()
	await _espera(20)
	await _foto("1_llama")
	_a(5.0)
	await _espera(30)
	await _foto("2_empieza")
	await _quieta(2.4)
	_encuadra(2.6)
	_pega(12.0, 3.0)
	await _espera(3)
	await _foto("3_bronce")
	await _una_foto(0, 6.0, "4_afondo", 0.30, 17)
	await _una_foto(1, 7.0, "5_lunas", 0.40, 26)
	ella.fase = 1
	await _quieta(2.4)
	_encuadra(2.6)
	await _espera(4)
	await _foto("6_observa")
	_pega()
	await _espera(6)
	await _foto("6_se_aparta")
	await _una_foto(1, 7.0, "6_lunas", 0.40, 46)
	ella.fase = 2
	await _una_foto(2, 7.0, "7_onda", 0.40, 50)
	await _espera(28)
	await _foto("7_onda_sale")
	await _espera(16)
	await _foto("7_onda_llega")
	await _quieta(4.0)
	ella.recibe(99999.0, Vector3.FORWARD, 0.0)
	await _espera(70)
	_encuadra(4.5)
	await _foto("8_caida")
	j.intocable = false


## Mientras lo canta y mientras lo hace
func _una_foto(cual: int, metros: float, como: String, falta: float, tras: int) -> void:
	await _quieta(metros)
	_encuadra(metros)
	ella.cabeza.quieta = false
	var t: Tecnica = ella.repertorio.fruta[cual]
	ella.cabeza.manda(t, j)
	await _hasta(func() -> bool: return (ella.cabeza as CabezaDueno)._cantada == t and (ella.cabeza as CabezaDueno)._aviso < falta, 300)
	await _foto(como + "_a")
	await _hasta(func() -> bool: return t.activa, 200)
	await _espera(tras)
	await _foto(como + "_b")
