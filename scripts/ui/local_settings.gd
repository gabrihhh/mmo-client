class_name LocalSettings
extends RefCounted
## Opções guardadas só NESTE aparelho (não na conta), em `user://settings.cfg` ([CLI-08]): mostrar o medidor de
## desempenho (ping, variação da rede, FPS; [PerfOverlay], [INFRA-12]), força do tremor de tela e "Reduzir clarões"
## ([JOGO-30]), volume de cada barramento de áudio ([AudioBuses]); no PC, o modo da janela e as teclas ([CLI-15]). O arquivo é lido uma vez e fica em memória (o combate consulta a cada golpe; disco só ao gravar).

const _PATH: String = "user://settings.cfg"
const _SECTION: String = "hud"
const _KEY_PERF: String = "show_perf"
const _KEY_SHAKE: String = "shake_strength"
const _KEY_REDUCE_FLASH: String = "reduce_flash"
const _KEY_SMITH_ANIMATION: String = "smith_animation"
const _KEY_HOLD_REPEAT: String = "hold_repeat"
const _KEY_VOLUME: String = "volume"
## Tamanho (px) do quadrado da barra de efeitos ([EffectBar], [CLI-08]).
const _KEY_EFFECT_SIZE: String = "effect_size"
## PC ([CLI-15]): modo da janela e as teclas trocadas pelo jogador ([KeyBindings]).
const _SECTION_WINDOW: String = "window"
const _KEY_WINDOW_MODE: String = "mode"
const _SECTION_KEYS: String = "keys"
## Idioma escolhido em Configuração → Jogo → Idioma ([CLI-16]); sem = o do aparelho.
const _SECTION_I18N: String = "i18n"
const _KEY_LANGUAGE: String = "language"

## Forças de tremor oferecidas na Configuração (0 = desligado, 0,5 = fraco, 1 = normal).
const SHAKE_LEVELS: Array[float] = [1.0, 0.5, 0.0]
## Tamanhos (px) do quadrado da barra de efeitos oferecidos na Configuração → Vídeo: pequeno, médio (padrão), grande.
const EFFECT_SIZES: Array[int] = [24, 32, 44]
const DEFAULT_EFFECT_SIZE: int = 32
## Volumes oferecidos na Configuração → Áudio (fração do volume cheio; 0 = mudo).
const VOLUME_LEVELS: Array[float] = [1.0, 0.6, 0.3, 0.0]
## Volume inicial da música (uma das opções de [constant VOLUME_LEVELS]).
const DEFAULT_MUSIC_VOLUME: float = 0.6

static var _config: ConfigFile = null


static func _loaded() -> ConfigFile:
	if _config == null:
		_config = ConfigFile.new()
		_config.load(_PATH)
	return _config


static func _save() -> void:
	var error: Error = _loaded().save(_PATH)
	if error != OK:
		push_warning("LocalSettings: não foi possível salvar (%s)" % error_string(error))


static func _bool(key: String, fallback: bool) -> bool:
	var value: Variant = _loaded().get_value(_SECTION, key, fallback)
	return value is bool and value == true


## Mostrar o medidor de desempenho na HUD? (padrão: não)
static func show_perf() -> bool:
	return _bool(_KEY_PERF, false)


## Grava a opção do medidor de desempenho.
static func set_show_perf(enabled: bool) -> void:
	_loaded().set_value(_SECTION, _KEY_PERF, enabled)
	_save()


## Força do tremor de tela (0..1; padrão 1 = normal; [ScreenShake.strength]).
static func shake_strength() -> float:
	var value: Variant = _loaded().get_value(_SECTION, _KEY_SHAKE, 1.0)
	if value is float or value is int:
		return clampf(float(value), 0.0, 1.0)
	return 1.0


## Grava a força do tremor de tela (0..1).
static func set_shake_strength(strength: float) -> void:
	_loaded().set_value(_SECTION, _KEY_SHAKE, clampf(strength, 0.0, 1.0))
	_save()


## "Reduzir clarões": o clarão de golpe vira uma tinta vermelha fraca ([HitFeedback]). Padrão: não.
static func reduce_flash() -> bool:
	return _bool(_KEY_REDUCE_FLASH, false)


## Grava "Reduzir clarões".
static func set_reduce_flash(enabled: bool) -> void:
	_loaded().set_value(_SECTION, _KEY_REDUCE_FLASH, enabled)
	_save()


## "Animação do ferreiro": mostra a forja carregando ao melhorar/fundir ([UpgradeForge], [BlacksmithPanel]). Desligada,
## o Ferreiro mostra só o resultado assim que o servidor responde. Padrão: sim.
static func smith_animation() -> bool:
	var value: Variant = _loaded().get_value(_SECTION, _KEY_SMITH_ANIMATION, true)
	return not (value is bool and value == false)


## Grava "Animação do ferreiro".
static func set_smith_animation(enabled: bool) -> void:
	_loaded().set_value(_SECTION, _KEY_SMITH_ANIMATION, enabled)
	_save()


