class_name PixelMenuPanel
extends PanelContainer
## Base dos painéis do Menu feitos por código ([CLI-08]): moldura pixel art (variação `PixelPanel` do tema,
## [CLI-07]), centralizado na tela, com cabeçalho (título + X no canto superior direito), uma área de conteúdo
## ([member body]) e o botão "Voltar" embaixo. Quem herda só preenche [member body].
##
## Usado pelos painéis sociais ([SOC-02]: Jogadores Próximos, opções do jogador, Atributos); as próximas etapas
## (Grupo, Amigos) reaproveitam. A [Hud] abre/fecha (um painel por vez, fundo escurecido atrás).
##
## Também é a caixa de peças da interface ([CLI-07]): botões, botões de escolha ([method make_tab] / [method mark_tab];
## abas de verdade são [PixelTabBar]), lista que
## rola ([method make_scroll]), seção, divisória, estado vazio e o quadradinho de online. Carregando = [SkeletonLoader];
## animações e travas contra toque duplo = [UiFx].

## Tocou no X: fechar o menu inteiro.
signal close_pressed
## Tocou em "Voltar": volta para o painel anterior (a [Hud] decide qual).
signal back_pressed

## X vermelho dos botões de fechar ([method make_close_button]).
const CLOSE_ICON: Texture2D = preload("res://assets/ui/pixel/icon_close.png")
## Largura do painel (px no espaço de referência 720×1280), igual à do Menu.
const PANEL_WIDTH_PX: float = 640.0
## Altura dos botões de lista/ação (px), igual à dos botões do Menu.
const BUTTON_HEIGHT_PX: float = 96.0
## Tamanho da fonte dos botões e do título (px).
const BUTTON_FONT_PX: int = 34
const TITLE_FONT_PX: int = 44
## Tamanho da fonte dos textos de conteúdo (px).
const TEXT_FONT_PX: int = 28
## Menor lado (px) de qualquer coisa tocável (botão, aba, campo, X de fechar): ~44–48 dp num celular de 360–411 dp
## de largura (o espaço de referência tem 720 px), o mínimo do Android/iOS. Ver mmo-docs [CLI-08]. O teste da
## interface ([CLI-12]) falha se um botão ficar menor.
const TOUCH_MIN_PX: float = 88.0
## Menor fonte (px) de texto que o jogador precisa ler (~12 sp no celular).
const MIN_FONT_PX: int = 24
## Fonte (px) e altura (px) das abas ([method make_tab]).
const TAB_FONT_PX: int = 24
const TAB_HEIGHT_PX: float = TOUCH_MIN_PX
## Cor do título (dourado das mensagens de status, [CLI-07]) e dos textos secundários/apagados.
const TITLE_COLOR: Color = Color(1, 0.85, 0.6)
const MUTED_COLOR: Color = Color(1, 1, 1, 0.7)
## Cor do filete dourado da divisória (sob o título e entre seções).
const DIVIDER_COLOR: Color = Color(0.85, 0.66, 0.32, 0.55)
## Cores do quadradinho de online/offline ([method set_presence]).
const PRESENCE_ON_COLOR: Color = Color(0.35, 0.9, 0.45)
const PRESENCE_OFF_COLOR: Color = Color(0.45, 0.45, 0.5)
## Zona morta da rolagem (px): o dedo precisa andar isso antes de a lista rolar; abaixo disso é um toque no botão.
## Sem ela, um toque um pouco torto numa lista virava rolagem (e o botão não respondia) ou o contrário.
const SCROLL_DEADZONE_PX: int = 18

## Onde o painel filho põe o conteúdo (entre o cabeçalho e o "Voltar").
var body: VBoxContainer = null
## Botão "Voltar" (o filho pode esconder se não fizer sentido).
var back_button: Button = null

var _title: Label = null


