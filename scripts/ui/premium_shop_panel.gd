class_name PremiumShopPanel
extends PixelMenuPanel
## Menu → "Loja" ([JOGO-27]): a Loja premium, aberta de qualquer lugar (sem NPC). No topo o saldo de Diamantes e o que
## está ativo (VIP, poção de XP, pedras, proteções). Abas de pasta ([PixelTabBar]): **Loja** (sub-abas sublinhadas
## **Visual** (em breve), **VIP**, **Conveniência** e **Poder**), **Diamantes** (os pacotes) e **Histórico**. Cada produto mostra descrição e preço; comprar pede **confirmação**
## (1º toque arma, 2º compra). Sem Diamantes, o botão leva aos pacotes. Tudo vem do servidor ([PremiumState]); o
## servidor decide a compra. Hoje os pacotes só funcionam com a compra de TESTE do servidor de dev (sem dinheiro); a
## compra pela Google Play / App Store é a etapa 2 ([INFRA-14]).

## Abriu a Loja: pede saldo/catálogo ([method Network.send_premium_open]).
signal open_requested
## Comprar o produto [param product_id] (já confirmado).
signal buy_requested(product_id: String)
## Comprar o pacote de Diamantes [param pack_id].
signal pack_requested(pack_id: String)
## Abriu a aba Histórico: pede a lista.
signal history_requested

## Altura do painel (px).
const HEIGHT_PX: float = 1180.0
const NAME_COLOR: Color = Color(1.0, 0.84, 0.3)
const DIM_COLOR: Color = Color(1, 1, 1, 0.7)
const DIAMOND_COLOR: Color = Color(0.55, 0.9, 1.0)
const OK_COLOR: Color = Color(0.5, 1.0, 0.5)
## Abas: id → texto. As três de produto usam os ids de [PremiumState] CATEGORY_*.
const _TABS: Dictionary[String, String] = {
	"visual": "Visual",
	PremiumState.CATEGORY_VIP: "VIP",
	PremiumState.CATEGORY_CONVENIENCE: "Conveniência",
	PremiumState.CATEGORY_POWER: "Poder",
	"packs": "Diamantes",
	"history": "Histórico",
}
## Abas de pasta: "products" junta as quatro de produto ([constant _PRODUCT_TABS], sub-abas sublinhadas).
const _MAIN_PRODUCTS: String = "products"
const _MAIN_TABS: Dictionary[String, String] = {_MAIN_PRODUCTS: "Loja", "packs": "Diamantes", "history": "Histórico"}
const _PRODUCT_TABS: Array[String] = [
	"visual", PremiumState.CATEGORY_VIP, PremiumState.CATEGORY_CONVENIENCE, PremiumState.CATEGORY_POWER,
]

var _state: PremiumState = null
var _tab: String = PremiumState.CATEGORY_VIP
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
## Abas de pasta (Loja / Diamantes / Histórico) e sub-abas dos produtos (Visual / VIP / Conveniência / Poder).
var _main_bar: PixelTabBar = null
var _product_bar: PixelTabBar = null
## Última sub-aba de produto aberta: voltar para "Loja" reabre ela.
var _product_tab: String = PremiumState.CATEGORY_VIP
var _balance: Button = null
var _status: Label = null
var _message: Label = null
var _list: VBoxContainer = null


func _init() -> void:
	super(HEIGHT_PX)
	set_title("Loja")
	_balance = PixelMenuPanel.set_icon(PixelMenuPanel.make_button("0 Diamantes"), "icon_diamond", 48)
	_balance.add_theme_color_override("font_color", DIAMOND_COLOR)
	_balance.pressed.connect(_set_tab.bind("packs"))
	body.add_child(_balance)
	_status = PixelMenuPanel.make_label("", DIM_COLOR)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_status)
	_main_bar = PixelTabBar.new()
	for id: String in _MAIN_TABS:
		_main_bar.add_tab(id, _MAIN_TABS[id])
	_main_bar.tab_selected.connect(func(id: String) -> void: _set_tab(_product_tab if id == _MAIN_PRODUCTS else id))
	body.add_child(_main_bar)
	_product_bar = PixelTabBar.new(PixelTabBar.Level.SUB)
	for id: String in _PRODUCT_TABS:
		_product_bar.add_tab(id, _TABS[id])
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
	visibility_changed.connect(func() -> void:
		if visible:
			_confirm_id = ""
			_busy = false
			_message.text = ""
			open_requested.emit()
			if _tab == "history":
				history_requested.emit())


