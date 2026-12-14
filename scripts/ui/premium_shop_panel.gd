class_name PremiumShopPanel
extends PixelMenuPanel
## Menu → "Loja" ([JOGO-27]): a Loja premium, aberta de qualquer lugar (sem NPC). No topo o saldo de Diamantes e o que
## está ativo (VIP, poção de XP, pedras, proteções). Abas de pasta ([PixelTabBar]):
## - **Vitrine**: o banner da semana (−20%) e as 3 ofertas do dia (−15% a −30%), com "acaba em 2 d 4 h"; iguais para
##   todos e trocadas pelo servidor (virada do dia/semana de Brasília).
## - **Loja**: sub-abas **Visual** (cosméticos, [JOGO-37]), **VIP**, **Conveniência** (inclui +10 mochila e Trocar o
##   nome, [JOGO-38]) e **Poder**.
## - **Diamantes**: os pacotes, em cartões com montes crescentes e os selos "1ª em dobro" e "Melhor valor".
## - **Histórico**.
## Cada produto é um **cartão** com o item em 3D ([ItemPreview3D]; os outros com ícone), preço com o cheio riscado
## quando há desconto e o selo **"Adquirido"** no que já tem (cosmético: botão **"Usar"** abre o Guarda-roupa). Tocar
## no cartão abre o **detalhe**: o próprio personagem em 3D vestindo o item ([CharacterPreview]; arrastar gira), preço
## e Comprar. Comprar pede **confirmação** (1º toque arma, 2º compra, trava de 0,6 s) e uma compra por vez
## ("Aguarde…"). O preço mostrado vai junto ([signal buy_requested]); se a oferta virou, o servidor manda o preço novo
## ([method show_price_changed]) e pede confirmação de novo. Sem Diamantes, leva aos pacotes. Convidado vê a Loja, mas
## o botão pede para criar conta. Tudo vem do servidor ([PremiumState]); o servidor decide a compra e o preço.
## Hoje os pacotes só funcionam com a compra de TESTE do servidor de dev; a compra real é a etapa 2 ([INFRA-14]).

## Abriu a Loja: pede saldo/catálogo ([method Network.send_premium_open]).
signal open_requested
## Comprar o produto [param product_id] pelo preço [param expected_price] que a tela mostrou (já confirmado).
signal buy_requested(product_id: String, expected_price: int)
## Comprar o pacote de Diamantes [param pack_id].
signal pack_requested(pack_id: String)
## Abriu a aba Histórico: pede a lista.
signal history_requested
## "Usar" num cosmético que já tem: abrir o Guarda-roupa (Inventário → Visual).
signal wardrobe_requested
## Cartão "Trocar o nome": abrir a tela de trocar o nome.
signal rename_requested

