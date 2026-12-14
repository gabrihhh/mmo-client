class_name TutorialOverlay
extends Control
## Caixa do objetivo do tutorial da primeira entrada ([JOGO-40]): "Tutorial 3/8" e o que fazer agora, no topo da tela
## (abaixo da vida e do XP). Não pega toque (o jogo continua jogável por baixo). Esconde sozinha quando o passo é
## [constant TutorialGuide.STEP_DONE]. Os textos são `tutorial.step_N` (e `tutorial.step_1_pc` / `tutorial.step_6_pc` no PC).

## Largura máxima (px) da caixa; em tela estreita ela encolhe com as margens.
const _MAX_WIDTH: float = 640.0
## Distância (px) do topo da tela até a caixa.
const _TOP: float = 172.0

var _step: int = TutorialGuide.STEP_DONE
var _panel: PanelContainer = null
var _title: Label = null
var _text: Label = null


func _init() -> void:
	name = "TutorialOverlay"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"PixelFrame"
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.offset_top = _TOP
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.visible = false
	add_child(_panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	_panel.add_child(box)
	_title = PixelMenuPanel.make_label("", Color(1.0, 0.82, 0.25))
	_title.add_theme_font_size_override("font_size", 22)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_text = PixelMenuPanel.make_label("")
	_text.add_theme_font_size_override("font_size", 22)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_text)
	resized.connect(_fit)


## Trocou o idioma: refaz o texto na hora.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and _title != null:
		_refresh()


## Passo atual (de [member Network.tutorial_step]): mostra o objetivo, ou esconde se acabou. [param fresh]: acabou de
## mudar, toca o aviso e faz a caixa piscar uma vez.
func show_step(step: int, fresh: bool) -> void:
	_step = step
	_panel.visible = TutorialGuide.is_active(step) and step >= TutorialGuide.STEP_SMITH
	_refresh()
	if _panel.visible and fresh:
		SoundPlayer.play("ui_open")
		UiFx.pop_in(_panel)


## Chave do texto do passo ([param step]); o passo de andar tem texto próprio no PC (teclado).
static func text_key(step: int) -> String:
	if step == TutorialGuide.STEP_SMITH and InputActions.is_desktop():
		return "tutorial.step_1_pc"
	if step == TutorialGuide.STEP_ATTACK and InputActions.is_desktop():
		return "tutorial.step_6_pc"
	return "tutorial.step_%d" % step


func _refresh() -> void:
	if not TutorialGuide.is_active(_step):
		return
	_title.text = I18n.t("tutorial.title", {"n": _step, "total": TutorialGuide.TOTAL_STEPS})
	_text.text = I18n.t(text_key(_step))
	_fit()


## Largura da caixa: cabe na tela com margem, até [constant _MAX_WIDTH].
func _fit() -> void:
	var width: float = clampf(size.x - 48.0, 200.0, _MAX_WIDTH)
	_panel.custom_minimum_size.x = width
	_panel.offset_left = -width / 2.0
	_panel.offset_right = width / 2.0
