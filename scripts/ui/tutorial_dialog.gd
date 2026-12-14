class_name TutorialDialog
extends Control
## Quadrado de dicas do tutorial ([JOGO-40]): fundo escurecido e uma caixa no meio da tela com uma dica por página,
## quase sem texto: título curto, uma figura (ícones dos itens, setas, porcentagens) e uma frase curta. Bloqueia o toque
## no que está atrás até o fim (o jogador vê antes de mexer). Cobre a tela inteira (nó de nível superior), então funciona
## dentro de qualquer janela. Quando acaba, emite [signal finished] e se remove sozinho.
##
## Hoje há um conjunto de páginas: o do Ferreiro ([method open_smith]): a melhoria, a chance, o rubi, os 4 rubis e o gasto.

## O jogador viu todas as páginas.
signal finished

## Quantas páginas tem o conjunto do Ferreiro.
const SMITH_PAGES: int = 5
## Quantas páginas tem a apresentação do Ferreiro ([method open_smith_intro]) e até que nível a melhoria nunca falha.
const INTRO_PAGES: int = 2
## Quantas páginas tem a dica do mapa ([method open_map]).
const MAP_PAGES: int = 5
## Monstros por acampamento pequeno/médio/grande (grande: +1 chefe). ATENÇÃO: = `CAMP_MONSTERS` em `world.ts` do servidor.
const _CAMP_COUNTS: Array[int] = [4, 8, 15]
const _CAMP_DIAMETER: Array[float] = [72.0, 98.0, 124.0]
const _MAP_RED: Color = Color(0.9, 0.2, 0.2)
## Prêmio do fim do tutorial. ATENÇÃO: = `TUTORIAL_REWARD` em `tutorial.ts` do servidor.
const _REWARD_GOLD: int = 200
const _REWARD_XP: int = 20
const _REWARD_POTIONS: int = 5
const _SAFE_LEVEL: int = 5
## Chance (%) da melhoria guiada sem rubi e o bônus (%) do rubi do tutorial. ATENÇÃO: = `TutorialGuide.SIMULATED_CHANCE` e
## `STONE_BONUS["ruby_red"]` do Ferreiro (`blacksmith_panel.gd`).
const _BASE_PERCENT: int = 59
const _RED_BONUS_PERCENT: int = 10
## Os 4 rubis da menor para a maior chance: id do item, cor da barra e bônus (%). ATENÇÃO: bônus = `STONE_BONUS` do Ferreiro.
const _RUBIES: Array[String] = ["ruby_red", "ruby_blue", "ruby_yellow", "ruby_white"]
const _RUBY_COLORS: Array[Color] = [Color(0.92, 0.27, 0.27), Color(0.30, 0.58, 1.0), Color(1.0, 0.84, 0.25), Color(0.95, 0.95, 0.95)]
const _RUBY_BONUS: Array[int] = [10, 25, 50, 100]
## Altura (px) da barra do rubi que dá 100%; as outras são proporcionais.
const _BAR_MAX: float = 90.0
## Tamanho (px) dos ícones grandes e da altura mínima da área da figura (evita a caixa pular de tamanho entre páginas).
const _ICON_PX: float = 72.0
## Lado (px) do mapa de exemplo das páginas do mapa.
const _MAP_PX: float = 360.0
const _VISUAL_HEIGHT: float = 230.0
const _GOLD: Color = Color(1.0, 0.82, 0.25)
const _GREEN: Color = Color(0.45, 0.85, 0.40)
const _RED: Color = Color(0.95, 0.35, 0.35)
## Ícone da arma mostrada nas figuras (qualquer arma serve, é só um exemplo).
const _WEAPON_ICON: String = "knight_sword"

var _page: int = 0
var _total: int = SMITH_PAGES
var _title: Label = null
var _visual: VBoxContainer = null
var _caption: Label = null
var _next: Button = null
var _panel: PanelContainer = null
## Prefixo das chaves de texto das páginas (`<prefixo>_N` = título, `<prefixo>_N_sub` = frase).
var _prefix: String = "tutorial.smith"
## Conjunto de páginas: `smith` (5, passo da melhoria), `intro` (2, apresentação do Ferreiro), `map` (5, o mapa: monstros
## soltos, acampamentos e baús) ou `done` (1, fim do tutorial com o prêmio).
var _kind: String = "smith"


## Abre as dicas do Ferreiro. Devolve o quadrado, já filho de [param parent].
static func open_smith(parent: Node) -> TutorialDialog:
	var dialog: TutorialDialog = TutorialDialog.new()
	dialog._build()
	parent.add_child(dialog)
	dialog._show_page()
	return dialog