## Altura do painel (px).
const HEIGHT_PX: float = 1180.0
## PC: largura (px) da janela a partir da qual os cartões ficam em 2 colunas.
const DESKTOP_TWO_COLUMNS_PX: float = 1000.0
const NAME_COLOR: Color = Color(1.0, 0.84, 0.3)
const DIM_COLOR: Color = Color(1, 1, 1, 0.7)
const DIAMOND_COLOR: Color = Color(0.55, 0.9, 1.0)
const OK_COLOR: Color = Color(0.5, 1.0, 0.5)
const ERROR_COLOR: Color = Color(1.0, 0.45, 0.4)
const SALE_COLOR: Color = Color(1.0, 0.55, 0.3)
## Fundo dos cartões (escuro, borda dourada) e do banner.
const CARD_COLOR: Color = Color(0.12, 0.09, 0.07, 0.92)
const BANNER_COLOR: Color = Color(0.22, 0.12, 0.05, 0.95)
const CARD_BORDER: Color = Color(0.83, 0.62, 0.26, 0.8)
## Altura (px) do personagem 3D no detalhe.
const DETAIL_PREVIEW_PX: float = 520.0
## Chave do texto de quem é convidado ([I18n]).
const GUEST_TEXT: String = "shop.guest"
## Ícone 2D (assets/ui/pixel) dos produtos que não têm 3D.
const PRODUCT_ICONS: Dictionary[String, String] = {
	"vip_30d": "icon_diamond",
	"storage_tab": "icon_chest",
	"market_slots": "icon_list",
	"bag_slots": "icon_bag",
	"rename": "icon_speech",
	"xp_boost_1h": "icon_potion",
	"upgrade_stone": "sword",
	"death_protection": "icon_armor",
}
## Abas: id → chave do texto ([I18n]). As quatro de produto usam os ids de [PremiumState] CATEGORY_*.
const _TABS: Dictionary[String, String] = {
	PremiumState.CATEGORY_VISUAL: "shop.tab.visual",
	PremiumState.CATEGORY_VIP: "shop.tab.vip",
	PremiumState.CATEGORY_CONVENIENCE: "shop.tab.convenience",
	PremiumState.CATEGORY_POWER: "shop.tab.power",
	"showcase": "shop.tab.showcase",
	"packs": "shop.tab.packs",
	"history": "shop.tab.history",
}
## Abas de pasta: "products" junta as quatro de produto ([constant _PRODUCT_TABS], sub-abas sublinhadas).
const _MAIN_PRODUCTS: String = "products"
const _MAIN_TABS: Dictionary[String, String] = {"showcase": "shop.tab.showcase", _MAIN_PRODUCTS: "shop.tab.products", "packs": "shop.tab.packs", "history": "shop.tab.history"}
const _PRODUCT_TABS: Array[String] = [
	PremiumState.CATEGORY_VISUAL, PremiumState.CATEGORY_VIP, PremiumState.CATEGORY_CONVENIENCE, PremiumState.CATEGORY_POWER,
]

var _state: PremiumState = null
## O jogador local (corpo e o que veste), para provar o item no detalhe; null = ainda não entrou na zona.
var _player: PlayerState = null
var _tab: String = "showcase"
## Produto aberto no detalhe; vazio = mostrando a lista da aba.
var _detail_id: String = ""
## Produto com a compra "armada" (1º toque); vazio = nenhum.
var _confirm_id: String = ""
var _history: Array[PremiumState.HistoryEntry] = []
## false = o histórico foi pedido e ainda não chegou (mostra o esqueleto, não "Nenhuma compra ainda").
var _history_loaded: bool = false
## Compra enviada e sem resposta ainda: os botões de compra ficam apagados (uma por vez). Solta com a resposta, ao
## reabrir a Loja ou depois de [constant BUSY_TIMEOUT] s (resposta perdida não trava a Loja).
var _busy: bool = false
var _busy_serial: int = 0
## Segundos até soltar uma compra sem resposta.
const BUSY_TIMEOUT: float = 10.0
var _main_bar: PixelTabBar = null
var _product_bar: PixelTabBar = null
## Última sub-aba de produto aberta: voltar para "Loja" reabre ela.
var _product_tab: String = PremiumState.CATEGORY_VISUAL
var _balance: Button = null
var _status: Label = null
var _message: Label = null
var _list: VBoxContainer = null
## Cartões por linha (1 no celular; 2 quando a janela está larga no PC, [method fit_width]).
var _columns: int = 1


func _init() -> void:
	super(HEIGHT_PX)
	set_title_key("shop.title")
	_balance = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(I18n.t("shop.diamonds", {"n": 0})), "icon_diamond", 48)
	_balance.add_theme_color_override("font_color", DIAMOND_COLOR)
	_balance.pressed.connect(_set_tab.bind("packs"))
	body.add_child(_balance)
	_status = PixelMenuPanel.make_label("", DIM_COLOR)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_status)
	_main_bar = PixelTabBar.new()
	for id: String in _MAIN_TABS:
		I18n.bind(_main_bar.add_tab(id, I18n.t(_MAIN_TABS[id])), _MAIN_TABS[id])
	_main_bar.tab_selected.connect(func(id: String) -> void: _set_tab(_product_tab if id == _MAIN_PRODUCTS else id))
	body.add_child(_main_bar)
	_product_bar = PixelTabBar.new(PixelTabBar.Level.SUB)
	for id: String in _PRODUCT_TABS:
		I18n.bind(_product_bar.add_tab(id, I18n.t(_TABS[id])), _TABS[id])
	_product_bar.tab_selected.connect(_set_tab)
	body.add_child(_product_bar)
	_message = PixelMenuPanel.make_label("", OK_COLOR)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_message)
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 18)
	scroll.add_child(_list)
	_refresh()
	I18n.changed().connect(_refresh)
	visibility_changed.connect(func() -> void:
		if visible:
			_confirm_id = ""
			_detail_id = ""
			_busy = false
			_message.text = ""
			open_requested.emit()
			if _tab == "history":
				history_requested.emit())


