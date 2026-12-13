class_name PixelTabBar
extends VBoxContainer
## Linha de abas de verdade ([CLI-07]): troca o conteúdo da tela, diferente de um botão de escolha.
##
## Dois níveis, para quem olha saber onde está:
## - **[constant Level].MAIN** (abas da tela: Configuração Vídeo/Áudio/Jogo/Controles, Ranking Monstros/PvP/Guilda/
##   Coliseu, Loja, Ferreiro, Mercado, Armazém): **aba de pasta** pixel art (`tab_on`/`tab_off`/`tab_hover`, de
##   `tools/ui/make_pixel_ui.gd`). Embaixo da linha há um filete dourado (as mesmas faixas do topo da moldura); a aba
##   escolhida é mais alta, tem o fundo do painel e **não tem o filete embaixo dela**: parece sair do conteúdo. As
##   outras ficam mais baixas, escuras e com o texto apagado.
## - **[constant Level].SUB** (sub-abas dentro de uma aba: Guilda → Monstros/PvP, Coliseu → 1x1/2x2/3x3, Loja → Visual/
##   VIP/..., Ferreiro → Loja → Comprar/Vender): **só texto sublinhado**, sem caixa; a escolhida em dourado com o
##   traço grosso. Fica claramente "abaixo" da aba de pasta.
##
## Botões de **escolha de valor** (volume, Público/Amigos, Diário/Semanal/Global, modo do Coliseu, filtros do Mercado)
## não são abas: continuam com [method PixelMenuPanel.make_tab] / [method PixelMenuPanel.mark_tab] (carta acesa).
##
## Uso: `var bar := PixelTabBar.new()`, [method add_tab] para cada aba, ligar [signal tab_selected] e chamar
## [method select] com a aba inicial (o [method select] não emite o sinal; o toque emite).

## O jogador tocou na aba [param id] (ela já fica acesa antes do sinal).
signal tab_selected(id: String)

## Nível da linha de abas (ver o topo do arquivo).
enum Level { MAIN, SUB }

## Altura das abas (px): o mínimo de toque ([constant PixelMenuPanel.TOUCH_MIN_PX]).
const TAB_HEIGHT_PX: float = PixelMenuPanel.TOUCH_MIN_PX
## Fonte das abas (px).
const TAB_FONT_PX: int = PixelMenuPanel.TAB_FONT_PX
## Tamanho de um pixel do desenho na tela (px): as abas saem do `make_pixel_ui` ampliadas 3×.
const PIXEL_PX: float = 3.0
## Faixas do filete embaixo das abas de pasta, de cima para baixo (contorno, dourado claro, dourado médio, contorno):
## as mesmas cores de `tab_on.png` e do topo do `panel.png` ([code]make_pixel_ui.gd[/code] PALETTE k/g/G).
const LINE_COLORS: Array[Color] = [
	Color8(24, 16, 12), Color8(246, 196, 82), Color(0.8, 0.6, 0.227), Color8(24, 16, 12),
]
## Fundo do painel (`panel.png`) = fundo da aba escolhida: pintado embaixo dela para a aba "abrir" no conteúdo.
const FILL_COLOR: Color = Color8(34, 24, 18)
## Texto da aba escolhida (dourado do título) e das apagadas.
const ON_TEXT_COLOR: Color = PixelMenuPanel.TITLE_COLOR
const OFF_TEXT_COLOR: Color = Color(0.86, 0.8, 0.7, 0.75)
## Traço da sub-aba escolhida / das apagadas (px e cor).
const SUB_ON_LINE_PX: int = 6
const SUB_OFF_LINE_PX: int = 3
const SUB_ON_LINE_COLOR: Color = Color8(246, 196, 82)
const SUB_OFF_LINE_COLOR: Color = Color(0.67, 0.43, 0.13, 0.55)

## Aba escolhida agora ("" = nenhuma).
var selected: String = ""
## Linha dos botões: quem usa pode pôr um controle a mais no fim (ex.: "+ Aba" do Armazém).
var row: HBoxContainer = null

var _level: Level = Level.MAIN
var _buttons: Dictionary[String, Button] = {}
var _line: Control = null

## Estilos montados uma vez (chave "nível|estado").
static var _styles: Dictionary[String, StyleBox] = {}


func _init(level: Level = Level.MAIN) -> void:
	_level = level
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 0)
	row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6 if level == Level.MAIN else 0)
	# Abas de pasta alinhadas embaixo: a escolhida "sobe" (o topo das apagadas é transparente).
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(row)
	if level == Level.MAIN:
		_line = Control.new()
		_line.custom_minimum_size = Vector2(0.0, PIXEL_PX * LINE_COLORS.size())
		_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_line.draw.connect(_draw_line)
		add_child(_line)
		# Aba que muda de largura/posição (texto novo, tela girou): redesenha a abertura embaixo dela.
		row.sort_children.connect(_line.queue_redraw)


## Cria a aba [param id] com o texto [param text] (e o ícone pixel art [param icon_name] de [code]assets/ui/pixel/[/code],
## vazio = sem ícone). Divide a largura com as outras (cada uma no mínimo do tamanho do texto).
func add_tab(id: String, text: String, icon_name: String = "") -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = false
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.custom_minimum_size = Vector2(0.0, TAB_HEIGHT_PX)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", TAB_FONT_PX)
	# Cada aba tem pelo menos a largura do seu texto ("Conveniência" ao lado de "VIP") e a sobra é dividida igual: com
	# larguras iguais, as palavras longas viravam "Conven…".
	PixelMenuPanel.fit_text_width(button)
	# Dentro de listas que rolam (Coliseu, Configuração): o arrasto passa para a rolagem.
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	if not icon_name.is_empty():
		PixelMenuPanel.set_icon(button, icon_name, 32)
	button.pressed.connect(_on_pressed.bind(id))
	row.add_child(button)
	_buttons[id] = button
	_apply(button, false)
	return button


