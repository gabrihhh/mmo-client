class_name BlacksmithPanel
extends PanelContainer
## Tela do **Ferreiro** ([JOGO-16]), em tela inteira (variação `FullScreenPanel`, [CLI-07]), feita por código. Abre
## pelo botão "Ferreiro" que aparece perto dele ([Hud]).
##
## ```
## ┌──────── Ferreiro ─────── [X]┐
## │ (●) 1.234 moedas              │
## │ [ícone][pedra] Espada Longa +3│  item escolhido e o encaixe da pedra
## │          Dano 5 · Defesa 1    │
## │ Escolha o que melhorar:       │
## │ [Dano      5 → 7   (+2)]      │  um botão por atributo do conjunto
## │ [Crítico   novo    (+1)]      │  (novo = +1; o item já tem = +2)
## │ Sucesso: 59% · Falha: 41%     │  com pedra: "59% + 10% (pedra) = 69%"
## │ Custo: 118 moedas             │
## │ [        Melhorar        ]    │
## │ Deu certo! Espada Longa +4    │  resultado
## │ Inventário:                   │
## │ [■][■][■][■][■] (rola)        │  igual ao Inventário do jogador (vestidos + vagas da mochila)
## └───────────────────────────────┘
## Sem botão "Voltar": o X do topo fecha (2026-12-10, pedido do dono, para sobrar espaço).
## ```
## Preço e chance vêm prontos do servidor (no inventário); o servidor confere tudo e sorteia ([JOGO-16]).
## Tocar no quadro do item escolhido **tira ele de lá** (volta a "Escolha um item"). Item escolhido que estava vestido
## **segue o slot**: trocou o item vestido (no Inventário), a tela passa a mostrar o novo (2026-12-09, pedido do dono:
## antes continuava a descrição do que estava vestido). Item da mochila mostra a **comparação** com o vestido do mesmo
## slot, atributo por atributo.
##
## Duas abas no topo: **Melhorar** (moedas, sobe 1 nível com chance) e **Fundir** ([JOGO-20]): escolhido o item, a lista
## mostra só os itens IGUAIS da mochila; tocar num deles mostra antes até onde o escolhido vai ("+9 → +10 · 37%");
## "Fundir" sacrifica o igual e passa a experiência dele (sem moedas, sem falhar).
## "Melhorar" abre a forja ([UpgradeForge]): a carga demora ~1,8 s e o resultado (e o inventário novo, com o "+N") só
## aparece no ápice, mesmo que o servidor tenha respondido antes.
## Terceira aba, **Loja** ([JOGO-23]): **Comprar** lista as peças +0 de todos os conjuntos (vem do servidor em
## [method show_shop]) e **Vender** usa os seus itens (vestido não vende; item +1 ou mais pede um segundo toque para
## confirmar). Preços prontos do servidor (oferta e [member InventoryState.Item.sell_price]).
## Quarta aba, **Fornalha** ([JOGO-34]): 2 areia → 1 vidro, com a quantidade ([CraftView]); esconde o item escolhido
## e a lista de itens.
## **Encaixe da pedra** ([JOGO-39]): quadrado pequeno ao lado do item escolhido (aba Melhorar). Cada toque passa para o
## próximo rubi que você tem na mochila (vermelho +10%, azul +25%, amarelo +50%, branco +100%; depois de todos, esvazia).
## O bônus soma à chance do "Melhorar" (59% + 10% = 69%, no máximo 100%); o servidor gasta 1 rubi por tentativa (dando
## certo ou não) e só se a chance sem ele for menor que 100%.
## A descrição do item escolhido tem altura fixa com rolagem (2026-12-10: a janela passava da tela com arma).
## **PC com espaço** ([method set_side_list], [Hud]): a janela fica larga e a lista "Seus itens" vai para uma coluna à
## direita (pedido do dono, 2026-12-09: antes o Inventário inteiro abria junto ao lado do Ferreiro).

## Apertou "Melhorar": item [param uid] com o atributo [param attribute]; [param stone] = itemId do rubi no encaixe ("" = nenhum).
signal upgrade_requested(uid: String, attribute: String, stone: String)
## Apertou "Fundir": sacrificar [param material_uid] (da mochila) em [param target_uid] (o mesmo item). [JOGO-20]
signal fuse_requested(target_uid: String, material_uids: Array[String])
## Abriu a aba Loja sem a lista ainda: pedir ao servidor ([JOGO-23]).
signal shop_open_requested
## Apertou "Comprar" na Loja: a peça [param item_id] (+0).
signal shop_buy_requested(item_id: String)
## Confirmou "Vender" na Loja: o item [param uid] da mochila.
signal shop_sell_requested(uid: String)
## Fornalha ([JOGO-34]): apertou "Fazer" [param times] vezes a receita [param recipe].
signal craft_requested(recipe: String, times: int)
## Apertou X ou Voltar.
signal close_pressed

## Lado (px) dos quadros da lista de itens e do item escolhido.
const PICK_SLOT_PX: float = 104.0
const SELECTED_SLOT_PX: float = 128.0
## Altura (px) dos botões de atributo e do "Melhorar".
const ATTRIBUTE_BUTTON_PX: float = PixelMenuPanel.TOUCH_MIN_PX
## Altura (px) de cada botão de atributo na grade (duas linhas de texto).
const ATTRIBUTE_GRID_BUTTON_PX: float = 84.0
const UPGRADE_BUTTON_PX: float = 88.0
## Lado (px) do encaixe da pedra, ao lado do item escolhido.
const STONE_SLOT_PX: float = 76.0
## Rubis que servem de pedra, do mais fraco ao mais forte, e quanto cada um soma à chance (0 a 1).
## ATENÇÃO: espelha STONE_IDS / StackableDef.upgradeBonus em mmo-server/src/items/stackables.ts.
const STONE_BONUS: Dictionary[String, float] = {"ruby_red": 0.1, "ruby_blue": 0.25, "ruby_yellow": 0.5, "ruby_white": 1.0}
## Altura mínima (px) da lista do inventário (cerca de duas fileiras de quadros).
const PICK_LIST_MIN_PX: float = 230.0
## Altura (px) fixa da descrição do item escolhido (rola se passar): a janela não cresce com o texto.
const DESCRIPTION_HEIGHT_PX: float = 150.0
## Cores do resultado.
const SUCCESS_COLOR: Color = Color(0.5, 1.0, 0.5)
const FAIL_COLOR: Color = Color(1.0, 0.45, 0.4)
const GOLD_COLOR: Color = Color(1.0, 0.84, 0.3)