## Chegou o estado da Loja (ao entrar, ao abrir e a cada compra).
func show_state(state: PremiumState) -> void:
	_state = state
	_refresh()


## O jogador local (para o detalhe provar o item no próprio personagem).
func set_player(player: PlayerState) -> void:
	_player = player


## Abre a aba [param id] ("showcase", "packs", "history" ou uma categoria de produto).
func open_tab(id: String) -> void:
	_set_tab(id)


## Abre o detalhe do produto [param product_id] (ex.: o cadeado do Guarda-roupa leva direto ao item).
func open_product(product_id: String) -> void:
	_detail_id = product_id
	_confirm_id = ""
	_refresh()


## Chegou o histórico de compras.
func show_history(entries: Array[PremiumState.HistoryEntry]) -> void:
	_history = entries
	_history_loaded = true
	if _tab == "history":
		_refresh()


## Compra feita: mensagem verde ([param kind] "pack" = ganhou [param diamonds]; "product"/"rename" = gastou).
func show_result(kind: String, item_name: String, diamonds: int) -> void:
	_confirm_id = ""
	_busy = false
	_refresh()
	if kind == "pack":
		_message.text = I18n.t("shop.diamonds_got", {"n": InventoryView.format_gold(diamonds)})
	elif kind == "rename":
		_message.text = I18n.t("rename.done_toast", {"name": item_name})
	else:
		_message.text = I18n.t("shop.bought", {"item": item_name})
	_message.add_theme_color_override("font_color", OK_COLOR)
	if _tab == "history":
		history_requested.emit()


## O servidor recusou por falta de Diamantes: leva aos pacotes.
func show_not_enough() -> void:
	_confirm_id = ""
	_busy = false
	_detail_id = ""
	_message.text = I18n.t("shop.not_enough_diamonds")
	_message.add_theme_color_override("font_color", ERROR_COLOR)
	_set_tab("packs")


## Outra recusa da Loja (já possui, convidado, compra em andamento...): mostra a mensagem do servidor.
func show_error(message: String) -> void:
	_confirm_id = ""
	_busy = false
	_message.text = message
	_message.add_theme_color_override("font_color", ERROR_COLOR)
	_refresh()


## O preço de [param product_id] mudou entre os toques (a oferta virou): nada foi cobrado; deixa a compra armada com o
## preço novo para o jogador confirmar de novo.
func show_price_changed(product_id: String, price: int) -> void:
	_busy = false
	_confirm_id = product_id
	_message.text = I18n.t("shop.price_changed", {"n": InventoryView.format_gold(price)})
	_message.add_theme_color_override("font_color", SALE_COLOR)
	_refresh()


func _set_tab(id: String) -> void:
	_detail_id = ""
	if id == _tab:
		_refresh()
		return
	_tab = id
	if id in _PRODUCT_TABS:
		_product_tab = id
	_confirm_id = ""
	if id == "history":
		_history = []
		_history_loaded = false
		history_requested.emit()
	_refresh()


