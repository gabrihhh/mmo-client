class_name TradePanel
extends PixelMenuPanel
## Janela da **troca entre jogadores** ([SOC-05]). Abre quando o servidor manda o primeiro estado da troca e fecha
## quando ela acaba (aconteceu, cancelada, longe, dano...). Só mostra e pede: quem decide tudo é o servidor.
##
## ```
## ┌──────── Troca com Fulano ──────── [X]┐
## │ ┌ Você oferece ─────── [Pensando…] ┐ │
## │ │ [item][item][ + ][ + ][ + ]       │ │  ← tocar num item tira; tocar num "+" abre a mochila
## │ │ ● [   1500    ] [Tudo] [Zerar]    │ │  ← moedas DIGITADAS (só números, até o que você tem)
## │ └───────────────────────────────────┘ │
## │ ┌ Fulano oferece ──── [Confirmou ✓] ┐ │
## │ │ [item][   ][   ][   ][   ]        │ │
## │ │ Espada Longa +3                   │ │
## │ │ ● 200 moedas                      │ │
## │ └───────────────────────────────────┘ │
## │ ┌ Sua mochila (toque para oferecer) ┐ │  ← só aberta quando pedida
## │ ┌ situação: confirmou / Trocando em 3 ┐│
## │ [Confirmar (2)]        [Cancelar]     │
## └───────────────────────────────────────┘
## ```
##
## Moedas: o campo aceita só dígitos e vale o que estiver nele depois de 0,8 s sem digitar, ao dar Enter ou ao sair do
## campo (nada de uma oferta nova por tecla). Enquanto o valor digitado não foi aplicado o botão vira "Aplicar valor":
## ninguém confirma uma oferta diferente da que está vendo.
## "Confirmar" só acende [constant Protocol.TRADE_CONFIRM_DELAY] s depois da última mudança (o servidor diz quanto
## falta em `confirmIn`) e sem problema (mochila cheia). Qualquer mudança zera as confirmações (o servidor manda o
## estado novo). O X, "Cancelar" e tocar fora da janela cancelam a troca ([Hud]).

## Quero oferecer [param uids] (itens da mochila) e [param gold] moedas (a oferta inteira).
signal offer_changed(uids: Array[String], gold: int)
## Apertou "Confirmar".
signal confirm_pressed
## Apertou "Cancelar" ou o X.
signal cancel_pressed

## Altura do painel (px no espaço de referência 720×1280); o conteúdo rola se não couber.
const HEIGHT_PX: float = 1120.0
## Quadros por linha nas grades de itens.
const COLUMNS: int = 5
## Lado (px) de cada quadro de item.
const SLOT_PX: float = 96.0
const GOLD_COLOR: Color = Color(1.0, 0.84, 0.3)
const OK_COLOR: Color = Color(0.5, 0.95, 0.5)
const PROBLEM_COLOR: Color = Color(1.0, 0.45, 0.4)
const MUTED: Color = Color(1, 1, 1, 0.65)
## Fundo e borda dos cartões (o meu tem a borda dourada; o do outro, azulada).
const CARD_BG: Color = Color(0.07, 0.06, 0.1, 0.8)
const MY_BORDER: Color = Color(0.85, 0.66, 0.32, 0.9)
const THEIR_BORDER: Color = Color(0.45, 0.62, 0.9, 0.9)
## Segundos sem digitar até o valor das moedas valer.
const GOLD_APPLY_DELAY: float = 0.8
## Altura (px) máxima da mochila aberta (rola dentro).
const PICKER_HEIGHT_PX: float = 300.0
## Lado (px) do selo X / certo no canto de cada cartão.
const CHIP_PX: int = 40
## Folga (px) entre a borda do cartão e o que tem dentro.
const CARD_PADDING_PX: int = 18

