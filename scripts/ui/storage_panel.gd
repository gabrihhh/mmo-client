class_name StoragePanel
extends PanelContainer
## Tela do **Armazém** ([JOGO-26]), em tela inteira (variação `FullScreenPanel`, [CLI-07]), feita por código. Abre
## pelo botão "Armazém" (baú) que aparece perto do baú grande da praça ([Hud]).
##
## ```
## ┌──────── Armazém ──────── [X]┐
## │ (●) 1.234 moedas              │
## │ Armazém 12/40                 │
## │ [1][2]  [+ Aba · 7.500]       │  abas de pasta de 20 espaços ([PixelTabBar]); comprar pede 2º toque
## │ [■][■][■][■][■]               │  aba aberta (4 × 5): tocar tira p/ a mochila
## │ ...                           │
## │ Mochila 8/30 · toque p/ guardar│
## │ [■][■][■][■][■] (rola)        │  só a mochila (vestido não entra)
## │ mensagem                      │
## │ [Voltar]                      │
## └───────────────────────────────┘
## ```
## O armazém chega no próprio `inventory` ([member InventoryState.storage]); o servidor confere a distância, os
## espaços e as moedas.

## Tocou num item da mochila: guardar [param uid].
signal put_requested(uid: String)
## Tocou num item do armazém: tirar [param uid] para a mochila.
signal take_requested(uid: String)
## Confirmou a compra de mais uma aba.
signal buy_tab_requested
## Fechar (X ou Voltar).
signal close_pressed

## Espaços por aba. ATENÇÃO: = STORAGE_TAB_SIZE em mmo-server/src/items/storage.ts.
const TAB_SIZE: int = 20
## Lado (px) de cada espaço das grades.
const SLOT_PX: float = 104.0
## PC: colunas da mochila (metade da direita da janela larga) e espaço (px) entre as duas metades.
const DESKTOP_BAG_COLUMNS: int = 6
const DESKTOP_COLUMN_GAP: int = 28
const GOLD_COLOR: Color = Color(1.0, 0.84, 0.3)
const FAIL_COLOR: Color = Color(1.0, 0.45, 0.4)
const HINT_COLOR: Color = Color(1, 1, 1, 0.6)

var _inventory: InventoryState = null
var _gold: int = 0
## Aba aberta (0 = primeira) e se o "+ Aba" já levou o 1º toque.
var _tab: int = 0
var _confirm_buy: bool = false
var _gold_label: Label = null
var _storage_label: Label = null
## Abas de pasta "1", "2"... ([PixelTabBar]); o "+ Aba" fica no fim da linha delas ([member PixelTabBar.row]).
var _tab_bar: PixelTabBar = null
var _buy_button: Button = null
var _storage_grid: GridContainer = null
var _bag_label: Label = null
var _bag_grid: GridContainer = null
var _message: Label = null


func _init() -> void:
	theme_type_variation = &"FullScreenPanel"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	I18n.changed().connect(_refresh)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)

	var header: Control = Control.new()
	header.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	column.add_child(header)
	var title: Label = _label(I18n.t("hud.storage"), 44, Color.WHITE)
	I18n.bind(title, "hud.storage")
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(title)
	var close: Button = PixelMenuPanel.make_close_button()
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.offset_left = -PixelMenuPanel.TOUCH_MIN_PX
	close.offset_bottom = PixelMenuPanel.TOUCH_MIN_PX
	close.pressed.connect(close_pressed.emit)
	header.add_child(close)

	var gold_row: HBoxContainer = HBoxContainer.new()
	gold_row.add_theme_constant_override("separation", 10)
	var coin: InventoryView.CoinIcon = InventoryView.CoinIcon.new()
	coin.custom_minimum_size = Vector2(36.0, 36.0)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gold_row.add_child(coin)
	_gold_label = _label(I18n.t("common.coins", {"n": 0}), 28, GOLD_COLOR)
	# Sem quebra de linha e ocupando a linha: com quebra, a HBox espreme o texto e ele sai uma letra por linha.
	_gold_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_row.add_child(_gold_label)
	column.add_child(gold_row)

	# Celular: armazém em cima e mochila embaixo. PC: janela larga, armazém à esquerda e mochila à direita.
	var left: BoxContainer = column
	var right: BoxContainer = column
	if InputActions.is_desktop():
		var columns: HBoxContainer = HBoxContainer.new()
		columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
		columns.add_theme_constant_override("separation", DESKTOP_COLUMN_GAP)
		column.add_child(columns)
		left = VBoxContainer.new()
		right = VBoxContainer.new()
		for half: BoxContainer in [left, right]:
			half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			half.add_theme_constant_override("separation", 12)
			columns.add_child(half)
	_storage_label = _label(I18n.t("hud.storage"), 24, Color.WHITE)
	left.add_child(_storage_label)
	_tab_bar = PixelTabBar.new()
	_tab_bar.tab_selected.connect(func(id: String) -> void: _open_tab(int(id)))
	left.add_child(_tab_bar)
	_storage_grid = _grid()
	left.add_child(_storage_grid)

	_bag_label = _label(I18n.t("inventory.tab_bag"), 24, Color.WHITE)
	right.add_child(_bag_label)
	var scroll: ScrollContainer = ScrollContainer.new()
	# Toque um pouco torto não vira rolagem ([constant PixelMenuPanel.SCROLL_DEADZONE_PX]).
	scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_bag_grid = _grid()
	if InputActions.is_desktop():
		_bag_grid.columns = DESKTOP_BAG_COLUMNS
	scroll.add_child(_bag_grid)

	_message = _label("", 24, HINT_COLOR)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_message)
	var back: Button = PixelMenuPanel.make_button(I18n.t("common.back"))
	I18n.bind(back, "common.back")
	back.custom_minimum_size = Vector2(0.0, 88.0)
	back.pressed.connect(close_pressed.emit)
	column.add_child(back)
	_refresh()