## "Segurar habilidade" (PC, Configuração → Jogo): false (padrão) = segurar o clique/tecla mostra a área da habilidade e
## soltar lança; true = segurar **repete** a habilidade, uma depois da outra, assim que a anterior acaba ([DesktopControls]).
static func hold_repeat() -> bool:
	return _bool(_KEY_HOLD_REPEAT, false)


## Grava "Segurar habilidade".
static func set_hold_repeat(enabled: bool) -> void:
	_loaded().set_value(_SECTION, _KEY_HOLD_REPEAT, enabled)
	_save()


## Tamanho (px) do quadrado da barra de efeitos; um dos [constant EFFECT_SIZES] (padrão [constant DEFAULT_EFFECT_SIZE]).
static func effect_size() -> int:
	var value: Variant = _loaded().get_value(_SECTION, _KEY_EFFECT_SIZE, DEFAULT_EFFECT_SIZE)
	if value is int and EFFECT_SIZES.has(value):
		return value
	return DEFAULT_EFFECT_SIZE


## Grava o tamanho do quadrado da barra de efeitos.
static func set_effect_size(px: int) -> void:
	_loaded().set_value(_SECTION, _KEY_EFFECT_SIZE, px)
	_save()


## Volume do barramento [param bus_name] ([constant AudioBuses.MASTER], MUSIC, SFX ou NOTIFICATION; 0..1; 0 = mudo).
## Padrão: 1 (a música começa em 0,6: é pano de fundo).
static func bus_volume(bus_name: String) -> float:
	var fallback: float = DEFAULT_MUSIC_VOLUME if bus_name == AudioBuses.MUSIC else 1.0
	var value: Variant = _loaded().get_value(_SECTION, _volume_key(bus_name), fallback)
	if value is float or value is int:
		return clampf(float(value), 0.0, 1.0)
	return fallback


## Grava o volume (0..1) do barramento [param bus_name] e já aplica.
static func set_bus_volume(bus_name: String, level: float) -> void:
	_loaded().set_value(_SECTION, _volume_key(bus_name), clampf(level, 0.0, 1.0))
	_save()
	AudioBuses.set_level(bus_name, bus_volume(bus_name))


## Cria os barramentos ([AudioBuses]) e põe neles os volumes guardados. Chamado pelo [GameBoot].
static func apply_volume() -> void:
	AudioBuses.ensure()
	AudioBuses.set_level(AudioBuses.MASTER, bus_volume(AudioBuses.MASTER))
	for bus_name: String in AudioBuses.CHILDREN:
		AudioBuses.set_level(bus_name, bus_volume(bus_name))


## Chave no arquivo: o Master mantém `volume` (já salvo em aparelhos antigos); os outros `volume_<barramento>`.
static func _volume_key(bus_name: String) -> String:
	return _KEY_VOLUME if bus_name == AudioBuses.MASTER else "%s_%s" % [_KEY_VOLUME, bus_name.to_lower()]


## Modo da janela no PC ([WindowSettings.Mode], [CLI-15]); [param fallback] se nunca foi escolhido.
static func window_mode(fallback: int) -> int:
	var value: Variant = _loaded().get_value(_SECTION_WINDOW, _KEY_WINDOW_MODE, fallback)
	return int(value) if value is int else fallback


## true se o jogador já escolheu o modo da janela alguma vez.
static func has_window_mode() -> bool:
	return _loaded().has_section_key(_SECTION_WINDOW, _KEY_WINDOW_MODE)


## Grava o modo da janela no PC.
static func set_window_mode(mode: int) -> void:
	_loaded().set_value(_SECTION_WINDOW, _KEY_WINDOW_MODE, mode)
	_save()


## Tecla física escolhida para a ação [param action] ([KeyBindings]); [param fallback] = a padrão.
static func bound_key(action: StringName, fallback: Key) -> Key:
	var value: Variant = _loaded().get_value(_SECTION_KEYS, String(action), int(fallback))
	return (value as int) as Key if value is int else fallback


## Grava a tecla física da ação [param action].
static func set_bound_key(action: StringName, key: Key) -> void:
	_loaded().set_value(_SECTION_KEYS, String(action), int(key))
	_save()


## Apaga as teclas escolhidas (todas voltam ao padrão).
static func clear_bound_keys() -> void:
	if _loaded().has_section(_SECTION_KEYS):
		_loaded().erase_section(_SECTION_KEYS)
	_save()


## Idioma escolhido neste aparelho (`pt`, `en`), ou "" se nunca escolheu (vale o do aparelho, [I18n]).
## ATENÇÃO: o [LiveUpdater] lê a mesma seção/chave direto do arquivo (não pode usar esta classe).
static func language() -> String:
	var value: Variant = _loaded().get_value(_SECTION_I18N, _KEY_LANGUAGE, "")
	return value if value is String else ""


## Grava o idioma escolhido.
static func set_language(language_code: String) -> void:
	_loaded().set_value(_SECTION_I18N, _KEY_LANGUAGE, language_code)
	_save()
