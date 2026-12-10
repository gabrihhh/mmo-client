class_name KeyBindingsPanel
extends PixelMenuPanel
## Configuração → "Teclas" (só no PC, [CLI-15]): uma linha por ação de [KeyBindings] com a tecla atual. Clicar na
## tecla = "Aperte uma tecla..."; a próxima tecla apertada vira a nova (Esc desiste). Tecla que já era de outra ação:
## as duas trocam de lugar ([method KeyBindings.rebind]). "Restaurar padrão" volta todas.
## Mudou alguma tecla: [signal bindings_changed] (a [Hud] atualiza as letras nas cartas).

## Alguma tecla mudou.
signal bindings_changed

## Altura do painel (px), igual à dos outros do Menu.
const HEIGHT_PX: float = 1100.0

## Botão da tecla de cada ação.
var _key_buttons: Dictionary[StringName, Button] = {}
## Ação esperando a nova tecla ("" = nenhuma).
var _waiting: StringName = &""
var _hint: Label = null


func _init() -> void:
	super(HEIGHT_PX)
	set_title_key("settings.keys")
	_hint = PixelMenuPanel.make_label(I18n.t("keys.click_to_change"), PixelMenuPanel.MUTED_COLOR)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_hint)
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	body.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for binding: KeyBindings.Binding in KeyBindings.all():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var title_label: Label = PixelMenuPanel.make_label(binding.title)
		I18n.bind(title_label, "keys.%s" % binding.action)
		title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(title_label)
		var key_button: Button = PixelMenuPanel.make_button("")
		key_button.custom_minimum_size = Vector2(200.0, PixelMenuPanel.TOUCH_MIN_PX)
		key_button.pressed.connect(_start_waiting.bind(binding.action))
		row.add_child(key_button)
		_key_buttons[binding.action] = key_button
		list.add_child(row)
	var fixed: Label = PixelMenuPanel.make_label(
		I18n.t("keys.fixed"),
		PixelMenuPanel.MUTED_COLOR)
	fixed.autowrap_mode = TextServer.AUTOWRAP_WORD
	I18n.bind(fixed, "keys.fixed")
	list.add_child(fixed)
	var reset: Button = PixelMenuPanel.make_button(I18n.t("keys.reset"))
	I18n.bind(reset, "keys.reset")
	reset.pressed.connect(func() -> void:
		KeyBindings.reset_all()
		_stop_waiting()
		bindings_changed.emit())
	list.add_child(reset)
	visibility_changed.connect(_stop_waiting)
	I18n.changed().connect(_refresh)
	_refresh()


## Esperando a tecla: pega a próxima tecla apertada antes de qualquer outro controle (inclusive o Esc da HUD).
func _input(event: InputEvent) -> void:
	if _waiting == &"" or not (event is InputEventKey) or not event.is_pressed() or event.is_echo():
		return
	var key_event: InputEventKey = event as InputEventKey
	get_viewport().set_input_as_handled()
	var key: Key = key_event.physical_keycode
	if key == KEY_ESCAPE:
		_stop_waiting()
		return
	if KeyBindings.is_reserved(key):
		return
	KeyBindings.rebind(_waiting, key)
	_stop_waiting()
	bindings_changed.emit()


func _start_waiting(action: StringName) -> void:
	_waiting = action
	_refresh()


func _stop_waiting() -> void:
	_waiting = &""
	_refresh()


## Texto dos botões: a tecla de cada ação; a que espera mostra "Aperte...".
func _refresh() -> void:
	for action: StringName in _key_buttons:
		var button: Button = _key_buttons[action]
		button.text = I18n.t("keys.press") if action == _waiting else KeyBindings.key_label(action)
		PixelMenuPanel.mark_tab(button, action == _waiting)
	_hint.text = I18n.t("keys.press_new") if _waiting != &"" else I18n.t("keys.click_to_change")