## Inventário novo (inclui o armazém): refaz as grades.
func show_inventory(inventory: InventoryState) -> void:
	_inventory = inventory
	_confirm_buy = false
	if is_node_ready():
		_refresh()


## Moedas do personagem (o "+ Aba" desliga sem moedas).
func set_gold(amount: int) -> void:
	if amount == _gold:
		return
	_gold = amount
	if is_node_ready():
		_refresh()


## Aviso (recusa do servidor: longe, cheio, sem moedas...).
func show_notice(text: String) -> void:
	_confirm_buy = false
	if is_node_ready():
		_refresh()
		_show_message(text, FAIL_COLOR)


func _refresh() -> void:
	_gold_label.text = I18n.t("common.coins", {"n": InventoryView.format_gold(_gold)})
	var storage: Array[InventoryState.Item] = []
	var capacity: int = TAB_SIZE
	var tab_cost: int = 0
	var bag: Array[InventoryState.Item] = []
	var bag_capacity: int = 0
	if _inventory != null:
		storage = _inventory.storage
		capacity = maxi(TAB_SIZE, _inventory.storage_capacity)
		tab_cost = _inventory.storage_tab_cost
		bag = _inventory.bag
		bag_capacity = _inventory.bag_capacity
	var tabs: int = ceili(float(capacity) / TAB_SIZE)
	_tab = clampi(_tab, 0, tabs - 1)
	_storage_label.text = I18n.t("storage.count", {"n": storage.size(), "max": capacity})
	_bag_label.text = I18n.t("storage.bag_count", {"n": bag.size(), "max": bag_capacity})

	_tab_bar.clear_tabs()
	if _buy_button != null:
		_tab_bar.row.remove_child(_buy_button)
		_buy_button.queue_free()
	for i: int in range(tabs):
		var tab: Button = _tab_bar.add_tab(str(i), str(i + 1))
		tab.custom_minimum_size = Vector2(PixelMenuPanel.TOUCH_MIN_PX, PixelMenuPanel.TOUCH_MIN_PX)
		tab.size_flags_horizontal = Control.SIZE_FILL
	_tab_bar.select(str(_tab))
	var buy: Button = PixelMenuPanel.make_button(I18n.t("storage.confirm_tab" if _confirm_buy else "storage.buy_tab", {"n": InventoryView.format_gold(tab_cost)}))
	buy.custom_minimum_size = Vector2(0.0, 64.0)
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buy.disabled = _gold < tab_cost
	if _confirm_buy:
		# Nasce no lugar do "+ Aba": o 2º toque de um toque duplo não pode confirmar a compra.
		UiFx.hold_off(buy)
	buy.pressed.connect(_on_buy_pressed)
	_tab_bar.row.add_child(buy)
	_buy_button = buy

	_fill(_storage_grid, storage.slice(_tab * TAB_SIZE, (_tab + 1) * TAB_SIZE), TAB_SIZE, take_requested)
	_fill(_bag_grid, bag, bag.size(), put_requested)
	if _confirm_buy:
		_show_message(I18n.t("storage.tap_again"), GOLD_COLOR)
	elif _gold < tab_cost:
		_show_message(I18n.t("storage.tab_cost", {"n": InventoryView.format_gold(tab_cost)}), HINT_COLOR)
	else:
		_show_message("", HINT_COLOR)


## Enche [param grid] com [param items] e espaços vazios até [param slots]; tocar num item emite [param action].
func _fill(grid: GridContainer, items: Array[InventoryState.Item], slots: int, action: Signal) -> void:
	for child: Node in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	for i: int in range(maxi(slots, items.size())):
		var view: ItemSlot = ItemSlot.new()
		view.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
		if i < items.size():
			var item: InventoryState.Item = items[i]
			view.show_item(item)
			view.pressed.connect(func() -> void: action.emit(item.uid))
		else:
			view.show_item(null)
			view.disabled = true
		grid.add_child(view)


func _open_tab(index: int) -> void:
	_tab = index
	_confirm_buy = false
	_refresh()


func _on_buy_pressed() -> void:
	if _confirm_buy:
		_confirm_buy = false
		buy_tab_requested.emit()
		_show_message(I18n.t("shop.buying"), HINT_COLOR)
		return
	_confirm_buy = true
	_refresh()


func _show_message(text: String, color: Color) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)


func _grid() -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = 5
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	return grid


static func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
