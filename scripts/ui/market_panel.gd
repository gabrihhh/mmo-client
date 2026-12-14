class_name MarketPanel
extends PanelContainer
## Tela do **Mercado** entre jogadores ([JOGO-25]), em tela inteira (variação `FullScreenPanel`, [CLI-07]), feita por
## código. Abre pelo botão "Mercado" (moeda) que aparece perto da tenda do Mercador ([Hud]). Um mercado só para o jogo
## inteiro: tudo vem do servidor, que confere a distância, as moedas, a mochila e quem compra primeiro.
##
## Abas:
## - **Comprar:** busca (nome do item ou do conjunto), filtro por slot, ordem (menor preço / mais novos), páginas de
##   20. Cada linha: ícone, nome +N com os atributos, vendedor e quando vence, e o botão do preço (toque abre "Tem certeza?" com
##   Sim/Não; só o Sim compra).
## - **Vender:** escolher um item da mochila, digitar o preço; mostra a taxa de 5% (paga agora, volta se cancelar ou
##   vencer); "Anunciar" desliga sem moedas para a taxa.
## - **Meus anúncios:** ativos (Cancelar), vencidos (Retirar) e vendidos (para quem), com o contador N/10.

signal list_requested(query: String, slot: String, sort: String, page: int)
signal mine_requested
signal sell_requested(uid: String, price: int)
signal buy_requested(listing_id: String)
signal cancel_requested(listing_id: String)
signal close_pressed

## Taxa de anunciar. ATENÇÃO: = MARKET_FEE_RATE / MAX_PRICE em mmo-server/src/items/market.ts (só para a prévia).
const FEE_RATE: float = 0.05
const MAX_PRICE: int = 1000000000
const SLOT_PX: float = 96.0
## PC: colunas das listas (comprar, meus anúncios) e da grade de vender — a janela fica larga ([method Hud._apply_desktop_column]).
const DESKTOP_LIST_COLUMNS: int = 2
const DESKTOP_SELL_COLUMNS: int = 9
const GOLD_COLOR: Color = Color(1.0, 0.84, 0.3)
const FAIL_COLOR: Color = Color(1.0, 0.45, 0.4)
const OK_COLOR: Color = Color(0.5, 1.0, 0.5)
const HINT_COLOR: Color = Color(1, 1, 1, 0.6)
## Filtros de slot (id → rótulo; "" = todos).
const SLOT_FILTERS: Dictionary[String, String] = {"": "market.filter_all", "hand": "card_slot.hand", "head": "card_slot.head", "chest": "card_slot.chest", "feet": "card_slot.feet"}
## Ícone pixel art de cada filtro e de cada aba (`assets/ui/pixel/`, de `tools/ui/make_pixel_ui.gd`).
const SLOT_ICONS: Dictionary[String, String] = {"": "icon_bag", "hand": "sword", "head": "icon_helm", "chest": "icon_armor", "feet": "icon_boot"}
const TAB_ICONS: Dictionary[String, String] = {"buy": "icon_bag", "sell": "icon_coin", "mine": "icon_list"}
## Abas (id → rótulo).
const TAB_TITLES: Dictionary[String, String] = {"buy": "market.tab.buy", "sell": "market.tab.sell", "mine": "market.tab.mine"}

var _inventory: InventoryState = null
var _gold: int = 0
var _tab: String = "buy"
var _query: String = ""
var _slot: String = ""
var _sort: String = "price"
var _page: int = 0
var _pages: int = 1
## Anúncio que o jogador tocou e espera o "Sim" do diálogo de confirmação (vazio = nenhum).
var _confirm_id: String = ""
## Aviso "Tem certeza que deseja comprar?" (Sim/Não), desenhado por cima do painel (não é janela do sistema: no
## celular a janela pop-up do Godot não é confiável). Só o Sim envia `buy_requested`.
var _confirm_overlay: Control = null
var _confirm_text: Label = null
var _sell_uid: String = ""
var _page_listings: Array[MarketListing] = []
var _mine: Array[MarketListing] = []
var _max_listings: int = 10

var _gold_label: Label = null
## Abas de pasta Comprar / Vender / Meus anúncios ([PixelTabBar]).
var _tab_bar: PixelTabBar = null
var _sections: Dictionary[String, Control] = {}
var _search: LineEdit = null
var _slot_buttons: Dictionary[String, Button] = {}
var _sort_button: Button = null
var _buy_list: GridContainer = null
var _page_label: Label = null
var _sell_grid: GridContainer = null
var _sell_selected: Label = null
var _price_field: LineEdit = null
var _fee_label: Label = null
var _sell_button: Button = null
var _mine_label: Label = null
var _mine_list: GridContainer = null
var _message: Label = null