## Chegou o estado da Loja (ao entrar, ao abrir e a cada compra).
func show_state(state: PremiumState) -> void:
	_state = state
	_refresh()


## Chegou o histórico de compras.
func show_history(entries: Array[PremiumState.HistoryEntry]) -> void:
	_history = entries
	_history_loaded = true
	if _tab == "history":
		_refresh()


## Compra feita: mensagem verde ([param kind] "pack" = ganhou [param diamonds]; "product" = gastou).
func show_result(kind: String, item_name: String, diamonds: int) -> void:
	_confirm_id = ""
	_busy = false
	_refresh()
	if kind == "pack":
		_message.text = "+%s Diamantes!" % InventoryView.format_gold(diamonds)
	else:
		_message.text = "Comprado: %s" % item_name
	_message.add_theme_color_override("font_color", OK_COLOR)
	if _tab == "history":
		history_requested.emit()


## O servidor recusou por falta de Diamantes: leva aos pacotes.
func show_not_enough() -> void:
	_confirm_id = ""
	_busy = false
	_message.text = "Diamantes insuficientes."
	_message.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	_set_tab("packs")


func _set_tab(id: String) -> void:
	if id == _tab:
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


## Redesenha saldo, abas e a lista da aba aberta.
func _refresh() -> void:
	var in_products: bool = _tab in _PRODUCT_TABS
	_main_bar.select(_MAIN_PRODUCTS if in_products else _tab)
	_product_bar.select(_tab)
	_product_bar.visible = in_products
	for child: Node in _list.get_children():
		child.queue_free()
	if _state == null:
		_balance.text = "… Diamantes"
		_status.text = " "
		# Esqueleto dos produtos até o estado chegar (sem resposta em 8 s: "Tentar de novo" pede de novo).
		var loader: SkeletonLoader = SkeletonLoader.new(SkeletonLoader.Layout.CARDS, 4)
		loader.retry_pressed.connect(open_requested.emit)
		_list.add_child(loader)
		return
	_balance.text = "%s Diamantes" % InventoryView.format_gold(_state.diamonds)
	_status.text = _status_text()
	match _tab:
		"visual":
			_add_text("Em breve: tintas para os itens, aura em volta do personagem e efeito no nome.", DIM_COLOR)
		"packs":
			_fill_packs()
		"history":
			_fill_history()
		_:
			for product: PremiumState.Product in _state.products_in(_tab):
				_add_product(product)


## "VIP: 29 d 23 h · XP ×2: 45 min · 2 pedras · 1 proteção" (ou "Nada ativo").
func _status_text() -> String:
	var parts: Array[String] = []
	var vip: int = _state.vip_seconds_left()
	if vip > 0:
		parts.append("VIP: %s" % PremiumState.duration_text(vip))
	var boost: int = _state.xp_boost_seconds_left()
	if boost > 0:
		parts.append("XP ×2: %s" % PremiumState.duration_text(boost))
	if _state.upgrade_stones > 0:
		parts.append("%d pedra%s" % [_state.upgrade_stones, "" if _state.upgrade_stones == 1 else "s"])
	if _state.death_protections > 0:
		parts.append("%d proteç%s" % [_state.death_protections, "ão" if _state.death_protections == 1 else "ões"])
	return "Nada ativo" if parts.is_empty() else " · ".join(parts)