## Redesenha saldo, abas e o conteúdo (lista da aba ou o detalhe).
func _refresh() -> void:
	var in_products: bool = _tab in _PRODUCT_TABS
	_main_bar.select(_MAIN_PRODUCTS if in_products else _tab)
	_product_bar.select(_tab)
	_product_bar.visible = in_products and _detail_id.is_empty()
	for child: Node in _list.get_children():
		child.queue_free()
	if _state == null:
		_balance.text = I18n.t("shop.diamonds", {"n": "…"})
		_status.text = " "
		# Esqueleto dos produtos até o estado chegar (sem resposta em 8 s: "Tentar de novo" pede de novo).
		var loader: SkeletonLoader = SkeletonLoader.new(SkeletonLoader.Layout.CARDS, 4)
		loader.retry_pressed.connect(open_requested.emit)
		_list.add_child(loader)
		return
	_balance.text = I18n.t("shop.diamonds", {"n": InventoryView.format_gold(_state.diamonds)})
	_status.text = _status_text()
	if _state.guest:
		_add_text(I18n.t(GUEST_TEXT), SALE_COLOR)
	if not _detail_id.is_empty():
		var product: PremiumState.Product = _state.product(_detail_id)
		if product != null:
			_fill_detail(product)
			return
		_detail_id = ""
	match _tab:
		"showcase":
			_fill_showcase()
		"packs":
			_fill_packs()
		"history":
			_fill_history()
		_:
			var products: Array[PremiumState.Product] = _state.products_in(_tab)
			if products.is_empty():
				_list.add_child(PixelMenuPanel.make_empty_state(I18n.t("shop.coming_soon"), "icon_diamond"))
			var grid: GridContainer = _card_grid()
			for product: PremiumState.Product in products:
				grid.add_child(_make_card(product, null))


## "VIP: 29 d 23 h · XP ×2: 45 min · 2 pedras · 1 proteção" (ou "Nada ativo").
func _status_text() -> String:
	var parts: Array[String] = []
	var vip: int = _state.vip_seconds_left()
	if vip > 0:
		parts.append(I18n.t("shop.status_vip", {"time": PremiumState.duration_text(vip)}))
	var boost: int = _state.xp_boost_seconds_left()
	if boost > 0:
		parts.append(I18n.t("shop.status_boost", {"time": PremiumState.duration_text(boost)}))
	if _state.upgrade_stones > 0:
		parts.append(I18n.tn("shop.stones", _state.upgrade_stones))
	if _state.death_protections > 0:
		parts.append(I18n.tn("shop.protections", _state.death_protections))
	return I18n.t("shop.nothing_active") if parts.is_empty() else " · ".join(parts)


## Vitrine: banner da semana e as ofertas do dia, cada uma com o contador.
func _fill_showcase() -> void:
	if _state.banner == null and _state.daily.is_empty():
		_list.add_child(PixelMenuPanel.make_empty_state(I18n.t("shop.no_offers"), "icon_diamond"))
		return
	if _state.banner != null:
		var product: PremiumState.Product = _state.product(_state.banner.product_id)
		if product != null:
			_list.add_child(PixelMenuPanel.make_section(I18n.t("shop.weekly")))
			_list.add_child(_make_card(product, _state.banner, true))
	if not _state.daily.is_empty():
		_list.add_child(PixelMenuPanel.make_section(I18n.t("shop.daily")))
	var offers: GridContainer = _card_grid()
	for offer: PremiumState.Offer in _state.daily:
		var product: PremiumState.Product = _state.product(offer.product_id)
		if product != null:
			offers.add_child(_make_card(product, offer))


## Cartão de um produto: miniatura (3D ou ícone), nome, preço (com o cheio riscado se há desconto), contador da oferta
## [param offer] (null = fora da Vitrine) e o botão. Tocar no cartão abre o detalhe.
func _make_card(product: PremiumState.Product, offer: PremiumState.Offer, banner: bool = false) -> Control:
	var card: PanelContainer = PanelContainer.new()
	card.name = "Card_%s" % product.id
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _card_style(BANNER_COLOR if banner else CARD_COLOR))
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.gui_input.connect(_on_card_input.bind(product.id))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	row.add_child(_make_thumbnail(product))
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var title: Label = PixelMenuPanel.make_label(product.name, NAME_COLOR)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(title)
	texts.add_child(_price_line(product))
	if offer != null:
		var ends: Label = PixelMenuPanel.make_label(I18n.t("shop.offer_ends", {"n": offer.discount, "time": PremiumState.duration_text(_state.offer_seconds_left(offer))}), SALE_COLOR)
		ends.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_child(ends)
	if product.owned:
		var badge: Label = PixelMenuPanel.make_label(I18n.t("shop.owned"), OK_COLOR)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		texts.add_child(badge)
	texts.add_child(_action_button(product))
	return card