func _init() -> void:
	theme_type_variation = &"FullScreenPanel"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	I18n.changed().connect(_on_language_changed)
	visibility_changed.connect(func() -> void:
		if _confirm_overlay != null:
			_confirm_overlay.visible = false
			_confirm_id = ""
		if visible:
			_message.text = ""
			_request_page()
			mine_requested.emit())
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)

	var header: Control = Control.new()
	header.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	column.add_child(header)
	var title: Label = _label(I18n.t("hud.market"), 44, Color.WHITE)
	I18n.bind(title, "hud.market")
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
	_gold_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_row.add_child(_gold_label)
	column.add_child(gold_row)

	_tab_bar = PixelTabBar.new()
	column.add_child(_tab_bar)
	for tab: String in ["buy", "sell", "mine"]:
		I18n.bind(_tab_bar.add_tab(tab, I18n.t(TAB_TITLES[tab]), TAB_ICONS[tab]), TAB_TITLES[tab])
	_tab_bar.tab_selected.connect(_set_tab)

	_sections["buy"] = _build_buy()
	_sections["sell"] = _build_sell()
	_sections["mine"] = _build_mine()
	for tab: String in _sections:
		column.add_child(_sections[tab])

	_message = _label("", 24, HINT_COLOR)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_message)
	var back: Button = PixelMenuPanel.make_button(I18n.t("common.back"))
	I18n.bind(back, "common.back")
	back.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	back.pressed.connect(close_pressed.emit)
	column.add_child(back)
	_set_tab("buy")


func _build_buy() -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	var search_row: HBoxContainer = HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 8)
	box.add_child(search_row)
	_search = LineEdit.new()
	_search.theme_type_variation = &"PixelLineEdit"
	_search.placeholder_text = "market.search_placeholder"
	_search.max_length = 40
	_search.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_submitted.connect(func(_t: String) -> void: _do_search())
	search_row.add_child(_search)
	var go: Button = PixelMenuPanel.make_button(I18n.t("guild.search"))
	I18n.bind(go, "guild.search")
	go.custom_minimum_size = Vector2(150.0, PixelMenuPanel.TOUCH_MIN_PX)
	go.pressed.connect(_do_search)
	search_row.add_child(go)
	var filters: HFlowContainer = HFlowContainer.new()
	filters.add_theme_constant_override("h_separation", 6)
	filters.add_theme_constant_override("v_separation", 6)
	box.add_child(filters)
	for slot: String in SLOT_FILTERS:
		var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(I18n.t(SLOT_FILTERS[slot])), SLOT_ICONS[slot], 32)
		I18n.bind(button, SLOT_FILTERS[slot])
		button.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
		button.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
		# No HFlowContainer: largura do texto + folga (antes sobrava só o ícone com o texto escondido).
		# Já nasce marcado como aba (6 px de margem, _refresh_filters no _init): folga de 14 px de cada lado.
		PixelMenuPanel.fit_text_width(button, 28.0)
		button.pressed.connect(func() -> void:
			_slot = slot
			_page = 0
			_refresh_filters()
			_request_page())
		filters.add_child(button)
		_slot_buttons[slot] = button
	_sort_button = PixelMenuPanel.make_button("")
	_sort_button.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	_sort_button.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	# Fica no mesmo HFlowContainer dos filtros: sem corte, para a largura acompanhar o texto (ver filtros acima).
	_sort_button.clip_text = false
	_sort_button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	_sort_button.pressed.connect(func() -> void:
		_sort = "new" if _sort == "price" else "price"
		_page = 0
		_refresh_filters()
		_request_page())
	filters.add_child(_sort_button)
	_buy_list = _make_list()
	box.add_child(_scroll(_buy_list))
	var pager: HBoxContainer = HBoxContainer.new()
	pager.add_theme_constant_override("separation", 8)
	box.add_child(pager)
	var prev: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(""), "icon_arrow_left", 40)
	prev.custom_minimum_size = Vector2(110.0, PixelMenuPanel.TOUCH_MIN_PX)
	prev.pressed.connect(func() -> void:
		if _page > 0:
			_page -= 1
			_request_page())
	pager.add_child(prev)
	_page_label = _label("", 22, HINT_COLOR)
	_page_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pager.add_child(_page_label)
	var next: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(""), "icon_arrow_right", 40)
	next.custom_minimum_size = Vector2(110.0, PixelMenuPanel.TOUCH_MIN_PX)
	next.pressed.connect(func() -> void:
		if _page + 1 < _pages:
			_page += 1
			_request_page())
	pager.add_child(next)
	_refresh_filters()
	return box