## Abre a apresentação do Ferreiro (passo "Vá até o Ferreiro"): 2 páginas, o que ele faz e até onde a melhoria é garantida.
static func open_smith_intro(parent: Node) -> TutorialDialog:
	var dialog: TutorialDialog = TutorialDialog.new()
	return _open_kind(parent, "intro", INTRO_PAGES)


## Abre as dicas do mapa (passo "abra o mapa", antes de ir caçar): monstros soltos, acampamentos, baú no centro e o que ele dá.
static func open_map(parent: Node) -> TutorialDialog:
	return _open_kind(parent, "map", MAP_PAGES)


## Abre a janela de fim do tutorial, com o prêmio.
static func open_done(parent: Node) -> TutorialDialog:
	return _open_kind(parent, "done", 1)


static func _open_kind(parent: Node, kind: String, total: int) -> TutorialDialog:
	var dialog: TutorialDialog = TutorialDialog.new()
	dialog._kind = kind
	dialog._prefix = "tutorial." + kind
	dialog._total = total
	dialog._build()
	parent.add_child(dialog)
	dialog._show_page()
	return dialog


func _build() -> void:
	name = "TutorialDialog"
	top_level = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim: ColorRect = ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"PixelFrame"
	center.add_child(_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.custom_minimum_size.x = 520.0
	_panel.add_child(column)
	_title = PixelMenuPanel.make_label("", _GOLD)
	_title.add_theme_font_size_override("font_size", 32)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	column.add_child(PixelMenuPanel.make_divider())
	_visual = VBoxContainer.new()
	_visual.alignment = BoxContainer.ALIGNMENT_CENTER
	_visual.custom_minimum_size.y = _VISUAL_HEIGHT
	column.add_child(_visual)
	_caption = PixelMenuPanel.make_label("")
	_caption.add_theme_font_size_override("font_size", 26)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_caption)
	column.add_child(_dots())
	_next = PixelMenuPanel.make_button("")
	_next.pressed.connect(_on_next)
	column.add_child(_next)


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()
	SoundPlayer.play("ui_open")
	UiFx.pop_in(_panel)


## A caixa cabe na tela estreita (com margem), até 520 px.
func _fit() -> void:
	if _panel != null and _panel.get_child_count() > 0:
		var column: Control = _panel.get_child(0) as Control
		column.custom_minimum_size.x = clampf(get_viewport_rect().size.x - 120.0, 260.0, 520.0)


## Bolinhas de progresso (a da página atual acesa) embaixo da figura.
func _dots() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Dots"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for i: int in range(_total):
		var dot: ColorRect = ColorRect.new()
		dot.custom_minimum_size = Vector2(12.0, 12.0)
		row.add_child(dot)
	return row


func _show_page() -> void:
	_title.text = I18n.t("%s_%d" % [_prefix, _page + 1])
	_caption.text = I18n.t("%s_%d_sub" % [_prefix, _page + 1])
	_next.text = I18n.t("tutorial.got_it" if _page == _total - 1 else "tutorial.next")
	var dots: HBoxContainer = _panel.get_child(0).get_node("Dots") as HBoxContainer
	for i: int in range(dots.get_child_count()):
		(dots.get_child(i) as ColorRect).color = _GOLD if i == _page else Color(1.0, 1.0, 1.0, 0.25)
	for child: Node in _visual.get_children():
		_visual.remove_child(child)
		child.queue_free()
	if _kind == "map":
		_map_page()
		return
	if _kind == "done":
		_done_page()
		return
	if _kind == "intro":
		if _page == 0:
			# Cada arma é única: o jogador escolhe QUAL atributo dela melhorar.
			_visual.add_child(_row([_icon(_WEAPON_ICON)]))
			_visual.add_child(_row([_chip(I18n.t("attr.damage"), _GOLD, 22), _chip(I18n.t("attr.crit"), _GREEN, 22), _chip(I18n.t("attr.attackSpeed"), Color(0.45, 0.7, 1.0), 22)]))
		else:
			_visual.add_child(_row([_chip("+1 … +%d" % _SAFE_LEVEL, _GREEN, 30), _arrow(), _chip("100%", _GREEN, 30)]))
			_visual.add_child(_row([_chip("+%d …" % (_SAFE_LEVEL + 1), _RED, 30), _arrow(), _chip("?", _RED, 30)]))
		return
	match _page:
		0:
			_visual.add_child(_row([_icon(_WEAPON_ICON), _arrow(), _icon(_WEAPON_ICON), _chip("+1", _GREEN, 34)]))
		1:
			_visual.add_child(_row([_icon(_WEAPON_ICON), _chip("%d%%" % _BASE_PERCENT, _GOLD, 56)]))
			_visual.add_child(_row([_chip("✓ " + I18n.t("tutorial.smith_ok"), _GREEN, 24), _chip("✗ " + I18n.t("tutorial.smith_fail"), _RED, 24)]))
		2:
			_visual.add_child(_row([_icon(_WEAPON_ICON), _plus(), _icon("ruby_red")]))
			_visual.add_child(_row([_chip("%d%%" % _BASE_PERCENT, Color(0.7, 0.7, 0.7), 40), _arrow(), _chip("%d%%" % (_BASE_PERCENT + _RED_BONUS_PERCENT), _GREEN, 48)]))
		3:
			_visual.add_child(_ruby_columns())
		_:
			_visual.add_child(_row([_icon("ruby_red"), _arrow(), _faded(_icon("ruby_red")), _chip("−1", _RED, 34)]))
			_visual.add_child(_row([_icon("ruby_blue"), _icon("ruby_yellow"), _icon("ruby_white"), _chip("★", _GOLD, 34)]))