## Fundo escuro com borda dourada dos cartões.
static func _card_style(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = CARD_BORDER
	style.set_border_width_all(3)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(14.0)
	return style


## Miniatura do produto: a malha da skin girando, as partículas da aura/rastro ou o ícone 2D.
func _make_thumbnail(product: PremiumState.Product) -> Control:
	if product.cosmetic_kind == "aura" or product.cosmetic_kind == "trail":
		var effect: ItemPreview3D = ItemPreview3D.new()
		effect.show_effect(product.cosmetic_kind, product.cosmetic_id)
		return effect
	var path: String = PremiumShopPanel.skin_thumbnail_path(product)
	if not path.is_empty():
		var preview: ItemPreview3D = ItemPreview3D.new()
		if preview.show_model(path):
			return preview
		preview.free()
	var icon: TextureRect = TextureRect.new()
	icon.custom_minimum_size = Vector2(ItemPreview3D.SIZE_PX, ItemPreview3D.SIZE_PX)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_name: String = PRODUCT_ICONS.get(product.id, "")
	if icon_name.is_empty():
		icon_name = "icon_hand" if product.cosmetic_kind == "weapon" else ("icon_armor" if product.cosmetic_kind == "set" else "icon_diamond")
	icon.texture = PixelMenuPanel.icon_texture(icon_name, 112)
	return icon


## Malha que representa a skin [param product] no cartão (peito da skin de conjunto, a arma na de arma); "" sem malha.
static func skin_thumbnail_path(product: PremiumState.Product) -> String:
	match product.cosmetic_kind:
		"set":
			return ItemModels.skin_model_path(product.cosmetic_id, "chest", Protocol.BODY_MALE)
		"weapon":
			return ItemModels.skin_model_path(product.cosmetic_id, "hand", Protocol.BODY_MALE)
	return ""


## "240 Diamantes (de 300)" com o cheio riscado quando há desconto.
func _price_line(product: PremiumState.Product) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("normal_font_size", PixelMenuPanel.TEXT_FONT_PX)
	var price: String = "[color=#%s]%s[/color]" % [DIAMOND_COLOR.to_html(false), I18n.t("shop.diamonds", {"n": InventoryView.format_gold(product.price)})]
	if product.discount > 0 and product.base_price > product.price:
		price += "  [color=#%s][s]%s[/s][/color]" % [DIM_COLOR.to_html(false), InventoryView.format_gold(product.base_price)]
	label.text = price
	return label


## Botão do cartão/detalhe: Comprar (com confirmação), "Usar" (cosmético que tem), "Trocar o nome", "Aguarde…",
## "faltam N" (leva aos pacotes) ou o pedido de conta do convidado.
func _action_button(product: PremiumState.Product) -> Button:
	var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(""), "icon_diamond", 40)
	button.name = "Action_%s" % product.id
	if _state.guest:
		button.text = I18n.t("shop.create_account")
		button.disabled = true
	elif product.owned:
		if not product.cosmetic_id.is_empty():
			button.text = I18n.t("shop.use")
			button.icon = null
			button.pressed.connect(wardrobe_requested.emit)
		else:
			button.text = I18n.t("shop.owned")
			button.disabled = true
	elif product.id == "rename":
		button.text = I18n.t("shop.rename_for", {"n": InventoryView.format_gold(product.price)})
		button.pressed.connect(rename_requested.emit)
	elif _busy:
		# Uma compra por vez: espera a resposta da anterior.
		button.text = I18n.t("shop.wait")
		button.disabled = true
	elif _state.diamonds < product.price:
		button.text = I18n.t("shop.missing", {"n": InventoryView.format_gold(product.price), "missing": InventoryView.format_gold(product.price - _state.diamonds)})
		button.pressed.connect(_set_tab.bind("packs"))
	elif _confirm_id == product.id:
		button.text = I18n.t("shop.confirm_spend", {"n": InventoryView.format_gold(product.price)})
		button.add_theme_color_override("font_color", NAME_COLOR)
		# Nasce no lugar do "Comprar": o 2º toque de um toque duplo não pode confirmar a compra.
		UiFx.hold_off(button)
		button.pressed.connect(_buy.bind(product.id))
	else:
		button.text = I18n.t("shop.buy_for", {"n": InventoryView.format_gold(product.price)})
		button.pressed.connect(_arm.bind(product.id))
	return button