var _state: TradeState = null
## Minha mochila atual (para escolher o que oferecer).
var _bag: Array[InventoryState.Item] = []
## Minhas moedas (todas, não só as oferecidas).
var _gold_total: int = 0
## Oferta aplicada (a que eu pedi por último; o servidor pode demorar a responder; toques seguidos partem daqui).
var _uids: Array[String] = []
var _gold: int = 0
## Segundos até "Confirmar" valer / da contagem final (−1 = sem contagem), contados aqui a partir do estado.
var _confirm_left: float = 0.0
var _countdown_left: float = -1.0

var _scroll: ScrollContainer = null
var _my_title: Label = null
var _my_chip: TextureRect = null
var _my_grid: GridContainer = null
var _gold_field: LineEdit = null
var _gold_hint: Label = null
var _gold_timer: Timer = null
var _picker_card: VBoxContainer = null
var _picker_label: Label = null
var _picker: GridContainer = null
var _their_title: Label = null
var _their_chip: TextureRect = null
var _their_grid: GridContainer = null
var _their_names: Label = null
var _their_gold: Label = null
var _status_box: PanelContainer = null
var _status: Label = null
var _confirm_button: Button = null
var _picker_open: bool = false


func _init() -> void:
	super(HEIGHT_PX)
	set_title(I18n.t("trade.title"))
	I18n.changed().connect(func() -> void:
		if _state != null:
			show_state(_state))
	back_button.visible = false
	close_pressed.connect(cancel_pressed.emit)
	var scroll: ScrollContainer = ScrollContainer.new()
	_scroll = scroll
	# Toque um pouco torto não vira rolagem ([constant PixelMenuPanel.SCROLL_DEADZONE_PX]).
	scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	scroll.add_child(column)

	# --- Cartão do outro (em cima: o que ele oferece vem primeiro) ---
	var theirs: VBoxContainer = _make_card(column, THEIR_BORDER)
	var their_header: HBoxContainer = HBoxContainer.new()
	theirs.add_child(their_header)
	_their_title = PixelMenuPanel.make_label("", GOLD_COLOR)
	_their_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_their_title.clip_text = true
	_their_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	their_header.add_child(_their_title)
	_their_chip = _make_chip()
	their_header.add_child(_their_chip)
	_their_grid = _make_grid()
	theirs.add_child(_their_grid)
	_their_names = PixelMenuPanel.make_label("", Color(1, 1, 1, 0.8))
	_their_names.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	theirs.add_child(_their_names)
	_their_gold = PixelMenuPanel.make_label("", GOLD_COLOR)
	theirs.add_child(_their_gold)

	# --- Meu cartão (embaixo; a mochila abre aqui dentro) ---
	var mine: VBoxContainer = _make_card(column, MY_BORDER)
	var my_header: HBoxContainer = HBoxContainer.new()
	mine.add_child(my_header)
	_my_title = PixelMenuPanel.make_label("", GOLD_COLOR)
	_my_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_my_title.clip_text = true
	_my_title.autowrap_mode = TextServer.AUTOWRAP_OFF
	my_header.add_child(_my_title)
	_my_chip = _make_chip()
	my_header.add_child(_my_chip)
	_my_grid = _make_grid()
	mine.add_child(_my_grid)
	mine.add_child(_build_gold_row())
	_picker_card = VBoxContainer.new()
	_picker_card.add_theme_constant_override("separation", 8)
	_picker_card.visible = false
	mine.add_child(_picker_card)
	_picker_card.add_child(PixelMenuPanel.make_divider())
	_picker_label = PixelMenuPanel.make_label(I18n.t("trade.your_bag"), Color(1, 1, 1, 0.8))
	_picker_card.add_child(_picker_label)
	var picker_scroll: ScrollContainer = ScrollContainer.new()
	picker_scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	picker_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	picker_scroll.custom_minimum_size = Vector2(0.0, PICKER_HEIGHT_PX)
	_picker_card.add_child(picker_scroll)
	_picker = _make_grid()
	picker_scroll.add_child(_picker)

	# --- Situação e botões (fora da rolagem: sempre à vista) ---
	_status_box = PanelContainer.new()
	body.add_child(_status_box)
	_status = PixelMenuPanel.make_label("")
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_box.add_child(_status)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	body.add_child(buttons)
	_confirm_button = PixelMenuPanel.make_button(I18n.t("common.confirm"))
	_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Confirmar a troca vai ao servidor: toque duplo não manda duas confirmações.
	UiFx.guard(_confirm_button)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	buttons.add_child(_confirm_button)
	var cancel: Button = PixelMenuPanel.make_button(I18n.t("common.cancel"))
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(cancel_pressed.emit)
	buttons.add_child(cancel)

	_gold_timer = Timer.new()
	_gold_timer.one_shot = true
	_gold_timer.wait_time = GOLD_APPLY_DELAY
	_gold_timer.timeout.connect(_commit_gold)
	add_child(_gold_timer)