var _inventory: InventoryState = null
var _gold: int = 0
## Item e atributo escolhidos (uid vazio = nenhum).
var _selected_uid: String = ""
var _selected_attribute: String = ""
## Slot em que o item escolhido estava vestido ("" = estava na mochila): a escolha segue o slot quando o vestido troca.
var _selected_worn_slot: String = ""
## Esperando a resposta de uma tentativa (o botão fica desligado).
var _waiting: bool = false
## Rubi no encaixe da pedra ([JOGO-39]; itemId, "" = vazio) e o botão do encaixe.
var _stone_id: String = ""
var _stone_slot: ItemSlot = null

var _gold_label: Label = null
var _selected_slot: ItemSlot = null
var _selected_name: Label = null
var _selected_attrs: Label = null
## Botões dos atributos em grade de 2 colunas (o ferreiro aceita os 10 em qualquer peça desde 2026-11-27).
var _attribute_box: GridContainer = null
var _upgrade_button: Button = null
## Linha acima do "Melhorar": sucesso, falha e custo (com a pedra: "59% + 10% (pedra) = 69%").
var _upgrade_info: Label = null
var _result_label: Label = null
var _pick_grid: GridContainer = null
var _forge: UpgradeForge = null
## Aba aberta ("upgrade" = Melhorar, "fuse" = Fundir) e, na Fundir, o item igual escolhido para sacrificar.
var _mode: String = "upgrade"
var _material_uids: Array[String] = []
## Abas de pasta Melhorar / Fundir / Loja / Fornalha ([PixelTabBar]).
var _tab_bar: PixelTabBar = null
var _upgrade_section: VBoxContainer = null
var _fuse_section: VBoxContainer = null
var _fuse_hint: Label = null
var _material_grid: GridContainer = null
var _fuse_button: Button = null
## Guardados enquanto a forja anima: o inventário novo e a mensagem do resultado (aplicados no fim).
## Loja ([JOGO-23]): peças à venda (uid "shop-<itemId>"), preço de cada uid, sub-aba e o 1º toque da venda de item +N.
var _offers: Array[InventoryState.Item] = []
var _offer_prices: Dictionary[String, int] = {}
var _shop_buy: bool = true
var _sell_confirm_uid: String = ""
var _shop_section: VBoxContainer = null
## Sub-abas sublinhadas da Loja: "buy" = Comprar, "sell" = Vender.
var _shop_bar: PixelTabBar = null
var _shop_button: Button = null
var _pick_label: Label = null
## Fornalha ([JOGO-34]): receitas, e o que some quando ela está aberta (item escolhido e lista de itens).
var _furnace_view: CraftView = null
var _recipes: Array[CraftRecipe] = []
var _selected_row: HBoxContainer = null
var _pick_scroll: ScrollContainer = null
## Corpo em duas colunas: [member _main] (item escolhido, abas) e [member _side] (a lista, só no modo lado do PC).
var _main: VBoxContainer = null
var _side: VBoxContainer = null
## true = lista "Seus itens" na coluna da direita ([method set_side_list]).
var _side_list: bool = false
var _pending_inventory: InventoryState = null
var _pending_message: String = ""
var _pending_color: Color = Color.WHITE