func _build_sell() -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	var pick_hint: Label = _label(I18n.t("market.pick_item"), 22, HINT_COLOR)
	I18n.bind(pick_hint, "market.pick_item")
	box.add_child(pick_hint)
	_sell_grid = GridContainer.new()
	_sell_grid.columns = DESKTOP_SELL_COLUMNS if InputActions.is_desktop() else 5
	_sell_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	_sell_grid.add_theme_constant_override("h_separation", 12)
	_sell_grid.add_theme_constant_override("v_separation", 12)
	box.add_child(_scroll(_sell_grid))
	_sell_selected = _label(I18n.t("market.none_chosen"), 26, Color.WHITE)
	box.add_child(_sell_selected)
	_price_field = LineEdit.new()
	_price_field.theme_type_variation = &"PixelLineEdit"
	_price_field.placeholder_text = "market.price_placeholder"
	_price_field.max_length = 10
	_price_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_price_field.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	_price_field.text_changed.connect(func(text: String) -> void:
		var digits: String = ""
		for c: String in text:
			if c >= "0" and c <= "9":
				digits += c
		if digits != text:
			_price_field.text = digits
			_price_field.caret_column = digits.length()
		_refresh_sell_button())
	box.add_child(_price_field)
	_fee_label = _label("", 22, GOLD_COLOR)
	box.add_child(_fee_label)
	_sell_button = PixelMenuPanel.make_button(I18n.t("market.list_item"))
	_sell_button.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	_sell_button.pressed.connect(func() -> void:
		if not _sell_uid.is_empty() and _price() > 0:
			sell_requested.emit(_sell_uid, _price())
			_sell_button.disabled = true)
	box.add_child(_sell_button)
	return box


func _build_mine() -> Control:
	var box: VBoxContainer = VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	_mine_label = _label("", 22, HINT_COLOR)
	box.add_child(_mine_label)
	_mine_list = _make_list()
	box.add_child(_scroll(_mine_list))
	return box


# --- Dados que chegam ---

## Inventário novo: refaz a grade de vender (o item anunciado saiu da mochila).
func show_inventory(inventory: InventoryState) -> void:
	_inventory = inventory
	if is_node_ready():
		_refresh_sell()


## Ouro do jogador. Chamado a cada atualização do servidor (~20x por segundo) com o mesmo valor: só refaz as telas se
## o ouro mudou. Refazer a lista de compra apaga os botões de preço, e o botão sob o mouse/dedo piscava e perdia o
## clique (a compra "não ia").
func set_gold(amount: int) -> void:
	var changed: bool = amount != _gold
	_gold = amount
	if is_node_ready() and (changed or _gold_label.text.is_empty()):
		_gold_label.text = I18n.t("common.coins", {"n": InventoryView.format_gold(amount)})
		_refresh_sell_button()
		_refresh_buy_list()


## Página da busca chegou.
func show_page(listings: Array[MarketListing], total: int, page: int, page_size: int) -> void:
	_page_listings = listings
	_page = page
	_pages = maxi(1, ceili(float(total) / maxi(page_size, 1)))
	_confirm_id = ""
	if is_node_ready():
		_page_label.text = I18n.t("market.page", {"page": _page + 1, "pages": _pages, "n": total})
		_refresh_buy_list()


## Seus anúncios chegaram.
func show_mine(listings: Array[MarketListing], max_listings: int) -> void:
	_mine = listings
	_max_listings = max_listings
	if is_node_ready():
		_refresh_mine()


## Ação feita: mensagem e listas atualizadas.
func show_result(action: String, item_name: String, price: int, gold: int) -> void:
	match action:
		"sell":
			_show_message(I18n.t("market.listed", {"item": item_name, "price": _fmt(price), "fee": _fmt(gold)}), OK_COLOR)
			_sell_uid = ""
			_price_field.text = ""
			_refresh_sell()
		"buy":
			_show_message(I18n.t("smith.bought", {"item": item_name, "n": _fmt(price)}), OK_COLOR)
			_request_page()
		"cancel":
			_show_message(I18n.t("market.cancelled", {"item": item_name, "fee": _fmt(gold)}), OK_COLOR)


## Recusa do servidor (longe, sem moedas, já vendido…).
func show_notice(text: String) -> void:
	_confirm_id = ""
	if is_node_ready():
		_show_message(text, FAIL_COLOR)
		_refresh_sell_button()
		if _tab == "buy":
			_request_page()


# --- Telas ---

