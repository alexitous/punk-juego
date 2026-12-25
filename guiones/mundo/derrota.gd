class_name Derrota
extends Node
## Cuando tumban a quien juega. El mundo se frena un momento, cae el telon y despierta en el muelle de la isla con la vida entera. Los piratas que quedaban en pie
## siguen por ahi, calmados y enteros; los que habian caido, no (Poblacion). No pierde experiencia, ni talentos, ni encargos; solo lo que pida no caer (Encargos.cae).

const FRENO := 0.32            ## a lo que va el tiempo mientras cae
const CAE := 1.15              ## segundos de reloj que dura eso
const TENDIDO := 0.55          ## y los que se queda en el suelo, ya a su ritmo
const SE_LEE := 1.1            ## los que esta el telon echado
const SALVO := 2.5             ## sin que nada lo hiera, al despertar

var juego: Node3D              ## principal.gd
var veces := 0


func pon(j: Jugador) -> void:
	j.mortal = true
	j.cae.connect(_ha_caido)


func _reloj(segundos: float) -> void:
	await get_tree().create_timer(segundos, true, false, true).timeout      # segundos de verdad, vaya como vaya el tiempo del juego


func _ha_caido() -> void:
	var viaje: Viaje = juego.viaje
	if viaje.ocupado or viaje.mar != null:
		return
	veces += 1
	viaje.ocupado = true
	viaje.suelta_los_dedos()
	juego.minimapa.abre(false)
	if viaje.carta != null:
		viaje.carta.cierra()
	juego.seleccion.elige(null)
	juego.camara.sacude(0.10, 0.45)
	Engine.time_scale = FRENO
	await _reloj(CAE)
	Engine.time_scale = 1.0
	await _reloj(TENDIDO)
	await viaje.despierta(SE_LEE)
	juego.jugador.a_salvo = SALVO
