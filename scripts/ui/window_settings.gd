class_name WindowSettings
extends RefCounted
## Modo da janela no PC ([CLI-15]): tela cheia (padrão), janela com borda ou janela sem borda. Escolhido na
## Configuração e guardado neste aparelho ([LocalSettings]). Aplicado pelo [GameBoot] ao abrir o jogo.
##
## Na versão exportada o jogo sempre aplica (padrão: tela cheia). Rodando do código (dev, `run-game`) só aplica se o
## modo já foi escolhido na Configuração: a janela pequena de teste continua igual.

## Modos oferecidos (o número é o que fica gravado: não mudar a ordem).
enum Mode { FULLSCREEN, WINDOWED, BORDERLESS }

## Tamanho da janela (px) ao sair da tela cheia: 16:9, encolhido para caber na tela ([constant SCREEN_FRACTION]).
const WINDOW_SIZE: Vector2i = Vector2i(1280, 720)
## Maior fração da tela que a janela ocupa.
const SCREEN_FRACTION: float = 0.9


## Nome mostrado na Configuração.
static func title(mode: Mode) -> String:
	match mode:
		Mode.WINDOWED:
			return I18n.t("settings.windowed")
		Mode.BORDERLESS:
			return I18n.t("settings.borderless")
	return I18n.t("settings.fullscreen")


## Modo atual (o escolhido ou o padrão, tela cheia).
static func current() -> Mode:
	return clampi(LocalSettings.window_mode(Mode.FULLSCREEN), 0, Mode.size() - 1) as Mode


## Ao abrir o jogo: aplica o modo guardado (na versão exportada sempre; no dev só se já foi escolhido).
static func apply_saved() -> void:
	if not InputActions.is_desktop():
		return
	if OS.has_feature("template") or LocalSettings.has_window_mode():
		apply(current())


## Escolheu [param mode] na Configuração: grava e aplica na hora.
static func choose(mode: Mode) -> void:
	LocalSettings.set_window_mode(mode)
	apply(mode)


## Muda a janela para [param mode]. Tela cheia = sem borda do tamanho do monitor (troca de janela rápida, sem
## piscar); janela = [constant WINDOW_SIZE] centrada, com ou sem borda.
static func apply(mode: Mode) -> void:
	if mode == Mode.FULLSCREEN:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, mode == Mode.BORDERLESS)
	var screen: int = DisplayServer.window_get_current_screen()
	var usable: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	var fit: float = minf(1.0, minf(usable.size.x * SCREEN_FRACTION / WINDOW_SIZE.x, usable.size.y * SCREEN_FRACTION / WINDOW_SIZE.y))
	var window_size: Vector2i = Vector2i(roundi(WINDOW_SIZE.x * fit), roundi(WINDOW_SIZE.y * fit))
	DisplayServer.window_set_size(window_size)
	DisplayServer.window_set_position(usable.position + (usable.size - window_size) / 2)
