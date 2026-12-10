class_name RenamePanel
extends PixelMenuPanel
## Loja → "Trocar o nome" ([JOGO-38]): muda o username, que também é o login, pagando Diamantes. Regras (quem decide é o
## servidor; aqui só avisa na hora): mesmo formato do cadastro, nomes proibidos (Admin, GM, Suporte, Moderador,
## Patara…), espera de 30 dias entre trocas e o nome antigo reservado por 30 dias — dá para **voltar** a ele sem a
## espera (botão "Voltar para X"). Trocar pede **confirmação** (1º toque arma, 2º troca); se a oferta da Vitrine virou,
## o preço novo pede confirmação de novo. Erros (em uso, reservado, em combate, em troca, na fila) aparecem aqui.

## Trocar o nome para [param new_username] pelo preço [param expected_price] mostrado (já confirmado).
signal rename_requested(new_username: String, expected_price: int)

const ERROR_COLOR: Color = Color(1.0, 0.45, 0.4)
const OK_COLOR: Color = Color(0.5, 1.0, 0.5)
const NAME_COLOR: Color = Color(1.0, 0.84, 0.3)
const DIAMOND_COLOR: Color = Color(0.55, 0.9, 1.0)

var _premium: PremiumState = null
var _current: String = ""
var _current_label: Label = null
var _field: LineEdit = null
var _price_label: Label = null
var _wait_label: Label = null
var _reserved_box: VBoxContainer = null
var _confirm_button: Button = null
var _message: Label = null
## Nome com a troca "armada" (1º toque); vazio = nenhuma.
var _armed: String = ""
## Troca enviada e sem resposta: o botão fica apagado.
var _busy: bool = false


func _init() -> void:
	super(0.0)
	set_title_key("rename.title")
	_current_label = PixelMenuPanel.make_label("", NAME_COLOR)
	body.add_child(_current_label)
	var rule: Label = PixelMenuPanel.make_label("", PixelMenuPanel.MUTED_COLOR)
	I18n.bind(rule, "rename.rule")
	body.add_child(rule)
	_field = LineEdit.new()
	_field.name = "NameField"
	_field.theme_type_variation = &"PixelLineEdit"
	_field.placeholder_text = "rename.placeholder"
	_field.max_length = Protocol.USERNAME_MAX_LENGTH
	_field.custom_minimum_size = Vector2(0.0, PixelMenuPanel.BUTTON_HEIGHT_PX)
	_field.text_changed.connect(func(_text: String) -> void:
		_armed = ""
		_message.text = ""
		_refresh_button())
	body.add_child(_field)
	_price_label = PixelMenuPanel.make_label("", DIAMOND_COLOR)
	body.add_child(_price_label)
	_wait_label = PixelMenuPanel.make_label("", ERROR_COLOR)
	body.add_child(_wait_label)
	_reserved_box = VBoxContainer.new()
	_reserved_box.add_theme_constant_override("separation", 8)
	body.add_child(_reserved_box)
	_confirm_button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(I18n.t("rename.change")), "icon_diamond", 40)
	_confirm_button.name = "RenameButton"
	_confirm_button.pressed.connect(_on_confirm)
	body.add_child(_confirm_button)
	_message = PixelMenuPanel.make_label("", ERROR_COLOR)
	_message.name = "RenameMessage"
	body.add_child(_message)
	I18n.changed().connect(func() -> void:
		if _premium != null:
			_refresh())
	visibility_changed.connect(func() -> void:
		if visible:
			_armed = ""
			_busy = false
			_message.text = ""
			_field.text = ""
			_refresh())


## Estado da Loja ([param premium]: preço, espera e nomes reservados) e o nome atual [param current_username].
func show_state(premium: PremiumState, current_username: String) -> void:
	_premium = premium
	_current = current_username
	_refresh()


## O servidor recusou (nome em uso, reservado, proibido, espera, em combate...): [param message] dele.
func show_error(message: String) -> void:
	_busy = false
	_armed = ""
	_message.text = message
	_message.add_theme_color_override("font_color", ERROR_COLOR)
	_refresh_button()


## Trocou: o nome novo.
func show_done(new_username: String) -> void:
	_busy = false
	_armed = ""
	_current = new_username
	_field.text = ""
	_message.text = I18n.t("rename.done", {"name": new_username})
	_message.add_theme_color_override("font_color", OK_COLOR)
	_refresh()