## Toque solto no cartão (sem arrastar a lista): abre o detalhe.
func _on_card_input(event: InputEvent, product_id: String) -> void:
	if event is InputEventMouseButton:
		var click: InputEventMouseButton = event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_LEFT and not click.pressed:
			open_product(product_id)


## Detalhe: o próprio personagem vestindo o item (só nos visuais), descrição, preço e o botão.
func _fill_detail(product: PremiumState.Product) -> void:
	var back: Button = PixelMenuPanel.make_button(I18n.t("shop.back_to_list"))
	back.pressed.connect(func() -> void:
		_detail_id = ""
		_confirm_id = ""
		_refresh())
	_list.add_child(back)
	_list.add_child(PixelMenuPanel.make_label(product.name, NAME_COLOR))
	if not product.cosmetic_id.is_empty():
		var preview: CharacterPreview = CharacterPreview.new()
		preview.name = "DetailPreview"
		preview.custom_minimum_size = Vector2(0.0, DETAIL_PREVIEW_PX)
		preview.show_state(PremiumShopPanel.try_on_state(_player, product))
		_list.add_child(preview)
		_add_text(I18n.t("shop.drag_rotate"), DIM_COLOR)
	else:
		_list.add_child(_make_thumbnail(product))
	_list.add_child(PixelMenuPanel.make_label(product.description, DIM_COLOR))
	_list.add_child(_price_line(product))
	if product.owned:
		_add_text(I18n.t("shop.owned"), OK_COLOR)
	_list.add_child(_action_button(product))


## O jogador [param player] (ou um personagem padrão) provando [param product]: a skin de conjunto com cabeça, peito e
## pés do conjunto; a de arma com a arma dele; aura e rastro com o que já veste.
static func try_on_state(player: PlayerState, product: PremiumState.Product) -> PlayerState:
	var override: Dictionary[String, String] = {}
	var cosmetics: Dictionary = {}
	var pieces: Dictionary = ItemModels.SET_ITEMS.get(product.set_name, {})
	match product.cosmetic_kind:
		"set":
			for slot: String in ["head", "chest", "feet"]:
				if pieces.has(slot):
					override[slot] = String(pieces[slot])
			cosmetics["set"] = product.cosmetic_id
		"weapon":
			if pieces.has("hand"):
				override["hand"] = String(pieces["hand"])
			cosmetics["weapon"] = product.cosmetic_id
		"aura", "trail":
			cosmetics[product.cosmetic_kind] = product.cosmetic_id
	return CharacterPreview.try_on(player, override, cosmetics)


## Marca a compra em andamento e programa a soltura depois de [constant BUSY_TIMEOUT] s (se a resposta se perder).
func _set_busy() -> void:
	_busy = true
	_busy_serial += 1
	var serial: int = _busy_serial
	if is_inside_tree():
		get_tree().create_timer(BUSY_TIMEOUT).timeout.connect(func() -> void:
			if _busy and serial == _busy_serial:
				_busy = false
				_refresh())


func _arm(product_id: String) -> void:
	_confirm_id = product_id
	_message.text = ""
	_refresh()


func _buy(product_id: String) -> void:
	if _busy or _state == null:
		return
	var product: PremiumState.Product = _state.product(product_id)
	if product == null:
		return
	_set_busy()
	_confirm_id = ""
	_message.text = I18n.t("shop.buying")
	_message.add_theme_color_override("font_color", DIM_COLOR)
	buy_requested.emit(product_id, product.price)
	_refresh()