func _set_tab(tab: String) -> void:
	_tab = tab
	_confirm_id = ""
	_tab_bar.select(tab)
	for key: String in _sections:
		_sections[key].visible = key == tab
	if tab == "sell":
		_refresh_sell()
	elif tab == "mine":
		mine_requested.emit()


func _do_search() -> void:
	_query = _search.text.strip_edges()
	_page = 0
	_request_page()


func _request_page() -> void:
	list_requested.emit(_query, _slot, _sort, _page)


func _refresh_filters() -> void:
	for slot: String in _slot_buttons:
		PixelMenuPanel.mark_tab(_slot_buttons[slot], slot == _slot)
	_sort_button.text = I18n.t("market.sort_price") if _sort == "price" else I18n.t("market.sort_new")


func _refresh_buy_list() -> void:
	_clear(_buy_list)
	if _page_listings.is_empty():
		_buy_list.add_child(_label(I18n.t("market.nothing"), 22, HINT_COLOR))
		return
	for listing: MarketListing in _page_listings:
		var subtitle: String = I18n.t("market.seller_expires", {"name": listing.seller_name, "time": _duration(listing.expires_in)})
		var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(_fmt(listing.price)), "icon_coin", 32)
		button.custom_minimum_size = Vector2(220.0, PixelMenuPanel.TOUCH_MIN_PX)
		button.disabled = _gold < listing.price or listing.seller_name == Network.instance.username
		button.pressed.connect(_on_buy_pressed.bind(listing.id))
		_buy_list.add_child(_row(listing.item, subtitle, button))


## Toque no preço: abre "Tem certeza que deseja comprar?". Nada é comprado até o jogador tocar em Sim.
func _on_buy_pressed(listing_id: String) -> void:
	var listing: MarketListing = null
	for candidate: MarketListing in _page_listings:
		if candidate.id == listing_id:
			listing = candidate
			break
	if listing == null:
		return
	_confirm_id = listing_id
	if _confirm_overlay == null:
		_build_confirm_overlay()
	_confirm_text.text = I18n.t("market.confirm_text", {"item": listing.item.display_name(), "n": _fmt(listing.price)})
	_confirm_overlay.visible = true


## Monta (uma vez) o aviso de confirmação por cima de tudo: fundo escuro que bloqueia o toque + caixa com texto e Sim/Não.
func _build_confirm_overlay() -> void:
	_confirm_overlay = Control.new()
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_overlay.visible = false
	add_child(_confirm_overlay)
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_overlay.add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_overlay.add_child(center)
	var box: PanelContainer = PanelContainer.new()
	center.add_child(box)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	box.add_child(margin)
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(520.0, 0.0)
	column.add_theme_constant_override("separation", 20)
	margin.add_child(column)
	_confirm_text = _label("", 28, Color.WHITE)
	_confirm_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_confirm_text)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	var yes: Button = PixelMenuPanel.make_button(I18n.t("market.confirm_yes"))
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(_on_buy_confirmed)
	row.add_child(yes)
	var no: Button = PixelMenuPanel.make_button(I18n.t("market.confirm_no"))
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func() -> void:
		_confirm_id = ""
		_confirm_overlay.visible = false)
	row.add_child(no)


## "Sim" no aviso: só agora o pedido de compra vai ao servidor. Se o anúncio já foi vendido, o servidor recusa
## (`listing_gone`) e [method show_notice] avisa o jogador.
func _on_buy_confirmed() -> void:
	_confirm_overlay.visible = false
	var listing_id: String = _confirm_id
	_confirm_id = ""
	if not listing_id.is_empty():
		buy_requested.emit(listing_id)


func _refresh_sell() -> void:
	_clear(_sell_grid)
	var bag: Array[InventoryState.Item] = []
	if _inventory != null:
		bag = _inventory.bag
	var chosen: InventoryState.Item = null
	for item: InventoryState.Item in bag:
		var view: ItemSlot = ItemSlot.new()
		view.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
		view.show_item(item)
		view.drop_highlight = 1 if item.uid == _sell_uid else 0
		view.pressed.connect(func() -> void:
			_sell_uid = item.uid
			_refresh_sell())
		_sell_grid.add_child(view)
		if item.uid == _sell_uid:
			chosen = item
	if chosen == null:
		_sell_uid = ""
		_sell_selected.text = I18n.t("market.none_chosen") if not bag.is_empty() else I18n.t("market.bag_empty")
	else:
		_sell_selected.text = chosen.display_name()
	_refresh_sell_button()