func _on_next() -> void:
	SoundPlayer.play("ui_click")
	if _page < _total - 1:
		_page += 1
		_show_page()
		return
	finished.emit()
	queue_free()


## Linha centralizada com [param items] lado a lado.
func _row(items: Array[Control]) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	for item: Control in items:
		row.add_child(item)
	return row


## Ícone do item [param item_id] em tamanho grande, sem suavizar (pixel art).
func _icon(item_id: String, size: float = _ICON_PX) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = ItemIcons.item(item_id)
	rect.custom_minimum_size = Vector2(size, size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return rect


## Deixa [param node] apagado (o rubi "gasto").
func _faded(node: Control) -> Control:
	node.modulate = Color(1.0, 1.0, 1.0, 0.25)
	return node


## Seta "vira" entre duas figuras.
func _arrow() -> Label:
	var label: Label = PixelMenuPanel.make_label("»", _GOLD)
	label.add_theme_font_size_override("font_size", 48)
	return label


## Sinal de "+" entre duas figuras.
func _plus() -> Label:
	var label: Label = PixelMenuPanel.make_label("+", _GOLD)
	label.add_theme_font_size_override("font_size", 48)
	return label


## Etiqueta arredondada colorida com [param text] (porcentagens e marcas), fonte [param font_px].
func _chip(text: String, color: Color, font_px: int) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(14)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	chip.add_theme_stylebox_override("panel", style)
	var label: Label = PixelMenuPanel.make_label(text, Color(0.1, 0.08, 0.05))
	label.add_theme_font_size_override("font_size", font_px)
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_child(label)
	return chip


## Os 4 rubis lado a lado: ícone, barra (altura = chance que dá), bônus e nome. Maior rubi = barra maior.
func _ruby_columns() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for i: int in range(_RUBIES.size()):
		var column: VBoxContainer = VBoxContainer.new()
		column.alignment = BoxContainer.ALIGNMENT_END
		column.add_theme_constant_override("separation", 4)
		column.custom_minimum_size = Vector2(104.0, _VISUAL_HEIGHT)
		var bonus: Label = PixelMenuPanel.make_label("+%d%%" % _RUBY_BONUS[i], _RUBY_COLORS[i])
		bonus.add_theme_font_size_override("font_size", 24)
		bonus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(bonus)
		var bar: ColorRect = ColorRect.new()
		bar.color = _RUBY_COLORS[i]
		bar.custom_minimum_size.y = maxf(14.0, _BAR_MAX * float(_RUBY_BONUS[i]) / 100.0)
		column.add_child(bar)
		var icon: TextureRect = _icon(_RUBIES[i], 52.0)
		column.add_child(icon)
		var name_label: Label = PixelMenuPanel.make_label(I18n.t("item.%s.name" % _RUBIES[i]), Color(0.9, 0.9, 0.9))
		name_label.add_theme_font_size_override("font_size", 16)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(name_label)
		row.add_child(column)
	return row


## Página [member _page] da dica do mapa: pedaços do mapa 2D de verdade da Campina ([TutorialMapView]) com os marcadores
## (ponto vermelho = monstro; círculo = acampamento) e, na página dos prêmios, o baú com o que ele dá.
func _map_page() -> void:
	match _page:
		0:
			_visual.add_child(TutorialMapView.make(TutorialMapView.Mode.SOLO, _MAP_PX))
		1:
			_visual.add_child(TutorialMapView.make(TutorialMapView.Mode.CAMPS, _MAP_PX))
		2:
			_visual.add_child(TutorialMapView.make(TutorialMapView.Mode.CHEST, _MAP_PX))
		3:
			_visual.add_child(_row([_chest(true), _arrow(), _icon(_WEAPON_ICON), _icon("knight_helm"), _coin_icon()]))
		_:
			_visual.add_child(TutorialMapView.make(TutorialMapView.Mode.CHOICE, _MAP_PX))


## Fim do tutorial: o prêmio em 4 cartões lado a lado (moedas, poção de vida, poção de mana e XP), cada um com figura,
## quantidade e nome.
func _done_page() -> void:
	var coin: InventoryView.CoinIcon = InventoryView.CoinIcon.new()
	coin.custom_minimum_size = Vector2(56.0, 56.0)
	var xp: Control = _dot(_GREEN, 56.0)
	var xp_label: Label = PixelMenuPanel.make_label("XP", Color(0.1, 0.08, 0.05))
	xp_label.add_theme_font_size_override("font_size", 24)
	xp_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	xp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	xp.add_child(xp_label)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.add_child(_reward_card(coin, "+%d" % _REWARD_GOLD, I18n.t("tutorial.map_coins"), _GOLD))
	row.add_child(_reward_card(_icon("health_potion", 56.0), "×%d" % _REWARD_POTIONS, I18n.item_name("health_potion", ""), _RED))
	row.add_child(_reward_card(_icon("mana_potion", 56.0), "×%d" % _REWARD_POTIONS, I18n.item_name("mana_potion", ""), Color(0.45, 0.7, 1.0)))
	row.add_child(_reward_card(xp, "+%d" % _REWARD_XP, "XP", _GREEN))
	_visual.add_child(row)


## Cartão de prêmio: moldura de [param color] com a figura [param icon] em cima, a quantidade [param amount] e o nome.
func _reward_card(icon: Control, amount: String, label: String, color: Color) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.12)
	style.border_color = color
	style.set_border_width_all(3)
	style.set_corner_radius_all(12)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 10.0
	card.add_theme_stylebox_override("panel", style)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.custom_minimum_size.x = 84.0
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon)
	var amount_label: Label = PixelMenuPanel.make_label(amount, color)
	amount_label.add_theme_font_size_override("font_size", 28)
	amount_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(amount_label)
	var name_label: Label = PixelMenuPanel.make_label(label, Color(0.9, 0.9, 0.9))
	name_label.add_theme_font_size_override("font_size", 16)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_label)
	card.add_child(column)
	return card