func _init() -> void:
	theme_type_variation = &"FullScreenPanel"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	visibility_changed.connect(_on_visibility_changed)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	add_child(column)

	var header: Control = Control.new()
	header.custom_minimum_size = Vector2(0.0, PixelMenuPanel.TOUCH_MIN_PX)
	column.add_child(header)
	var title: Label = Label.new()
	I18n.bind(title, "smith.title")
	title.set_anchors_preset(Control.PRESET_FULL_RECT)
	title.add_theme_font_size_override("font_size", 44)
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
	_gold_label = _label("0", 28, GOLD_COLOR)
	_gold_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_gold_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gold_row.add_child(_gold_label)
	column.add_child(gold_row)

	# Abas de pasta ([PixelTabBar]): Melhorar (moedas), Fundir (item igual, [JOGO-20]), Loja ([JOGO-23]) e Fornalha ([JOGO-34]).
	_tab_bar = PixelTabBar.new()
	for mode: String in ["upgrade", "fuse", "shop", "furnace"]:
		I18n.bind(_tab_bar.add_tab(mode, _tab_title(mode)), "smith.tab.%s" % mode)
	_tab_bar.tab_selected.connect(_set_mode)
	column.add_child(_tab_bar)

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	# Coluna principal com rolagem: o que sobrar de altura (atributos de uma adaga, descrição...) rola em vez de esticar
	# a janela além da borda da tela. Com a lista ao lado (PC) ela fica parada na coluna da direita ([member _side]).
	var main_scroll: ScrollContainer = ScrollContainer.new()
	main_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	body.add_child(main_scroll)
	_main = VBoxContainer.new()
	_main.add_theme_constant_override("separation", 12)
	_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_scroll.add_child(_main)
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 12)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.visible = false
	body.add_child(_side)
	# Daqui até a lista, tudo vai na coluna principal.
	column = _main

	var selected: HBoxContainer = HBoxContainer.new()
	selected.add_theme_constant_override("separation", 16)
	_selected_slot = ItemSlot.new()
	_selected_slot.custom_minimum_size = Vector2(SELECTED_SLOT_PX, SELECTED_SLOT_PX)
	# Tocar no item escolhido tira ele do quadro (pedido do dono, 2026-12-09).
	_selected_slot.pressed.connect(func() -> void:
		if not _waiting:
			_select(""))
	# Quadrado fixo: sem isto a linha esticava o quadro na vertical quando a descrição era comprida.
	_selected_slot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_selected_slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	selected.add_child(_selected_slot)
	# Encaixe da pedra ([JOGO-39]): quadrado menor ao lado do item; toque passa para o próximo rubi que você tem.
	# Vazio = quadro em branco (sem símbolo nem texto); com rubi, o ícone e a quantidade, no mesmo tamanho.
	_stone_slot = ItemSlot.new()
	_stone_slot.custom_minimum_size = Vector2(STONE_SLOT_PX, STONE_SLOT_PX)
	_stone_slot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_stone_slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_stone_slot.tooltip_text = I18n.t("smith.stone_hint")
	_stone_slot.pressed.connect(_cycle_stone)
	selected.add_child(_stone_slot)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	_selected_name = _label(I18n.t("smith.pick_item"), 32, Color.WHITE)
	texts.add_child(_selected_name)
	_selected_attrs = _label("", 20, Color(1, 1, 1, 0.75))
	_selected_attrs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Descrição com altura fixa e rolagem: item com muitos atributos/comparação não estica a janela além da tela.
	var attrs_scroll: ScrollContainer = ScrollContainer.new()
	attrs_scroll.custom_minimum_size = Vector2(0.0, DESCRIPTION_HEIGHT_PX)
	attrs_scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	attrs_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	attrs_scroll.add_child(_selected_attrs)
	texts.add_child(attrs_scroll)
	selected.add_child(texts)
	column.add_child(selected)
	_selected_row = selected

	_upgrade_section = VBoxContainer.new()
	_upgrade_section.add_theme_constant_override("separation", 12)
	column.add_child(_upgrade_section)
	var upgrade_hint: Label = _label("", 20, Color(1, 1, 1, 0.6))
	I18n.bind(upgrade_hint, "smith.upgrade_hint")
	_upgrade_section.add_child(upgrade_hint)
	_attribute_box = GridContainer.new()
	_attribute_box.columns = 2
	_attribute_box.add_theme_constant_override("h_separation", 8)
	_attribute_box.add_theme_constant_override("v_separation", 8)
	_upgrade_section.add_child(_attribute_box)
	# Chance de dar certo / errar e o preço, em cima do botão (o botão só diz "Melhorar").
	_upgrade_info = _label("", 26, Color(1, 1, 1, 0.9))
	_upgrade_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_upgrade_section.add_child(_upgrade_info)
	_upgrade_button = PixelMenuPanel.make_button(I18n.t("smith.upgrade"))
	_upgrade_button.custom_minimum_size = Vector2(0.0, UPGRADE_BUTTON_PX)
	_upgrade_button.pressed.connect(_on_upgrade_pressed)
	_upgrade_section.add_child(_upgrade_button)

	# Fundir ([JOGO-20]): itens iguais da mochila e o botão.
	_fuse_section = VBoxContainer.new()
	_fuse_section.add_theme_constant_override("separation", 12)
	column.add_child(_fuse_section)
	_fuse_hint = _label("", 20, Color(1, 1, 1, 0.75))
	_fuse_section.add_child(_fuse_hint)
	_material_grid = GridContainer.new()
	_material_grid.columns = 5
	_material_grid.add_theme_constant_override("h_separation", 12)
	_material_grid.add_theme_constant_override("v_separation", 12)
	_fuse_section.add_child(_material_grid)
	_fuse_button = PixelMenuPanel.make_button(I18n.t("smith.fuse"))
	_fuse_button.custom_minimum_size = Vector2(0.0, UPGRADE_BUTTON_PX)
	_fuse_button.pressed.connect(_on_fuse_pressed)
	_fuse_section.add_child(_fuse_button)
	# Loja ([JOGO-23]): Comprar / Vender e o botão.
	_shop_section = VBoxContainer.new()
	_shop_section.add_theme_constant_override("separation", 12)
	column.add_child(_shop_section)
	_shop_bar = PixelTabBar.new(PixelTabBar.Level.SUB)
	I18n.bind(_shop_bar.add_tab("buy", I18n.t("smith.buy")), "smith.buy")
	I18n.bind(_shop_bar.add_tab("sell", I18n.t("smith.sell")), "smith.sell")
	_shop_bar.tab_selected.connect(func(id: String) -> void: _set_shop_buy(id == "buy"))
	_shop_section.add_child(_shop_bar)
	_shop_button = PixelMenuPanel.make_button(I18n.t("smith.buy"))
	_shop_button.custom_minimum_size = Vector2(0.0, UPGRADE_BUTTON_PX)
	_shop_button.pressed.connect(_on_shop_pressed)
	_shop_section.add_child(_shop_button)
	# Fornalha ([JOGO-34]): receitas de vidro.
	_furnace_view = CraftView.new()
	_furnace_view.station = "furnace"
	_furnace_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_furnace_view.craft_requested.connect(func(recipe: String, times: int) -> void:
		_result_label.text = ""
		craft_requested.emit(recipe, times))
	column.add_child(_furnace_view)
	_furnace_view.set_recipes(_recipes)
	_result_label = _label("", 24, SUCCESS_COLOR)
	_result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result_label)

	_pick_label = _label(I18n.t("smith.your_items"), 20, Color(1, 1, 1, 0.6))
	column.add_child(_pick_label)
	var scroll: ScrollContainer = ScrollContainer.new()
	# Toque um pouco torto não vira rolagem ([constant PixelMenuPanel.SCROLL_DEADZONE_PX]).
	scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Dentro do corpo com rolagem a lista precisa de uma altura mínima própria (senão encolhe a zero).
	scroll.custom_minimum_size = Vector2(0.0, PICK_LIST_MIN_PX)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	_pick_scroll = scroll
	_pick_grid = GridContainer.new()
	_pick_grid.columns = 5
	_pick_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER | Control.SIZE_EXPAND
	_pick_grid.add_theme_constant_override("h_separation", 12)
	_pick_grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(_pick_grid)

	_side.resized.connect(_fit_pick_columns)
	# Forja por cima de tudo (último filho: o PanelContainer a estica sobre o conteúdo).
	_forge = UpgradeForge.new()
	_forge.finished.connect(_on_forge_finished)
	add_child(_forge)
	_set_mode("upgrade")
	I18n.changed().connect(_on_language_changed)


