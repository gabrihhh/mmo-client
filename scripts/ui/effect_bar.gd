class_name EffectBar
extends Control
## Barra de efeitos temporários ([CLI-08], 2026-12-13): quadradinhos da esquerda para a direita acima dos controles,
## um por escudo, redução de dano ("guard") e o "Em combate". Cada quadrado é o ícone da habilidade escurecido, com os
## segundos que faltam em branco no centro (sobre fundo preto translúcido) e borda branca de 1 px. Não pega toque.
##
## Ordem = a de chegada: quem já está na barra mantém o lugar, quem chega entra no fim e quem acaba sai (os de trás
## andam). Cheia a linha, sobe uma segunda fileira (e assim por diante). O tamanho vem da Configuração
## ([LocalSettings.effect_size], [method set_square_size]). Quem alimenta é a HUD ([method Hud.set_effects]).

## Espaço (px) entre quadrados (e entre fileiras).
const GAP: int = 1
## Chave do "Em combate" na barra (não vem de habilidade: usa as espadas cruzadas).
const COMBAT_KEY: String = "combat"
## Ícone pixel art do "Em combate" ([PixelMenuPanel.icon_texture]).
const COMBAT_ICON: String = "sword_crossed"
const _BORDER_COLOR: Color = Color(1, 1, 1, 1)
const _BACKDROP_COLOR: Color = Color(0, 0, 0, 0.45)
## Quanto o ícone é escurecido (1 = igual) para o número branco aparecer.
const _ICON_DARKEN: float = 0.55

var _square_px: int = LocalSettings.DEFAULT_EFFECT_SIZE
## Chaves na ordem em que apareceram → quadrado (Control) de cada uma.
var _order: Array[String] = []
var _squares: Dictionary[String, Control] = {}
## Último pedido (para refazer ao mudar o tamanho): lista de {key, ability, seconds}.
var _last: Array[Dictionary] = []
## Fileiras em uso na última montagem (0 = barra vazia).
var _rows: int = 0

## O número de fileiras mudou (a HUD sobe/desce o que fica acima da barra).
signal rows_changed


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Troca o lado do quadrado (px) e refaz tudo.
func set_square_size(px: int) -> void:
	px = clampi(px, 16, 96)
	if px == _square_px:
		return
	_square_px = px
	for key: String in _squares:
		_squares[key].queue_free()
	_squares.clear()
	set_effects(_last)


func square_size() -> int:
	return _square_px


## Fileiras em uso agora (0 = nenhum efeito).
func rows() -> int:
	return _rows


## Quantas chaves estão na barra agora (para teste).
func count() -> int:
	return _order.size()


## Chaves na ordem mostrada (para teste).
func keys() -> Array[String]:
	return _order.duplicate()


## Texto do quadrado [param key] ("" se não existe) (para teste).
func text_of(key: String) -> String:
	var square: Control = _squares.get(key)
	if square == null:
		return ""
	return (square.get_node("Seconds") as Label).text


## Mostra [param effects]: cada item { key: String único, ability: String (id do ícone; "" = espadas do combate),
## seconds: int }. Quem sumiu da lista sai; quem é novo entra no fim.
func set_effects(effects: Array[Dictionary]) -> void:
	_last = effects
	var present: Dictionary[String, Dictionary] = {}
	for effect: Dictionary in effects:
		present[String(effect.get("key", ""))] = effect
	var kept: Array[String] = []
	for key: String in _order:
		if present.has(key):
			kept.append(key)
		elif _squares.has(key):
			_squares[key].queue_free()
			_squares.erase(key)
	for effect: Dictionary in effects:
		var key: String = String(effect.get("key", ""))
		if not kept.has(key):
			kept.append(key)
	_order = kept
	for key: String in _order:
		var effect: Dictionary = present[key]
		var square: Control = _squares.get(key)
		if square == null:
			square = _make_square(String(effect.get("ability", "")))
			_squares[key] = square
			add_child(square)
		(square.get_node("Seconds") as Label).text = seconds_text(int(effect.get("seconds", 0)))
	_layout()


## Segundos como o jogador lê: "7", "45", "2m" (1 min ou mais).
static func seconds_text(seconds: int) -> String:
	if seconds >= 60:
		return "%dm" % (seconds / 60)
	return str(maxi(seconds, 0))


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


## Posiciona os quadrados: da esquerda para a direita; passou da largura, sobe uma fileira (a primeira fica embaixo).
func _layout() -> void:
	var step: int = _square_px + GAP
	var per_row: int = maxi(1, int((size.x + GAP) / step))
	for i: int in _order.size():
		var square: Control = _squares[_order[i]]
		var column: int = i % per_row
		var row: int = i / per_row
		square.position = Vector2(column * step, size.y - _square_px - row * step)
	var rows_now: int = ceili(float(_order.size()) / float(per_row))
	if rows_now != _rows:
		_rows = rows_now
		rows_changed.emit()


func _make_square(ability: String) -> Control:
	var square: Control = Control.new()
	square.custom_minimum_size = Vector2(_square_px, _square_px)
	square.size = Vector2(_square_px, _square_px)
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon: TextureRect = TextureRect.new()
	icon.name = "Icon"
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_SCALE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.texture = _icon_for(ability)
	icon.modulate = Color(_ICON_DARKEN, _ICON_DARKEN, _ICON_DARKEN, 1.0)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	square.add_child(icon)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = _BACKDROP_COLOR
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	square.add_child(backdrop)
	var label: Label = Label.new()
	label.name = "Seconds"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", maxi(12, int(_square_px * 0.5)))
	label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	square.add_child(label)
	var border: Panel = Panel.new()
	border.name = "Border"
	border.set_anchors_preset(Control.PRESET_FULL_RECT)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.set_border_width_all(1)
	style.border_color = _BORDER_COLOR
	border.add_theme_stylebox_override("panel", style)
	square.add_child(border)
	return square


## Ícone do quadrado: o da habilidade ([ItemIcons.ability]) reduzido; sem id = as espadas do "Em combate".
func _icon_for(ability: String) -> Texture2D:
	if ability.is_empty():
		return PixelMenuPanel.icon_texture(COMBAT_ICON, _square_px)
	return ItemIcons.ability(ability)
