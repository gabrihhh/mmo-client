class_name AudioBuses
extends RefCounted
## Barramentos de áudio do jogo ([CLI-17]): Master (geral) com três filhos, Music (música de cada mapa), SFX (sons:
## golpes, passos, interface) e Notification (avisos: mensagem, convite, ticket). Criados por código (não há
## `default_bus_layout.tres`: o `project.godot` fica preso no APK, [INFRA-08]). Cada um tem seu volume na
## Configuração → Áudio ([LocalSettings.bus_volume]).
## O Master leva um limitador suave: nada estoura, mesmo que vários sons toquem juntos (o jogo é para ser relaxante).

const MASTER: String = "Master"
const MUSIC: String = "Music"
const SFX: String = "SFX"
const NOTIFICATION: String = "Notification"

## Os barramentos filhos do Master, na ordem em que aparecem na Configuração.
const CHILDREN: Array[String] = [MUSIC, SFX, NOTIFICATION]
## Teto do limitador do Master (dB): folga abaixo de 0 para não estourar.
const LIMITER_CEILING_DB: float = -3.0


## Cria os barramentos que faltam e o limitador. Pode ser chamado várias vezes.
static func ensure() -> void:
	for bus_name: String in CHILDREN:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var index: int = AudioServer.get_bus_count() - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, MASTER)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		limiter.ceiling_db = LIMITER_CEILING_DB
		AudioServer.add_bus_effect(0, limiter)


## Põe o volume [param level] (0..1; 0 = mudo) no barramento [param bus_name].
static func set_level(bus_name: String, level: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)
	if index == -1:
		return
	AudioServer.set_bus_mute(index, level <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.0001)))