## PC ([Hud]): [param enabled] = a lista "Seus itens" vai para a coluna da direita (janela larga); false = embaixo,
## como no celular.
func set_side_list(enabled: bool) -> void:
	if enabled == _side_list or not is_node_ready():
		return
	_side_list = enabled
	var target: VBoxContainer = _side if enabled else _main
	for node: Control in [_pick_label, _pick_scroll]:
		node.reparent(target, false)
	_side.visible = enabled and _mode != "furnace"
	if not enabled:
		_pick_grid.columns = 5
		_rebuild_pick_grid()
	_fit_pick_columns()
	_refresh_selected()


## true se a lista está na coluna da direita.
func is_side_list() -> bool:
	return _side_list


## Modo lado: quantos quadros cabem na largura da coluna da direita (no celular a grade fica com 5).
func _fit_pick_columns() -> void:
	if not _side_list or _side.size.x <= 0.0:
		return
	var gap: float = float(_pick_grid.get_theme_constant("h_separation"))
	# No máximo as colunas do Inventário do PC (a lista fica igual à dele quando cabe).
	var fit: int = clampi(floori((_side.size.x + gap) / (PICK_SLOT_PX + gap)), 1, InventoryView.DESKTOP_BAG_COLUMNS)
	if fit != _pick_grid.columns:
		_pick_grid.columns = fit
		_rebuild_pick_grid()


## Inventário novo (troca, melhoria): refaz a lista e mantém o item escolhido, se ainda existir.
func show_inventory(inventory: InventoryState) -> void:
	# Forjando: o "+N" novo só aparece no ápice.
	if _forge != null and _forge.is_running():
		_pending_inventory = inventory
		return
	_inventory = inventory
	_waiting = false
	_follow_worn_slot()
	if is_node_ready():
		_refresh()
		_furnace_view.show_inventory(inventory)


## O item escolhido estava vestido e outro foi vestido no lugar: a escolha passa para o novo (só tirou: continua nele).
func _follow_worn_slot() -> void:
	if _inventory == null or _selected_worn_slot.is_empty() or _in_shop_buy():
		return
	var worn: InventoryState.Item = _inventory.item_in(_selected_worn_slot)
	# Só tirou (slot vazio): continua no mesmo item, agora na mochila.
	if worn != null and worn.uid != _selected_uid:
		_select_quietly(worn.uid)


## Troca a escolha sem redesenhar (quem chama redesenha).
func _select_quietly(uid: String) -> void:
	_sell_confirm_uid = ""
	_selected_attribute = ""
	_material_uids.clear()
	_selected_uid = uid


## Moedas do personagem (atualiza o botão: faltando moedas ele desliga).
func set_gold(amount: int) -> void:
	if amount == _gold:
		return
	_gold = amount
	if is_node_ready():
		_gold_label.text = I18n.t("common.coins", {"n": InventoryView.format_gold(amount)})
		_refresh_button()


## Quantos rubis do tipo [param stone_id] há na mochila.
func _stone_count(stone_id: String) -> int:
	var total: int = 0
	if _inventory == null:
		return total
	for item: InventoryState.Item in _inventory.bag:
		if item.item_id == stone_id:
			total += item.count
	return total


## Toque no encaixe: passa para o próximo rubi que você tem (vermelho → azul → amarelo → branco → vazio).
func _cycle_stone() -> void:
	if _waiting:
		return
	var ids: Array = STONE_BONUS.keys()
	var start: int = ids.find(_stone_id) + 1
	_stone_id = ""
	for k: int in range(start, ids.size()):
		if _stone_count(ids[k]) > 0:
			_stone_id = ids[k]
			break
	_refresh_button()


## Resposta do servidor a uma tentativa ([signal Network.upgrade_result]).
func show_result(uid: String, success: bool, cost: int, attribute: String, level: int, points: int) -> void:
	var item: InventoryState.Item = _find(uid)
	var item_name: String = item.name if item != null else I18n.t("common.item")
	var message: String = ""
	if success:
		message = I18n.t("smith.upgrade_ok", {"item": item_name, "level": level, "attr": ItemAttributes.title(attribute), "points": points})
	else:
		message = I18n.t("smith.upgrade_failed", {"n": InventoryView.format_gold(cost), "level": level})
	var color: Color = SUCCESS_COLOR if success else FAIL_COLOR
	if _forge.is_running():
		# Mostra no ápice da forja; a linha de resultado só depois que ela fechar.
		if success:
			_forge.set_result(true, "+%d!" % level, I18n.t("smith.upgrade_detail", {"item": item_name, "level": level, "attr": ItemAttributes.title(attribute), "points": points}))
		else:
			_forge.set_result(false, I18n.t("smith.failed"), I18n.t("smith.failed_detail", {"n": InventoryView.format_gold(cost), "level": level}))
		_pending_message = message
		_pending_color = color
		return
	_waiting = false
	_show_message(message, color)
	_refresh_button()


## Aviso (recusa do servidor: longe, sem moedas...).
func show_notice(text: String) -> void:
	# Recusa (longe, sem moedas...) no meio da forja: fecha ela sem resultado.
	if _forge != null and _forge.is_running():
		_forge.abort()
		_apply_pending()
	_waiting = false
	_sell_confirm_uid = ""
	_show_message(text, FAIL_COLOR)
	_refresh_button()
	_refresh_shop()
	_furnace_view.stop_waiting()


## Forja fechou: aplica o inventário novo e a mensagem guardados.
func _on_forge_finished() -> void:
	_apply_pending()
	_waiting = false
	if not _pending_message.is_empty():
		_show_message(_pending_message, _pending_color)
	_pending_message = ""
	_refresh_button()


func _apply_pending() -> void:
	if _pending_inventory != null:
		_inventory = _pending_inventory
		_pending_inventory = null
		_follow_worn_slot()
		_refresh()


func _show_message(text: String, color: Color) -> void:
	_result_label.text = text
	_result_label.add_theme_color_override("font_color", color)