## [param height_px] = altura fixa do painel (0 = só o necessário para o conteúdo).
func _init(height_px: float = 0.0) -> void:
	theme_type_variation = &"PixelPanel"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	# Âncoras no centro e crescimento para os dois lados: o tamanho mínimo abre o painel centralizado.
	anchor_left = 0.5
	anchor_right = 0.5
	anchor_top = 0.5
	anchor_bottom = 0.5
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(PANEL_WIDTH_PX, height_px)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	add_child(column)

	var header: Control = Control.new()
	header.custom_minimum_size = Vector2(0.0, TOUCH_MIN_PX)
	column.add_child(header)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.add_theme_font_size_override("font_size", TITLE_FONT_PX)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.clip_text = true
	_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title.add_theme_color_override("font_color", TITLE_COLOR)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	_title.add_theme_constant_override("shadow_offset_x", 0)
	_title.add_theme_constant_override("shadow_offset_y", 3)
	# Não cobre o X.
	_title.offset_left = TOUCH_MIN_PX + 4.0
	_title.offset_right = -(TOUCH_MIN_PX + 4.0)
	header.add_child(_title)
	var close: Button = make_close_button()
	close.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	close.offset_left = -TOUCH_MIN_PX
	close.offset_bottom = TOUCH_MIN_PX
	close.pressed.connect(close_pressed.emit)
	header.add_child(close)
	column.add_child(make_divider())

	body = VBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)

	back_button = set_icon(make_button(I18n.t("common.back")), "icon_arrow_left", 36)
	I18n.bind(back_button, "common.back")
	back_button.pressed.connect(back_pressed.emit)
	column.add_child(back_button)


## Troca o título do cabeçalho (texto pronto; não muda sozinho na troca de idioma).
func set_title(text: String) -> void:
	_title.remove_from_group(I18n.BOUND_GROUP)
	_title.text = text


## Título pela chave [param key] ([I18n]): troca sozinho quando o idioma muda.
func set_title_key(key: String, params: Dictionary = {}) -> void:
	I18n.bind(_title, key, params)


## Botão no estilo do Menu (`PixelButton`: fundo das cartas em pixel art), com o texto à esquerda se
## [param align_left].
static func make_button(text: String, align_left: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.theme_type_variation = &"PixelButton"
	button.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT_PX)
	button.add_theme_font_size_override("font_size", BUTTON_FONT_PX)
	button.focus_mode = Control.FOCUS_NONE
	if align_left:
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	# Texto que não cabe termina em "…" (antes era cortado no meio da letra).
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiFx.add_press_feedback(button)
	return button


## Põe o ícone pixel art [param file_name] (`assets/ui/pixel/<nome>.png`, de `tools/ui/make_pixel_ui.gd`) no
## [param button], ampliado (pixel a pixel) para [param size_px] de lado. A fonte pixel art não tem emoji: ícone é
## imagem. A textura já sai ampliada (em vez de `expand_icon`) para o botão contar o ícone na largura mínima: com
## `expand_icon`, um botão do tamanho do texto (filtros do Mercado, abas do chat) espremia o ícone até sumir.
static func set_icon(button: Button, file_name: String, size_px: int = 40) -> Button:
	button.icon = icon_texture(file_name, size_px)
	return button


## O ícone pixel art [param file_name] ampliado pixel a pixel para [param size_px] de lado (feito uma vez e guardado).
static func icon_texture(file_name: String, size_px: int) -> Texture2D:
	var key: String = "%s@%d" % [file_name, size_px]
	if not _icon_cache.has(key):
		var source: Texture2D = load("res://assets/ui/pixel/%s.png" % file_name) as Texture2D
		var image: Image = source.get_image()
		image.resize(size_px, size_px, Image.INTERPOLATE_NEAREST)
		_icon_cache[key] = ImageTexture.create_from_image(image)
	return _icon_cache[key]


## Ícones já ampliados por [method set_icon] ("nome@tamanho" → textura): cada um é feito uma vez só.
static var _icon_cache: Dictionary[String, Texture2D] = {}