## Pacotes de Diamantes em cartões: montes de diamantes crescentes, preço e os selos "1ª em dobro" e "Melhor valor"
## (o maior pacote). Sem compra de teste no servidor: "em breve".
func _fill_packs() -> void:
	if _state.test_purchases:
		_add_text(I18n.t("shop.test_purchase"), NAME_COLOR)
	else:
		_add_text(I18n.t("shop.real_soon"), DIM_COLOR)
	var best: int = 0
	for pack: PremiumState.Pack in _state.packs:
		best = maxi(best, pack.diamonds)
	var index: int = 0
	for pack: PremiumState.Pack in _state.packs:
		index += 1
		var card: PanelContainer = PanelContainer.new()
		card.name = "Pack_%s" % pack.id
		card.add_theme_stylebox_override("panel", _card_style(CARD_COLOR))
		var column: VBoxContainer = VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		card.add_child(column)
		var pile: HBoxContainer = HBoxContainer.new()
		pile.alignment = BoxContainer.ALIGNMENT_CENTER
		for k: int in range(index):
			var gem: TextureRect = TextureRect.new()
			gem.texture = PixelMenuPanel.icon_texture("icon_diamond", 40)
			gem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			pile.add_child(gem)
		column.add_child(pile)
		column.add_child(PixelMenuPanel.make_label(I18n.t("shop.diamonds", {"n": InventoryView.format_gold(pack.diamonds)}), DIAMOND_COLOR))
		var badges: Array[String] = []
		if pack.doubled:
			badges.append(I18n.t("shop.first_double", {"n": InventoryView.format_gold(pack.diamonds * 2)}))
		if pack.diamonds == best:
			badges.append(I18n.t("shop.best_value"))
		if not badges.is_empty():
			column.add_child(PixelMenuPanel.make_label(" · ".join(badges), SALE_COLOR))
		var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(pack.price_text()), "icon_diamond", 40)
		button.disabled = not _state.test_purchases or _busy or _state.guest
		if _state.guest:
			button.text = I18n.t("shop.create_account")
		elif not _state.test_purchases:
			button.text = I18n.t("shop.price_soon", {"price": pack.price_text()})
		button.pressed.connect(func() -> void:
			# Um pacote por vez (quando for dinheiro de verdade, toque duplo = cobrança dupla).
			if _busy:
				return
			_set_busy()
			_refresh()
			_message.text = I18n.t("shop.buying")
			_message.add_theme_color_override("font_color", DIM_COLOR)
			pack_requested.emit(pack.id))
		column.add_child(button)
		_list.add_child(card)


## Histórico: "18/11 14:03 · VIP 30 dias · −300" (mais nova primeiro).
func _fill_history() -> void:
	if not _history_loaded:
		var loader: SkeletonLoader = SkeletonLoader.new(SkeletonLoader.Layout.LIST, 5)
		loader.retry_pressed.connect(history_requested.emit)
		_list.add_child(loader)
		return
	if _history.is_empty():
		_list.add_child(PixelMenuPanel.make_empty_state(I18n.t("shop.no_history"), "icon_diamond"))
		return
	for entry: PremiumState.HistoryEntry in _history:
		var prefix: String = "+" if entry.diamonds >= 0 else "−"
		var text: String = "%s · %s · %s%s%s" % [
			TicketInfo.date_text(entry.at_unix * 1000.0), entry.display_name(), prefix, InventoryView.format_gold(absi(entry.diamonds)),
			" " + I18n.t("shop.test_tag") if entry.test else "",
		]
		_add_text(text, DIAMOND_COLOR if entry.diamonds >= 0 else Color(1, 1, 1))


func _add_text(text: String, color: Color) -> void:
	var label: Label = PixelMenuPanel.make_label(text, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(label)


## PC: abre a janela com [param width_px] de largura (a da coluna do celular, no mínimo) e, se couber, põe os cartões
## de produto em 2 colunas ([method Hud._apply_desktop_column]).
func fit_width(width_px: float) -> void:
	custom_minimum_size.x = maxf(PixelMenuPanel.PANEL_WIDTH_PX, width_px)
	var columns: int = 2 if width_px >= DESKTOP_TWO_COLUMNS_PX else 1
	if columns != _columns:
		_columns = columns
		if _list != null:
			_refresh()


## Grade dos cartões ([member _columns] por linha) dentro da lista; devolve a grade para receber os cartões.
func _card_grid() -> GridContainer:
	var grid: GridContainer = GridContainer.new()
	grid.columns = _columns
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	_list.add_child(grid)
	return grid