## Todo o inventário: vestidos primeiro (na ordem dos slots), depois a mochila, **inclusive materiais e poções** (o
## Ferreiro não melhora, não funde nem compra esses: tocar neles mostra um aviso; rubi vai para o encaixe da pedra).
func _all_items() -> Array[InventoryState.Item]:
	var items: Array[InventoryState.Item] = []
	if _inventory == null:
		return items
	for slot: String in InventoryState.SLOTS:
		var worn: InventoryState.Item = _inventory.item_in(slot)
		if worn != null:
			items.append(worn)
	items.append_array(_inventory.bag)
	return items


func _find(uid: String) -> InventoryState.Item:
	for item: InventoryState.Item in _pick_items():
		if item.uid == uid:
			return item
	return null


func _refresh() -> void:
	_gold_label.text = I18n.t("common.coins", {"n": InventoryView.format_gold(_gold)})
	_pick_label.text = I18n.t("smith.for_sale") if _in_shop_buy() else I18n.t("smith.your_items")
	_rebuild_pick_grid()
	_refresh_selected()


## Refaz a grade da lista. Comprando na Loja: as peças à venda. Nos outros casos o **Inventário idêntico ao do
## jogador**: os 4 quadros vestidos e a grade da mochila com as mesmas vagas e buracos que ele deixou (vaga livre =
## quadro vazio; [method InventoryState.cells]).
func _rebuild_pick_grid() -> void:
	for child: Node in _pick_grid.get_children():
		child.queue_free()
	if _in_shop_buy():
		for offer: InventoryState.Item in _offers:
			_add_pick_cell(offer)
		return
	if _inventory == null:
		return
	for slot: String in InventoryState.SLOTS:
		_add_pick_cell(_inventory.item_in(slot))
	# A mochila começa numa fileira nova, como no Inventário.
	var columns: int = maxi(1, _pick_grid.columns)
	for k: int in range((columns - InventoryState.SLOTS.size() % columns) % columns):
		var spacer: Control = Control.new()
		spacer.custom_minimum_size = Vector2(PICK_SLOT_PX, PICK_SLOT_PX)
		_pick_grid.add_child(spacer)
	for cell: InventoryState.Item in _inventory.cells():
		_add_pick_cell(cell)


## Um quadro da lista: [param item] (null = vaga livre, sem toque).
func _add_pick_cell(item: InventoryState.Item) -> void:
	var view: ItemSlot = ItemSlot.new()
	view.custom_minimum_size = Vector2(PICK_SLOT_PX, PICK_SLOT_PX)
	view.show_item(item)
	if item == null:
		view.disabled = true
	else:
		view.drop_highlight = 1 if item.uid == _selected_uid else 0
		view.pressed.connect(_on_pick_pressed.bind(item.uid))
	_pick_grid.add_child(view)


## Toque num quadro da lista: peça = escolhe; rubi = vai para o encaixe da pedra; outro material/poção = aviso.
func _on_pick_pressed(uid: String) -> void:
	var item: InventoryState.Item = _find(uid)
	if item != null and item.is_stackable():
		if _mode == "upgrade" and STONE_BONUS.has(item.item_id) and not _waiting:
			_stone_id = item.item_id
			_result_label.text = ""
			_refresh_button()
		else:
			_show_message(I18n.t("smith.not_usable", {"item": item.name}), FAIL_COLOR)
		return
	_select(uid)


func _select(uid: String) -> void:
	if uid != _selected_uid:
		_sell_confirm_uid = ""
		_selected_attribute = ""
		_material_uids.clear()
		_result_label.text = ""
	_selected_uid = uid
	_refresh()


## Item escolhido, a lista de atributos e o botão.
func _refresh_selected() -> void:
	var item: InventoryState.Item = _find(_selected_uid)
	for child: Node in _attribute_box.get_children():
		child.queue_free()
	_selected_slot.show_item(item)
	if item == null:
		_selected_uid = ""
		_selected_worn_slot = ""
		_selected_name.text = I18n.t("smith.pick_item")
		_selected_attrs.text = I18n.t("smith.tap_side") if _side_list else I18n.t("smith.tap_below")
		_refresh_button()
		_refresh_shop()
		return
	var worn: InventoryState.Item = _inventory.item_in(item.slot) if _inventory != null and not _in_shop_buy() else null
	_selected_worn_slot = item.slot if worn != null and worn.uid == item.uid else ""
	_selected_name.text = item.display_name()
	_selected_attrs.text = _describe(item, worn)
	_refresh_fuse()
	for id: String in item.upgrade_attributes:
		var have: int = item.attrs.get(id, 0)
		# Duas linhas (nome em cima, ganho embaixo): cabe "Velocidade de ataque" em meia largura.
		# Segunda linha: pontos e o efeito antes → depois ("5 → 7 pts · 5% → 7%"); atributo novo ganha 1 ponto.
		var text: String = I18n.t("smith.attr_upgrade", {"attr": ItemAttributes.title(id), "have": have, "next": have + 2, "from": ItemAttributes.percent_text(id, have), "to": ItemAttributes.percent_text(id, have + 2)}) \
			if have > 0 else I18n.t("smith.attr_new", {"attr": ItemAttributes.title(id), "to": ItemAttributes.percent_text(id, 1)})
		var button: Button = PixelMenuPanel.make_button(text)
		button.custom_minimum_size = Vector2(0.0, ATTRIBUTE_GRID_BUTTON_PX)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
		button.add_theme_constant_override("line_spacing", -2)
		button.toggle_mode = true
		button.button_pressed = id == _selected_attribute
		if id == _selected_attribute:
			button.add_theme_color_override("font_color", GOLD_COLOR)
			button.add_theme_color_override("font_pressed_color", GOLD_COLOR)
		button.pressed.connect(_choose_attribute.bind(id))
		_attribute_box.add_child(button)
	_refresh_button()
	_refresh_shop()


