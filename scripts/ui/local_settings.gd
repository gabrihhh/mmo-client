class_name LocalSettings
extends RefCounted
## Opções guardadas só NESTE aparelho (não na conta), em `user://settings.cfg` ([CLI-08]): mostrar o medidor de
## desempenho (ping, variação da rede, FPS; [PerfOverlay], [INFRA-12]), força do tremor de tela e "Reduzir clarões"
## ([JOGO-30]). O arquivo é lido uma vez e fica em memória (o combate consulta a cada golpe; disco só ao gravar).

const _PATH: String = "user://settings.cfg"
const _SECTION: String = "hud"
const _KEY_PERF: String = "show_perf"
const _KEY_SHAKE: String = "shake_strength"
const _KEY_REDUCE_FLASH: String = "reduce_flash"

## Forças de tremor oferecidas na Configuração (0 = desligado, 0,5 = fraco, 1 = normal).
const SHAKE_LEVELS: Array[float] = [1.0, 0.5, 0.0]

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