## true enquanto há uma troca aberta (do primeiro estado até [method clear]).
func is_active() -> bool:
	return _state != null


## Chegou o estado da troca (abriu ou mudou): redesenha tudo.
func show_state(state: TradeState) -> void:
	var opened: bool = _state == null
	_state = state
	_uids = state.my_uids()
	_gold = state.my_gold
	_confirm_left = state.confirm_in
	_countdown_left = state.countdown
	if opened:
		_set_picker_visible(false)
	_their_title.text = state.partner_name
	_my_title.text = Network.instance.username if Network.instance != null and not Network.instance.username.is_empty() else I18n.t("trade.you")
	# Confirmei: a mochila some (qualquer mudança na oferta zera a confirmação).
	if state.my_confirmed:
		_set_picker_visible(false)
	_fill_grid(_my_grid, state.my_items, true)
	_fill_grid(_their_grid, state.their_items, false)
	var names: PackedStringArray = []
	for item: InventoryState.Item in state.their_items:
		names.append(item.display_name())
	_their_names.text = ", ".join(names) if not names.is_empty() else I18n.t("trade.no_items")
	_their_gold.text = I18n.t("trade.gold", {"n": InventoryView.format_gold(state.their_gold)})
	# Não atropela o que a pessoa está digitando.
	if not _gold_field.has_focus() or _gold_timer.is_stopped():
		_show_gold_in_field()
	_refresh_picker()
	_refresh_status()


## A troca acabou (aconteceu ou foi cancelada): esquece o estado.
func clear() -> void:
	_state = null
	_uids = []
	_gold = 0
	_gold_timer.stop()


## Minha mochila mudou (para a lista do "Adicionar item").
func show_inventory(inventory: InventoryState) -> void:
	_bag.clear()
	if inventory != null:
		_bag.append_array(inventory.bag)
	_refresh_picker()


## Minhas moedas mudaram.
func set_gold(amount: int) -> void:
	_gold_total = amount
	_refresh_status()


func _process(delta: float) -> void:
	if _state == null or not visible:
		return
	var before_confirm: int = ceili(_confirm_left)
	var before_count: int = ceili(_countdown_left)
	_confirm_left = maxf(0.0, _confirm_left - delta)
	if _countdown_left >= 0.0:
		_countdown_left = maxf(0.0, _countdown_left - delta)
	if ceili(_confirm_left) != before_confirm or ceili(_countdown_left) != before_count:
		_refresh_status()


## Cartão com fundo escuro e borda [param border]; devolve a coluna de dentro (já dentro de [param parent]).
func _make_card(parent: Control, border: Color) -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.border_color = border
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(4.0)
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, CARD_PADDING_PX)
	card.add_child(margin)
	var inner: VBoxContainer = VBoxContainer.new()
	inner.add_theme_constant_override("separation", 8)
	margin.add_child(inner)
	return inner