## Texto do item escolhido: o que cada atributo faz (vale enquanto vestido), a experiência para fundir e, se for da
## mochila, a comparação com o vestido do mesmo slot ([param worn]; null = nada vestido ou é o próprio).
func _describe(item: InventoryState.Item, worn: InventoryState.Item) -> String:
	var lines: Array[String] = []
	for id: String in ItemAttributes.IDS:
		if item.attrs.has(id):
			lines.append("• %s %d: %s" % [ItemAttributes.title(id), item.attrs[id], ItemAttributes.effect_text(id, item.attrs[id])])
	if lines.is_empty():
		lines.append(I18n.t("smith.no_attrs"))
	else:
		lines.push_front(I18n.t("smith.attrs_header"))
	if item.xp_next > 0.0:
		lines.append(I18n.t("smith.xp_line", {"xp": roundi(item.xp), "next": roundi(item.xp_next), "level": item.level + 1}))
	var compare: InventoryState.Item = worn if worn != null and worn.uid != item.uid else null
	if compare == null and _inventory != null and not _in_shop_buy():
		var in_slot: InventoryState.Item = _inventory.item_in(item.slot)
		compare = in_slot if in_slot != null and in_slot.uid != item.uid else null
	if compare != null:
		lines.append(I18n.t("smith.compare", {"item": compare.display_name()}))
		var any: bool = false
		for id: String in ItemAttributes.IDS:
			var mine: int = item.attrs.get(id, 0)
			var theirs: int = compare.attrs.get(id, 0)
			if mine == 0 and theirs == 0:
				continue
			any = true
			var diff: int = mine - theirs
			lines.append("• %s %d vs %d (%s)" % [ItemAttributes.title(id), mine, theirs, ("+%d" % diff) if diff > 0 else (str(diff) if diff < 0 else I18n.t("smith.equal"))])
		if not any:
			lines.append(I18n.t("smith.neither_attrs"))
	return "\n".join(lines)


func _choose_attribute(id: String) -> void:
	_selected_attribute = id
	_result_label.text = ""
	_refresh_selected()


## Passo da melhoria guiada do tutorial ([JOGO-40]): ao abrir o Ferreiro, o quadrado de dicas explica a chance e o rubi (uma vez).
func _on_visibility_changed() -> void:
	if visible and Network.instance != null and Network.instance.tutorial_step == TutorialGuide.STEP_SMITH:
		var intro: TutorialDialog = TutorialDialog.open_smith_intro(self)
		intro.finished.connect(func() -> void:
			Network.instance.send_tutorial_ack(TutorialGuide.STEP_SMITH)
			close_pressed.emit())
		return
	if visible and TutorialGuide.simulated_chance() >= 0.0 and not TutorialGuide.smith_hint_seen:
		TutorialGuide.smith_hint_seen = true
		TutorialDialog.open_smith(self)


## Texto e estado do "Melhorar": preço e chance do item escolhido; desligado sem item/atributo, sem moedas ou esperando.
func _refresh_button() -> void:
	var item: InventoryState.Item = _find(_selected_uid)
	# Pedra garantida ([JOGO-27]): só quando há pedra e a chance não é 100%.
	if _stone_count(_stone_id) <= 0:
		_stone_id = ""
	_refresh_stone_slot()
	# Chance do item: no passo da melhoria guiada do tutorial ([JOGO-40]) vale a chance simulada (59%) com ou sem rubi, e o
	# rubi vermelho soma +10% em cima (o rubi só tem efeito acima do +5; o servidor usa a mesma conta). Sem o rubi o
	# servidor recusa a melhoria guiada: o botão fica desligado com a dica.
	var chance: float = item.upgrade_chance if item != null else 1.0
	var simulated: float = TutorialGuide.simulated_chance()
	var needs_ruby: bool = simulated >= 0.0 and _stone_id != TutorialGuide.STONE
	if simulated >= 0.0:
		chance = simulated
	var bonus: float = STONE_BONUS.get(_stone_id, 0.0) if item != null and chance < 1.0 else 0.0
	_upgrade_button.text = I18n.t("smith.upgrade")
	if item == null:
		_upgrade_info.text = ""
		_upgrade_button.disabled = true
		return
	var base_pct: int = maxi(1, roundi(chance * 100.0))
	var total_pct: int = maxi(1, roundi(minf(1.0, chance + bonus) * 100.0))
	var success: String = "%d%%" % total_pct
	if bonus > 0.0:
		success = I18n.t("smith.info_stone", {"base": base_pct, "bonus": roundi(bonus * 100.0), "total": total_pct})
	_upgrade_info.text = I18n.t("smith.info", {"success": success, "fail": 100 - total_pct, "n": InventoryView.format_gold(item.upgrade_cost)})
	_upgrade_button.disabled = _waiting or _selected_attribute.is_empty() or _gold < item.upgrade_cost or needs_ruby
	if not _waiting and _selected_attribute.is_empty() and _result_label.text.is_empty():
		_show_message(I18n.t("smith.pick_attr"), Color(1, 1, 1, 0.55))
	elif not _waiting and needs_ruby and _result_label.text.is_empty():
		_show_message(I18n.t("smith.tutorial_ruby"), Color(1.0, 0.82, 0.25))
	elif not _waiting and _gold < item.upgrade_cost and _result_label.text.is_empty():
		_show_message(I18n.t("common.not_enough_gold"), FAIL_COLOR)
	elif not _waiting and bonus <= 0.0 and chance < 1.0 and _result_label.text.is_empty():
		_show_message(I18n.t("smith.fail_warning", {"level": item.level}), Color(1, 1, 1, 0.55))


## Encaixe: vazio = quadro em branco; com rubi = o item dele (ícone + quantidade), sempre do mesmo tamanho.
func _refresh_stone_slot() -> void:
	_stone_slot.visible = _mode == "upgrade"
	var shown: InventoryState.Item = null
	if not _stone_id.is_empty() and _inventory != null:
		for item: InventoryState.Item in _inventory.bag:
			if item.item_id == _stone_id:
				shown = item
				break
	_stone_slot.show_item(shown)
	_stone_slot.tooltip_text = I18n.t("smith.stone_hint") if shown == null else "%s (+%d%%)" % [shown.name, roundi(STONE_BONUS[_stone_id] * 100.0)]