## Botão da aba [param id] (null se não existe).
func get_tab(id: String) -> Button:
	return _buttons.get(id, null)


## Ids das abas, na ordem.
func tab_ids() -> Array[String]:
	var ids: Array[String] = []
	ids.assign(_buttons.keys())
	return ids


## Acende a aba [param id] e apaga as outras (não emite [signal tab_selected]).
func select(id: String) -> void:
	selected = id
	for key: String in _buttons:
		_apply(_buttons[key], key == id)
	if _line != null:
		_line.queue_redraw()


## Mostra/esconde a aba [param id] (ex.: aba sem nada dentro).
func set_tab_visible(id: String, shown: bool) -> void:
	if _buttons.has(id):
		_buttons[id].visible = shown
		if _line != null:
			_line.queue_redraw()


## Apaga todas as abas (Armazém refaz a linha quando compra uma aba nova).
func clear_tabs() -> void:
	for key: String in _buttons:
		var button: Button = _buttons[key]
		row.remove_child(button)
		button.queue_free()
	_buttons.clear()
	selected = ""


func _on_pressed(id: String) -> void:
	SoundPlayer.play("ui_tab")
	select(id)
	tab_selected.emit(id)


## Estilos e cor do texto de [param button] conforme o nível e se está escolhida.
func _apply(button: Button, on: bool) -> void:
	var state: String = "on" if on else "off"
	for style_name: String in ["normal", "disabled"]:
		button.add_theme_stylebox_override(style_name, _style(state))
	button.add_theme_stylebox_override("hover", _style("on" if on else "hover"))
	button.add_theme_stylebox_override("pressed", _style("on"))
	button.add_theme_stylebox_override("hover_pressed", _style("on"))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var color: Color = ON_TEXT_COLOR if on else OFF_TEXT_COLOR
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_disabled_color", color)
	# Mouse em cima de uma apagada (PC): o texto clareia.
	button.add_theme_color_override("font_hover_color", ON_TEXT_COLOR if on else Color(1, 0.95, 0.85))
	button.add_theme_color_override("font_pressed_color", ON_TEXT_COLOR)
	button.add_theme_color_override("font_hover_pressed_color", ON_TEXT_COLOR)
	button.add_theme_color_override("icon_normal_color", Color(1, 1, 1) if on else Color(1, 1, 1, 0.6))


## Estilo [param state] ("on", "off", "hover") do nível desta linha (montado uma vez e guardado).
func _style(state: String) -> StyleBox:
	var key: String = "%d|%s" % [_level, state]
	if _styles.has(key):
		return _styles[key]
	var style: StyleBox = null
	if _level == Level.MAIN:
		var texture_box: StyleBoxTexture = StyleBoxTexture.new()
		texture_box.texture = load("res://assets/ui/pixel/tab_%s.png" % state) as Texture2D
		texture_box.texture_margin_left = 4.0 * PIXEL_PX
		texture_box.texture_margin_right = 4.0 * PIXEL_PX
		# Escolhida: borda só em cima; apagada: 2 pixels transparentes + 3 de borda.
		texture_box.texture_margin_top = (4.0 if state == "on" else 6.0) * PIXEL_PX
		texture_box.texture_margin_bottom = 0.0
		texture_box.content_margin_left = 10.0
		texture_box.content_margin_right = 10.0
		texture_box.content_margin_top = 14.0 if state == "on" else 20.0
		texture_box.content_margin_bottom = 6.0
		style = texture_box
	else:
		var flat: StyleBoxFlat = StyleBoxFlat.new()
		flat.bg_color = Color(1, 1, 1, 0.06) if state == "hover" else Color(0, 0, 0, 0)
		flat.border_width_bottom = SUB_ON_LINE_PX if state == "on" else SUB_OFF_LINE_PX
		flat.border_color = SUB_ON_LINE_COLOR if state == "on" else SUB_OFF_LINE_COLOR
		flat.content_margin_left = 8.0
		flat.content_margin_right = 8.0
		flat.content_margin_top = 8.0
		flat.content_margin_bottom = 8.0 + float(SUB_ON_LINE_PX - flat.border_width_bottom)
		style = flat
	_styles[key] = style
	return style


## Filete dourado embaixo das abas de pasta, aberto embaixo da escolhida: nas bordas dela as faixas fazem a curva
## (faixa = a mais funda entre a linha e a coluna da borda), e o meio recebe o fundo do painel.
func _draw_line() -> void:
	var width: float = _line.size.x
	var px: float = PIXEL_PX
	var bands: int = LINE_COLORS.size()
	for i: int in range(bands):
		_line.draw_rect(Rect2(0.0, i * px, width, px), LINE_COLORS[i])
	var button: Button = get_tab(selected)
	if button == null or not button.visible:
		return
	var left: float = button.position.x
	var right: float = button.position.x + button.size.x
	_line.draw_rect(Rect2(left + bands * px, 0.0, maxf(0.0, button.size.x - 2.0 * bands * px), bands * px), FILL_COLOR)
	for i: int in range(bands):
		for j: int in range(bands):
			var color: Color = LINE_COLORS[maxi(i, j)]
			_line.draw_rect(Rect2(left + j * px, i * px, px, px), color)
			_line.draw_rect(Rect2(right - (j + 1) * px, i * px, px, px), color)