## Linha das minhas moedas: ícone, campo digitável, "Tudo" e "Zerar".
func _build_gold_row() -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var coin: TextureRect = TextureRect.new()
	coin.texture = PixelMenuPanel.icon_texture("icon_coin", 40)
	coin.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	coin.custom_minimum_size = Vector2(44.0, 0.0)
	row.add_child(coin)
	_gold_field = LineEdit.new()
	_gold_field.theme_type_variation = &"PixelLineEdit"
	_gold_field.max_length = 10
	_gold_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_gold_field.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	_gold_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gold_field.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gold_field.select_all_on_focus = true
	_gold_field.add_theme_font_size_override("font_size", 34)
	_gold_field.add_theme_color_override("font_color", GOLD_COLOR)
	_gold_field.text_changed.connect(_on_gold_text_changed)
	_gold_field.text_submitted.connect(func(_text: String) -> void:
		_commit_gold()
		_gold_field.release_focus())
	_gold_field.focus_exited.connect(_commit_gold)
	row.add_child(_gold_field)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.add_child(row)
	_gold_hint = PixelMenuPanel.make_label("", MUTED)
	_gold_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_gold_hint.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	box.add_child(_gold_hint)
	return box


## Selo de situação do cartão: um X (ainda não confirmou) ou o certo verde (confirmou), em pixel art.
func _make_chip() -> TextureRect:
	var chip: TextureRect = TextureRect.new()
	chip.custom_minimum_size = Vector2(CHIP_PX, CHIP_PX)
	chip.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return chip


func _make_grid() -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	return grid


## Enche [param grid] com um quadro por item (e quadros vazios até completar a linha). [param mine]: tocar num item
## tira da minha oferta e tocar num quadro vazio abre a mochila.
func _fill_grid(grid: GridContainer, items: Array[InventoryState.Item], mine: bool) -> void:
	for child: Node in grid.get_children():
		child.queue_free()
	var total: int = maxi(COLUMNS, ceili(float(items.size()) / COLUMNS) * COLUMNS)
	for i: int in total:
		var slot: ItemSlot = ItemSlot.new()
		slot.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
		if i < items.size():
			var item: InventoryState.Item = items[i]
			slot.show_item(item)
			if mine:
				slot.pressed.connect(_remove_item.bind(item.uid))
		elif mine:
			slot.show_item(null, "+")
			slot.pressed.connect(_set_picker_visible.bind(true))
		else:
			slot.show_item(null)
			slot.disabled = true
		grid.add_child(slot)


## Mochila sem o que já ofereci: tocar põe na oferta.
func _refresh_picker() -> void:
	if _picker == null or not _picker_open:
		return
	var free: Array[InventoryState.Item] = []
	for item: InventoryState.Item in _bag:
		if not _uids.has(item.uid):
			free.append(item)
	for child: Node in _picker.get_children():
		child.queue_free()
	for item: InventoryState.Item in free:
		var slot: ItemSlot = ItemSlot.new()
		slot.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
		slot.show_item(item)
		slot.pressed.connect(_add_item.bind(item.uid))
		_picker.add_child(slot)
	_picker_label.text = I18n.t("trade.your_bag") if not free.is_empty() else I18n.t("trade.bag_empty")


func _set_picker_visible(shown: bool) -> void:
	_picker_open = shown
	_picker_card.visible = shown
	_refresh_picker()
	# Abriu: rola até a mochila (senão ela abre fora da vista, embaixo dos cartões).
	if shown and is_inside_tree():
		get_tree().process_frame.connect(_scroll.ensure_control_visible.bind(_picker_card), CONNECT_ONE_SHOT)


func _add_item(uid: String) -> void:
	if _uids.has(uid):
		return
	_uids.append(uid)
	offer_changed.emit(_uids.duplicate(), _gold)


func _remove_item(uid: String) -> void:
	if not _uids.has(uid):
		return
	_uids.erase(uid)
	offer_changed.emit(_uids.duplicate(), _gold)