func _on_upgrade_pressed() -> void:
	if _selected_uid.is_empty() or _selected_attribute.is_empty() or _waiting:
		return
	_waiting = true
	_result_label.text = ""
	_pending_message = ""
	_refresh_button()
	var item: InventoryState.Item = _find(_selected_uid)
	if LocalSettings.smith_animation():
		_forge.start(ItemIcons.item(item.item_id) if item != null else null, ItemIcons.set_color(item.set_name) if item != null else GOLD_COLOR)
	upgrade_requested.emit(_selected_uid, _selected_attribute, _stone_id)
	_stone_id = ""


# --- Fundir ([JOGO-20]) ---

## Maior experiência (xp) que [method level_xp] devolve: acima disso o inteiro estouraria.
const LEVEL_XP_CAP: float = 1.0e15
## Quantos níveis a prévia da fusão calcula no máximo (a conta real é do servidor).
const PREVIEW_MAX_LEVELS: int = 5000

## Experiência para ir do nível [param level] ao seguinte (50 no +0, 10% a mais por nível, inteiro).
## ATENÇÃO: = levelXp/upgradeCost em mmo-server/src/items/fusion.ts e upgrade.ts (só para a prévia; o servidor decide).
static func level_xp(level: int) -> int:
	# Teto: nível muito alto estoura o inteiro (pow vira infinito) e a prévia travava o jogo.
	return roundi(minf(50.0 * pow(1.1, maxi(level, 0)), LEVEL_XP_CAP))


## Onde [param item] fica depois de receber [param xp]: [nível, experiência guardada, níveis ganhos].
static func preview_fusion(item: InventoryState.Item, xp: float) -> Array[float]:
	var level: int = item.level
	var banked: float = item.xp + xp
	var gained: int = 0
	# PREVIEW_MAX_LEVELS: peça de admin (/upgrade 1000) carrega experiência astronômica; sem teto o laço não acabava.
	while gained < PREVIEW_MAX_LEVELS and banked >= float(level_xp(level)):
		banked -= float(level_xp(level))
		level += 1
		gained += 1
	return [float(level), banked, float(gained)]


func _set_mode(mode: String) -> void:
	_mode = mode
	_material_uids.clear()
	_result_label.text = ""
	_tab_bar.select(mode)
	_upgrade_section.visible = mode == "upgrade"
	_fuse_section.visible = mode == "fuse"
	_shop_section.visible = mode == "shop"
	var furnace: bool = mode == "furnace"
	_furnace_view.visible = furnace
	_selected_row.visible = not furnace
	_pick_label.visible = not furnace
	_pick_scroll.visible = not furnace
	_side.visible = _side_list and not furnace
	_refresh_stone_slot()
	if mode == "shop" and _offers.is_empty():
		shop_open_requested.emit()
	_set_shop_buy(_shop_buy)


static func _tab_title(mode: String) -> String:
	match mode:
		"upgrade":
			return I18n.t("smith.tab.upgrade")
		"fuse":
			return I18n.t("smith.tab.fuse")
		"furnace":
			return I18n.t("smith.tab.furnace")
	return I18n.t("smith.tab.shop")


# --- Fornalha ([JOGO-34]) ---

## Receitas do welcome ([member Network.recipes]): a Fornalha mostra as dela.
func set_recipes(recipes: Array[CraftRecipe]) -> void:
	_recipes = recipes
	if _furnace_view != null:
		_furnace_view.set_recipes(recipes)


## Craft feito na Fornalha ([signal Network.craft_result]).
func show_craft_result(item_name: String, made: int) -> void:
	if is_node_ready():
		_show_message(I18n.t("craft.done", {"n": made, "item": item_name}), SUCCESS_COLOR)


# --- Loja ([JOGO-23]) ---

## Lista da Loja chegou do servidor: [param items] (+0) e o preço de cada um ([param prices], mesma ordem).
func show_shop(items: Array[InventoryState.Item], prices: Array[int]) -> void:
	_offers = items
	_offer_prices.clear()
	for i: int in range(mini(items.size(), prices.size())):
		_offer_prices[items[i].uid] = prices[i]
	if is_node_ready() and _in_shop_buy():
		_refresh()


## Compra/venda feita ([signal Network.shop_result]): mensagem com o item e as moedas.
func show_shop_result(action: String, item_id: String, gold: int) -> void:
	var item_name: String = I18n.t("common.item")
	for offer: InventoryState.Item in _offers:
		if offer.item_id == item_id:
			item_name = offer.name
	_waiting = false
	_sell_confirm_uid = ""
	if action == "buy":
		_show_message(I18n.t("smith.bought", {"item": item_name, "n": InventoryView.format_gold(gold)}), SUCCESS_COLOR)
	else:
		_show_message(I18n.t("smith.sold", {"item": item_name, "n": InventoryView.format_gold(gold)}), GOLD_COLOR)
	_refresh_shop()


func _in_shop_buy() -> bool:
	return _mode == "shop" and _shop_buy


## O que a lista de baixo mostra: as peças à venda (Loja → Comprar) ou os seus itens.
func _pick_items() -> Array[InventoryState.Item]:
	return _offers if _in_shop_buy() else _all_items()


func _set_shop_buy(buy: bool) -> void:
	if buy != _shop_buy:
		_selected_uid = ""
	_shop_buy = buy
	_sell_confirm_uid = ""
	_shop_bar.select("buy" if buy else "sell")
	_refresh()


## Texto e estado do botão da Loja: preço da peça (Comprar) ou quanto o ferreiro paga (Vender).
func _refresh_shop() -> void:
	if _shop_button == null or _mode != "shop":
		return
	var item: InventoryState.Item = _find(_selected_uid)
	if item == null:
		_shop_button.text = I18n.t("smith.buy") if _shop_buy else I18n.t("smith.sell")
		_shop_button.disabled = true
		return
	if _shop_buy:
		var price: int = _offer_prices.get(item.uid, 0)
		_shop_button.text = I18n.t("smith.buy_for", {"n": InventoryView.format_gold(price)})
		_shop_button.disabled = _waiting or _gold < price
		if not _waiting and _gold < price and _result_label.text.is_empty():
			_show_message(I18n.t("common.not_enough_gold"), FAIL_COLOR)
		return
	var worn: bool = _inventory != null and not _inventory.bag.has(item)
	if worn:
		_shop_button.text = I18n.t("smith.unequip_first")
		_shop_button.disabled = true
		return
	if _sell_confirm_uid == item.uid:
		_shop_button.text = I18n.t("smith.confirm_sell", {"item": item.display_name(), "n": InventoryView.format_gold(item.sell_price)})
	else:
		_shop_button.text = I18n.t("smith.sell_for", {"n": InventoryView.format_gold(item.sell_price)})
	_shop_button.disabled = _waiting