func _refresh_sell_button() -> void:
	if _sell_button == null:
		return
	var price: int = _price()
	var fee: int = fee_for(price)
	if price <= 0:
		_fee_label.text = I18n.t("market.fee_rule")
	else:
		_fee_label.text = I18n.t("market.fee_value", {"n": _fmt(fee)})
	_sell_button.disabled = _sell_uid.is_empty() or price <= 0 or price > MAX_PRICE or _gold < fee
	_sell_button.text = I18n.t("market.list_item") if _gold >= fee or price <= 0 else I18n.t("market.fee_missing")


func _refresh_mine() -> void:
	var open: int = 0
	for listing: MarketListing in _mine:
		if listing.status != "sold":
			open += 1
	_mine_label.text = I18n.t("market.listings_count", {"n": open, "max": _max_listings})
	_clear(_mine_list)
	if _mine.is_empty():
		_mine_list.add_child(_label(I18n.t("market.no_listings"), 22, HINT_COLOR))
		return
	for listing: MarketListing in _mine:
		var subtitle: String = ""
		var button: Button = null
		match listing.status:
			"active":
				subtitle = I18n.t("market.price_expires", {"n": _fmt(listing.price), "time": _duration(listing.expires_in)})
				button = PixelMenuPanel.make_button(I18n.t("common.cancel"))
			"expired":
				subtitle = I18n.t("market.expired", {"n": _fmt(listing.price)})
				button = PixelMenuPanel.make_button(I18n.t("market.take_back"))
			_:
				subtitle = I18n.t("market.sold_to", {"n": _fmt(listing.price), "name": listing.buyer_name if listing.buyer_name != "" else I18n.t("market.someone")})
		if button != null:
			button.custom_minimum_size = Vector2(200.0, PixelMenuPanel.TOUCH_MIN_PX)
			button.pressed.connect(cancel_requested.emit.bind(listing.id))
		_mine_list.add_child(_row(listing.item, subtitle, button))


## Linha: ícone, nome +N (com os atributos embaixo), [param subtitle] e o botão [param action] (pode ser null).
func _row(item: InventoryState.Item, subtitle: String, action: Button) -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"PixelCard"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_PASS
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var slot: ItemSlot = ItemSlot.new()
	slot.custom_minimum_size = Vector2(SLOT_PX, SLOT_PX)
	slot.disabled = true
	slot.show_item(item)
	row.add_child(slot)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_child(_label(item.display_name(), 26, ItemIcons.set_color(item.set_name).lightened(0.35)))
	var attrs: Array[String] = []
	for id: String in ItemAttributes.IDS:
		if item.attrs.has(id):
			attrs.append("%s %d" % [ItemAttributes.title(id), item.attrs[id]])
	if not attrs.is_empty():
		texts.add_child(_label(" · ".join(attrs), 18, Color(1, 1, 1, 0.75)))
	texts.add_child(_label(subtitle, 20, HINT_COLOR))
	row.add_child(texts)
	if action != null:
		action.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(action)
	return panel


# --- Ajudantes ---

## Taxa de anunciar por [param price] (5%, para cima, mínimo 1). ATENÇÃO: = listingFee no servidor.
static func fee_for(price: int) -> int:
	return maxi(1, ceili(price * FEE_RATE)) if price > 0 else 0


func _price() -> int:
	var text: String = _price_field.text if _price_field != null else ""
	return text.to_int() if text.is_valid_int() else 0


static func _duration(seconds: int) -> String:
	if seconds >= 86400:
		return I18n.t("time.days", {"n": seconds / 86400})
	if seconds >= 3600:
		return I18n.t("time.hours", {"n": seconds / 3600})
	return I18n.t("time.minutes", {"m": maxi(1, seconds / 60)})


static func _fmt(amount: int) -> String:
	return InventoryView.format_gold(amount)


## Idioma trocado: refaz o que foi montado em código (listas, botões, rótulos com valores).
func _on_language_changed() -> void:
	if not is_node_ready():
		return
	_gold_label.text = I18n.t("common.coins", {"n": InventoryView.format_gold(_gold)})
	_refresh_filters()
	_refresh_buy_list()
	_refresh_sell()
	_refresh_mine()


func _show_message(text: String, color: Color) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)


static func _clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func _scroll(content: Control) -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	# Toque um pouco torto não vira rolagem ([constant PixelMenuPanel.SCROLL_DEADZONE_PX]).
	scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return scroll


static func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## Lista de anúncios: uma coluna no celular, [constant DESKTOP_LIST_COLUMNS] no PC (janela larga). Cada cartão enche a
## célula ([method _row]).
static func _make_list() -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = DESKTOP_LIST_COLUMNS if InputActions.is_desktop() else 1
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	return grid