## Bolinha cheia de [param color] e diâmetro [param size] (px): um monstro no mapa.
func _dot(color: Color, size: float) -> Control:
	var dot: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(size))
	dot.add_theme_stylebox_override("panel", style)
	dot.custom_minimum_size = Vector2(size, size)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return dot


## Acampamento: círculo de contorno [param color] e diâmetro [param size] (px) com [param count] dentro e [param label] embaixo.
func _camp(count: String, size: float, color: Color, label: String) -> Control:
	var column: VBoxContainer = VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.custom_minimum_size.x = maxf(size, 96.0)
	var ring: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(color.r, color.g, color.b, 0.18)
	style.border_color = color
	style.set_border_width_all(4)
	style.set_corner_radius_all(int(size))
	ring.add_theme_stylebox_override("panel", style)
	ring.custom_minimum_size = Vector2(size, size)
	column.add_child(ring)
	if not count.is_empty():
		var number: Label = PixelMenuPanel.make_label(count, Color(1, 1, 1))
		number.add_theme_font_size_override("font_size", 30)
		number.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ring.add_child(number)
	if not label.is_empty():
		var name_label: Label = PixelMenuPanel.make_label(label, Color(0.9, 0.9, 0.9))
		name_label.add_theme_font_size_override("font_size", 18)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		column.add_child(name_label)
	return column


## Baú desenhado com retângulos (marrom com faixa dourada); [param open]: tampa levantada e brilho dourado.
func _chest(open: bool) -> Control:
	var chest: Control = Control.new()
	chest.custom_minimum_size = Vector2(96.0, 84.0)
	var parts: Array[Array] = [
		[Vector2(8.0, 40.0), Vector2(80.0, 40.0), Color(0.45, 0.28, 0.12)],
		[Vector2(8.0, 6.0 if open else 20.0), Vector2(80.0, 24.0), Color(0.62, 0.40, 0.18)],
		[Vector2(42.0, 6.0 if open else 20.0), Vector2(12.0, 74.0 if open else 60.0), _GOLD],
		[Vector2(40.0, 36.0), Vector2(16.0, 14.0), Color(0.8, 0.6, 0.1)],
	]
	if open:
		parts.insert(0, [Vector2(14.0, 30.0), Vector2(68.0, 14.0), Color(1.0, 0.9, 0.4, 0.9)])
	for part: Array in parts:
		var rect: ColorRect = ColorRect.new()
		rect.position = part[0]
		rect.size = part[1]
		rect.color = part[2]
		chest.add_child(rect)
	return chest


## Moeda pixel art em tamanho de ícone.
func _coin_icon() -> Control:
	var coin: InventoryView.CoinIcon = InventoryView.CoinIcon.new()
	coin.custom_minimum_size = Vector2(48.0, 48.0)
	return coin