## O preço mudou entre os toques (a oferta virou): nada foi cobrado; confirmar de novo pelo preço novo.
func show_price_changed(price: int) -> void:
	_busy = false
	_armed = _field.text.strip_edges()
	_message.text = I18n.t("shop.price_changed", {"n": InventoryView.format_gold(price)})
	_message.add_theme_color_override("font_color", NAME_COLOR)
	_refresh_button()


## Data (formato do idioma, [I18nFormat.date]) de daqui a [param seconds] s (relógio do aparelho, hora local).
static func date_after(seconds: int) -> String:
	return I18nFormat.date((Time.get_unix_time_from_system() + seconds) * 1000.0)


## Problema do nome digitado (formato, proibido, igual ao atual); "" = pode tentar (o resto o servidor confere).
func name_problem(new_username: String) -> String:
	var problem: String = Protocol.username_problem(new_username)
	if not problem.is_empty():
		return problem
	if Protocol.is_forbidden_username(new_username):
		return I18n.t("rename.forbidden")
	if new_username == _current:
		return I18n.t("rename.same")
	return ""


## true se [param new_username] é um nome antigo ainda reservado para a conta (volta sem espera).
func is_reserved_mine(new_username: String) -> bool:
	if _premium == null:
		return false
	for reserved: PremiumState.ReservedName in _premium.rename_reserved:
		if reserved.username.to_lower() == new_username.to_lower():
			return true
	return false


func _refresh() -> void:
	_current_label.text = I18n.t("rename.current", {"name": _current})
	for child: Node in _reserved_box.get_children():
		child.queue_free()
	if _premium == null:
		_price_label.text = "…"
		_wait_label.text = ""
		_refresh_button()
		return
	_price_label.text = I18n.t("rename.cost", {"n": InventoryView.format_gold(_premium.rename_price), "have": InventoryView.format_gold(_premium.diamonds)})
	var wait: int = _premium.rename_seconds_left()
	_wait_label.text = "" if wait <= 0 else I18n.t("rename.wait_until", {"date": RenamePanel.date_after(wait)})
	for reserved: PremiumState.ReservedName in _premium.rename_reserved:
		var back: Button = PixelMenuPanel.make_button(I18n.t("rename.back_to", {"name": reserved.username}))
		back.name = "Reserved_%s" % reserved.username
		back.pressed.connect(func() -> void:
			_field.text = reserved.username
			_armed = ""
			_message.text = ""
			_refresh_button())
		_reserved_box.add_child(back)
	_refresh_button()


func _refresh_button() -> void:
	var price: int = 0 if _premium == null else _premium.rename_price
	var typed: String = _field.text.strip_edges()
	var waiting: bool = _premium != null and _premium.rename_seconds_left() > 0 and not is_reserved_mine(typed)
	_confirm_button.disabled = _busy or _premium == null or _premium.guest or typed.is_empty() or waiting
	if _busy:
		_confirm_button.text = I18n.t("shop.wait")
	elif _premium != null and _premium.guest:
		_confirm_button.text = I18n.t("shop.create_account")
	elif not _armed.is_empty() and _armed == typed:
		_confirm_button.text = I18n.t("rename.confirm", {"name": typed, "n": InventoryView.format_gold(price)})
	else:
		_confirm_button.text = I18n.t("rename.change_for", {"n": InventoryView.format_gold(price)})


func _on_confirm() -> void:
	if _busy or _premium == null:
		return
	var typed: String = _field.text.strip_edges()
	var problem: String = name_problem(typed)
	if not problem.is_empty():
		show_error(problem)
		return
	if _premium.diamonds < _premium.rename_price:
		show_error(I18n.t("shop.not_enough_diamonds"))
		return
	if _armed != typed:
		_armed = typed
		_message.text = ""
		_refresh_button()
		# Nasce no lugar do "Trocar": o 2º toque de um toque duplo não confirma.
		UiFx.hold_off(_confirm_button)
		return
	_busy = true
	_armed = ""
	_message.text = I18n.t("rename.changing")
	_message.add_theme_color_override("font_color", PixelMenuPanel.MUTED_COLOR)
	_refresh_button()
	rename_requested.emit(typed, _premium.rename_price)