func _on_shop_pressed() -> void:
	var item: InventoryState.Item = _find(_selected_uid)
	if item == null or _waiting:
		return
	if _shop_buy:
		_waiting = true
		_result_label.text = ""
		shop_buy_requested.emit(item.item_id)
	elif item.level > 0 and _sell_confirm_uid != item.uid:
		# Item melhorado: o primeiro toque só pede confirmação ([JOGO-23]). O mesmo botão vira "Confirmar": ignora
		# toques por um instante (o 2º toque de um toque duplo vendia o item melhorado sem querer).
		_sell_confirm_uid = item.uid
		UiFx.hold_off(_shop_button)
	else:
		_waiting = true
		_result_label.text = ""
		shop_sell_requested.emit(item.uid)
	_refresh_shop()


## Itens iguais ao escolhido na mochila (os que podem ser sacrificados).
func _materials(item: InventoryState.Item) -> Array[InventoryState.Item]:
	var result: Array[InventoryState.Item] = []
	if item == null or _inventory == null:
		return result
	for other: InventoryState.Item in _inventory.bag:
		if other.uid != item.uid and other.item_id == item.item_id:
			result.append(other)
	return result


## Lista dos iguais, a prévia e o botão "Fundir".
func _refresh_fuse() -> void:
	if _fuse_section == null:
		return
	for child: Node in _material_grid.get_children():
		child.queue_free()
	var item: InventoryState.Item = _find(_selected_uid)
	var materials: Array[InventoryState.Item] = _materials(item)
	var still_there: Array[String] = []
	for chosen: String in _material_uids:
		if _find(chosen) != null:
			still_there.append(chosen)
	_material_uids = still_there
	for other: InventoryState.Item in materials:
		var view: ItemSlot = ItemSlot.new()
		view.custom_minimum_size = Vector2(PICK_SLOT_PX, PICK_SLOT_PX)
		view.show_item(other)
		view.drop_highlight = 1 if _material_uids.has(other.uid) else 0
		view.pressed.connect(_choose_material.bind(other.uid))
		_material_grid.add_child(view)
	_fuse_button.disabled = true
	_fuse_button.text = I18n.t("smith.fuse")
	if item == null:
		_fuse_hint.text = I18n.t("smith.fuse_intro")
		return
	if materials.is_empty():
		_fuse_hint.text = I18n.t("smith.fuse_none", {"item": item.name})
		return
	if _material_uids.is_empty():
		_fuse_hint.text = I18n.t("smith.fuse_pick_material")
		return
	var total_xp: float = 0.0
	for chosen: String in _material_uids:
		var piece: InventoryState.Item = _find(chosen)
		if piece != null:
			total_xp += piece.fusion_xp
	var after: Array[float] = preview_fusion(item, total_xp)
	var level_after: int = int(after[0])
	var percent: int = roundi(after[1] / float(level_xp(level_after)) * 100.0)
	_fuse_hint.text = I18n.t("smith.fuse_preview", {"count": _material_uids.size(), "xp": roundi(total_xp),
		"item": item.name, "level": item.level, "after": level_after, "percent": percent, "next": level_after + 1})
	_fuse_button.text = I18n.t("smith.fuse_with", {"count": _material_uids.size()})
	_fuse_button.disabled = _waiting


## Marca ou desmarca [param uid] como sacrificado (dá para escolher vários de uma vez).
func _choose_material(uid: String) -> void:
	if _material_uids.has(uid):
		_material_uids.erase(uid)
	else:
		_material_uids.append(uid)
	_result_label.text = ""
	_refresh_fuse()


func _on_fuse_pressed() -> void:
	if _selected_uid.is_empty() or _material_uids.is_empty() or _waiting:
		return
	_waiting = true
	_result_label.text = ""
	_pending_message = ""
	_fuse_button.disabled = true
	var item: InventoryState.Item = _find(_selected_uid)
	if LocalSettings.smith_animation():
		_forge.start(ItemIcons.item(item.item_id) if item != null else null, ItemIcons.set_color(item.set_name) if item != null else GOLD_COLOR)
	fuse_requested.emit(_selected_uid, _material_uids.duplicate())


## Resposta do servidor a uma fusão ([signal Network.fuse_result]).
func show_fuse_result(uid: String, levels_gained: int, xp_gained: float, level: int, xp: float, xp_next: float) -> void:
	var item: InventoryState.Item = _find(uid)
	var item_name: String = item.name if item != null else I18n.t("common.item")
	var detail: String = I18n.t("smith.fuse_detail", {"item": item_name, "level": level, "xp": roundi(xp), "next": roundi(xp_next)})
	var big: String = ("+%d!" % level) if levels_gained > 0 else I18n.t("smith.exp_gain", {"n": roundi(xp_gained)})
	var message: String = I18n.tn("smith.fused_levels", levels_gained, {"detail": detail}) if levels_gained > 0 else I18n.t("smith.fused", {"detail": detail})
	_material_uids.clear()
	if _forge.is_running():
		_forge.set_result(true, big, detail)
		_pending_message = message
		_pending_color = SUCCESS_COLOR
		return
	_waiting = false
	_show_message(message, SUCCESS_COLOR)


## Idioma trocado: refaz os textos montados em código (lista, item escolhido, botões da aba aberta).
func _on_language_changed() -> void:
	_refresh()
	match _mode:
		"upgrade":
			_refresh_button()
		"fuse":
			_refresh_fuse()
		"shop":
			_refresh_shop()


static func _label(text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