## Botão de fechar ([constant TOUCH_MIN_PX] px de lado) com o X vermelho em pixel art (`icon_close.png`, gerado por
## `tools/ui/make_pixel_ui.gd`). A fonte pixel art não tem o caractere "✕" (o botão aparecia vazio).
static func make_close_button() -> Button:
	var button: Button = make_button("")
	style_close_button(button)
	return button


## Põe o X vermelho num botão de fechar que já existe (os das cenas: Menu, Mapa, Inventário).
static func style_close_button(button: Button) -> void:
	button.text = ""
	button.icon = CLOSE_ICON
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_theme_constant_override("icon_max_width", 40)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.custom_minimum_size = Vector2(TOUCH_MIN_PX, TOUCH_MIN_PX)


## Texto de conteúdo (quebra linha se não couber).
static func make_label(text: String, color: Color = Color(1, 1, 1)) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", TEXT_FONT_PX)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## Filete dourado de 2 px de ponta a ponta (sob o título, entre seções).
static func make_divider() -> ColorRect:
	var line: ColorRect = ColorRect.new()
	line.color = DIVIDER_COLOR
	line.custom_minimum_size = Vector2(0.0, 2.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## Título de seção dentro do painel: texto dourado pequeno e o filete embaixo (ex.: "Equipado", "Membros").
## [method make_section] com o título pela chave [param key] ([I18n]): troca sozinho quando o idioma muda.
static func make_section_key(key: String, params: Dictionary = {}) -> VBoxContainer:
	var box: VBoxContainer = make_section(I18n.t(key, params))
	I18n.bind(box.get_child(0), key, params)
	return box


static func make_section(text: String) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var label: Label = make_label(text, TITLE_COLOR)
	label.add_theme_font_size_override("font_size", 24)
	box.add_child(label)
	box.add_child(make_divider())
	return box


## Prende [param control] (âncoras de tela inteira) numa **coluna no meio da tela** de no máximo [param max_width_px]
## de largura, menos [param side_margin_px] de cada lado; acompanha a janela quando ela muda de tamanho. Tela larga (PC,
## [CLI-15]; tablet deitado) não estica formulário e botões até as bordas: login/cadastro e escolha de personagem
## ([CLI-05], [CLI-09]). No celular em pé a tela tem 720 px de largura: fica igual a antes.
static func keep_center_column(control: Control, max_width_px: float, side_margin_px: float = 0.0) -> void:
	var viewport: Viewport = control.get_viewport()
	var fit: Callable = func() -> void:
		var width: float = minf(control.get_viewport_rect().size.x, max_width_px)
		control.anchor_left = 0.5
		control.anchor_right = 0.5
		control.offset_left = -width / 2.0 + side_margin_px
		control.offset_right = width / 2.0 - side_margin_px
	fit.call()
	viewport.size_changed.connect(fit)
	# A janela (viewport raiz) continua depois de trocar de cena: solta a ligação junto com a tela.
	control.tree_exiting.connect(func() -> void:
		if viewport.size_changed.is_connected(fit):
			viewport.size_changed.disconnect(fit), CONNECT_ONE_SHOT)


## Lista que rola na vertical (sem rolagem lateral), com a zona morta de toque ([constant SCROLL_DEADZONE_PX]) e a
## barra fina do tema. Os botões dentro dela usam `MOUSE_FILTER_PASS` para o arrasto chegar até aqui.
static func make_scroll() -> ScrollContainer:
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.scroll_deadzone = SCROLL_DEADZONE_PX
	return scroll


## Botão dentro de um HFlowContainer (filtros do Mercado, abas do chat): largura = texto + ícone + margens do estilo
## que o botão tem ao entrar na árvore (botão: 24 px de cada lado; aba já marcada, [method mark_tab]: só 6 px) +
## [param extra_px]. Sem isto o Godot não conta o texto com corte/"…" ligado (sobrava só o ícone) e, com o estilo de aba
## (6 px de margem), as letras encostavam na moldura. A largura é medida quando o botão entra na árvore (antes o tema
## não está resolvido); texto que muda depois não remede. Largura mínima já posta no botão continua valendo (aba "1"
## do Armazém: no mínimo o tamanho de toque).
static func fit_text_width(button: Button, extra_px: float = 0.0) -> void:
	button.clip_text = false
	button.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	button.ready.connect(func() -> void:
		button.custom_minimum_size.x = maxf(button.custom_minimum_size.x, button.get_minimum_size().x + extra_px),
		CONNECT_ONE_SHOT)


## Botão de **escolha de valor** numa linha (volume, Público/Amigos, Diário/Semanal/Global do Ranking, modo do Coliseu).
## Marcar o escolhido com [method mark_tab]. Fonte menor e pouco espaço nas laterais (variação `PixelTab`). Aba que
## troca o conteúdo da tela não é isto: é [PixelTabBar] (aba de pasta / sub-aba sublinhada, [CLI-07]).
static func make_tab(text: String) -> Button:
	var button: Button = make_button(text)
	button.theme_type_variation = &"PixelTab"
	button.add_theme_font_size_override("font_size", TAB_FONT_PX)
	button.custom_minimum_size = Vector2(0.0, TAB_HEIGHT_PX)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return button


## Aba escolhida = fundo de carta apertada com filete e texto dourados (variação `PixelTabOn` do tema); as outras
## ficam apagadas. Não mexe no texto (antes o "✓ " na frente fazia as abas mudarem de largura a cada troca).
static func mark_tab(button: Button, selected: bool) -> void:
	# Aba com ícone (chat, filtros do Mercado): variação com mais espaço nas laterais (PixelIconTab*), senão o ícone
	# encostava na borda da carta.
	if button.icon != null:
		button.theme_type_variation = &"PixelIconTabOn" if selected else &"PixelIconTab"
	else:
		button.theme_type_variation = &"PixelTabOn" if selected else &"PixelTab"
	button.modulate = Color(1, 1, 1) if selected else Color(1, 1, 1, 0.6)


## Estado vazio de uma lista: ícone pixel art apagado + frase centralizada (ex.: "Ninguém por perto").
## [param icon_name] = arquivo em `assets/ui/pixel/` sem ".png" (vazio = só o texto).
static func make_empty_state(text: String, icon_name: String = "") -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Ocupa a sobra do painel: o aviso fica no meio, não colado no título.
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if not icon_name.is_empty():
		var icon: TextureRect = TextureRect.new()
		icon.texture = load("res://assets/ui/pixel/%s.png" % icon_name) as Texture2D
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(0.0, 96.0)
		icon.modulate = Color(1, 1, 1, 0.35)
		box.add_child(icon)
	var label: Label = make_label(text, MUTED_COLOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return box


## Põe no [param button] o quadradinho verde (online) ou cinza (offline) como ícone à esquerda.
static func set_presence(button: Button, online: bool) -> void:
	var key: String = "presence@%s" % online
	if not _icon_cache.has(key):
		# 6×6 pixels do desenho (contorno escuro + miolo + brilho), ampliado 4× = 24 px.
		var image: Image = Image.create(6, 6, false, Image.FORMAT_RGBA8)
		image.fill(Color(0.08, 0.06, 0.05))
		var core: Color = PRESENCE_ON_COLOR if online else PRESENCE_OFF_COLOR
		image.fill_rect(Rect2i(1, 1, 4, 4), core)
		image.fill_rect(Rect2i(1, 1, 2, 1), core.lightened(0.45))
		image.resize(24, 24, Image.INTERPOLATE_NEAREST)
		_icon_cache[key] = ImageTexture.create_from_image(image)
	button.icon = _icon_cache[key]