## Valor que está no campo (só dígitos; vazio = 0), limitado ao que eu tenho.
func _typed_gold() -> int:
	var digits: String = _gold_field.text.strip_edges()
	if digits.is_empty():
		return 0
	return clampi(int(digits), 0, _gold_total)


## true se o campo mostra um valor ainda não aplicado.
func _gold_dirty() -> bool:
	return _typed_gold() != _gold


## Só dígitos no campo; cada tecla (re)começa a espera de [constant GOLD_APPLY_DELAY] s.
func _on_gold_text_changed(text: String) -> void:
	var digits: String = ""
	for c: String in text:
		if c >= "0" and c <= "9":
			digits += c
	if digits != text:
		_gold_field.text = digits
		_gold_field.caret_column = digits.length()
	if _gold_timer.is_inside_tree():
		_gold_timer.start()
	_refresh_status()


## Aplica o valor digitado (limitado ao que eu tenho) e manda a oferta, se mudou.
func _commit_gold() -> void:
	_gold_timer.stop()
	if _state == null:
		return
	var amount: int = _typed_gold()
	_gold_field.text = str(amount)
	if amount != _gold:
		_gold = amount
		offer_changed.emit(_uids.duplicate(), _gold)
	_refresh_status()


func _show_gold_in_field() -> void:
	_gold_field.text = str(_gold)


## "Confirmar": com um valor digitado ainda não aplicado, o botão é "Aplicar valor" e só aplica.
func _on_confirm_pressed() -> void:
	if _gold_dirty():
		_commit_gold()
		return
	confirm_pressed.emit()


## Chips de cada lado, o texto de moedas, a linha de situação e o botão "Confirmar".
func _refresh_status() -> void:
	if _gold_hint != null:
		_gold_hint.text = I18n.t("trade.gold_max", {"n": InventoryView.format_gold(_gold_total)})
	if _state == null or _status == null:
		return
	_set_chip(_my_chip, _state.my_confirmed)
	_set_chip(_their_chip, _state.their_confirmed)
	var lines: PackedStringArray = []
	var color: Color = Color(1, 1, 1)
	var tint: Color = Color(1, 1, 1, 0.06)
	if _countdown_left >= 0.0:
		lines.append(I18n.t("trade.countdown", {"n": maxi(1, ceili(_countdown_left))}))
		color = OK_COLOR
		tint = Color(0.3, 0.8, 0.4, 0.2)
	else:
		if not _state.problem.is_empty():
			lines.append(_state.problem)
			color = PROBLEM_COLOR
			tint = Color(0.9, 0.3, 0.25, 0.2)
		if _state.their_confirmed:
			lines.append(I18n.t("trade.they_confirmed", {"name": _state.partner_name}))
		if _state.my_confirmed:
			lines.append(I18n.t("trade.you_confirmed", {"name": _state.partner_name}))
		if lines.is_empty():
			lines.append(I18n.t("trade.check_offers"))
	_status.text = "\n".join(lines)
	_status.add_theme_color_override("font_color", color)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = tint
	box.set_corner_radius_all(6)
	box.set_content_margin_all(10.0)
	_status_box.add_theme_stylebox_override("panel", box)
	var dirty: bool = _gold_dirty()
	var waiting: int = ceili(_confirm_left)
	_confirm_button.disabled = not dirty and (_state.my_confirmed or waiting > 0 or not _state.problem.is_empty() or _countdown_left >= 0.0)
	if dirty:
		_confirm_button.text = I18n.t("trade.apply")
	elif waiting > 0:
		_confirm_button.text = I18n.t("trade.confirm_wait", {"n": waiting})
	else:
		_confirm_button.text = I18n.t("trade.confirmed") if _state.my_confirmed else I18n.t("common.confirm")


## X (não confirmou) ou certo verde (confirmou) no canto do cartão.
func _set_chip(chip: TextureRect, confirmed: bool) -> void:
	chip.texture = PixelMenuPanel.icon_texture("icon_check" if confirmed else "icon_close", CHIP_PX)