## Ficha de um produto: nome, descrição e o botão de compra (com confirmação).
func _add_product(product: PremiumState.Product) -> void:
	var card: VBoxContainer = VBoxContainer.new()
	card.add_theme_constant_override("separation", 6)
	card.add_child(PixelMenuPanel.make_label(product.name, NAME_COLOR))
	card.add_child(PixelMenuPanel.make_label(product.description, DIM_COLOR))
	var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(""), "icon_diamond", 40)
	if product.owned:
		button.text = "Comprado"
		button.disabled = true
	elif _busy:
		# Uma compra por vez: espera a resposta da anterior.
		button.text = "Aguarde…"
		button.disabled = true
	elif _state.diamonds < product.price:
		button.text = "%s · faltam %s" % [InventoryView.format_gold(product.price), InventoryView.format_gold(product.price - _state.diamonds)]
		button.pressed.connect(_set_tab.bind("packs"))
	elif _confirm_id == product.id:
		button.text = "Confirmar: gastar %s?" % InventoryView.format_gold(product.price)
		button.add_theme_color_override("font_color", NAME_COLOR)
		# Nasce no lugar do "Comprar": o 2º toque de um toque duplo não pode confirmar a compra.
		UiFx.hold_off(button)
		button.pressed.connect(_buy.bind(product.id))
	else:
		button.text = "Comprar · %s" % InventoryView.format_gold(product.price)
		button.pressed.connect(_arm.bind(product.id))
	card.add_child(button)
	_list.add_child(card)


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
	if _busy:
		return
	_set_busy()
	_confirm_id = ""
	_message.text = "Comprando…"
	_message.add_theme_color_override("font_color", DIM_COLOR)
	buy_requested.emit(product_id)
	_refresh()


## Pacotes de Diamantes: "220 Diamantes (1ª compra: 440!)" + preço. Sem compra de teste no servidor: "Em breve".
func _fill_packs() -> void:
	if _state.test_purchases:
		_add_text("Compra de TESTE (servidor de desenvolvimento): os Diamantes saem de graça.", NAME_COLOR)
	else:
		_add_text("A compra de Diamantes pela loja do celular chega em breve.", DIM_COLOR)
	for pack: PremiumState.Pack in _state.packs:
		var card: VBoxContainer = VBoxContainer.new()
		card.add_theme_constant_override("separation", 6)
		var title: String = "%s Diamantes" % InventoryView.format_gold(pack.diamonds)
		if pack.doubled:
			title += " · 1ª compra: %s!" % InventoryView.format_gold(pack.diamonds * 2)
		card.add_child(PixelMenuPanel.make_label(title, DIAMOND_COLOR))
		var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(pack.price_label), "icon_diamond", 40)
		button.disabled = not _state.test_purchases or _busy
		if not _state.test_purchases:
			button.text = "%s · em breve" % pack.price_label
		button.pressed.connect(func() -> void:
			# Um pacote por vez (quando for dinheiro de verdade, toque duplo = cobrança dupla).
			if _busy:
				return
			_set_busy()
			_refresh()
			_message.text = "Comprando…"
			_message.add_theme_color_override("font_color", DIM_COLOR)
			pack_requested.emit(pack.id))
		card.add_child(button)
		_list.add_child(card)


## Histórico: "18/11 14:03 · VIP 30 dias · −300" (mais nova primeiro).
func _fill_history() -> void:
	if not _history_loaded:
		var loader: SkeletonLoader = SkeletonLoader.new(SkeletonLoader.Layout.LIST, 5)
		loader.retry_pressed.connect(history_requested.emit)
		_list.add_child(loader)
		return
	if _history.is_empty():
		_list.add_child(PixelMenuPanel.make_empty_state("Nenhuma compra ainda.", "icon_diamond"))
		return
	var bias_s: int = int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	for entry: PremiumState.HistoryEntry in _history:
		var when: Dictionary = Time.get_datetime_dict_from_unix_time(entry.at_unix + bias_s)
		var prefix: String = "+" if entry.diamonds >= 0 else "−"
		var text: String = "%02d/%02d %02d:%02d · %s · %s%s%s" % [
			int(when.get("day", 0)), int(when.get("month", 0)), int(when.get("hour", 0)), int(when.get("minute", 0)),
			entry.name, prefix, InventoryView.format_gold(absi(entry.diamonds)), " (teste)" if entry.test else "",
		]
		_add_text(text, DIAMOND_COLOR if entry.diamonds >= 0 else Color(1, 1, 1))


func _add_text(text: String, color: Color) -> void:
	var label: Label = PixelMenuPanel.make_label(text, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list.add_child(label)
