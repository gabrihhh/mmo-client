class_name ZoneLoadingScreen
extends CanvasLayer
## Tela "Entrando no mundo…" por cima de tudo ao abrir uma zona ([CLI-05]): esconde o mundo enquanto ele monta
## (personagens em T-pose antes da primeira animação, monstros surgindo aos poucos, modelos de itens chegando, shaders
## compilando no primeiro desenho). A [Zone] chama [method update] a cada quadro com "está pronto?" e a tela some
## (esmaecendo) [constant SETTLE_FRAMES] quadros depois de ficar pronta — o tempo de as animações rodarem e as
## roupas assentarem. Nunca fica presa: some sozinha depois de [constant MAX_SECONDS].
##
## Também cobre na hora em que se toca num destino do portal ([MUN-06]), com [member title] "Atravessando o portal…":
## a [Zone] não chama [method update] nela, então fica até a cena trocar (ou [method finish] se o portal recusar).
##
## O mundo continua desenhando por trás (a câmera não para): é isso que compila os shaders enquanto a tela cobre.

## Quadros a esperar depois de tudo pronto (animações aplicadas, itens vestidos, shaders compilados).
const SETTLE_FRAMES: int = 20
## Tempo mínimo na tela (s): evita um "piscar" quando tudo já está pronto na hora.
const MIN_SECONDS: float = 0.6
## Tempo máximo (s): some mesmo se algo não ficou pronto (rede lenta, NPC que não chega).
const MAX_SECONDS: float = 20.0
## Duração do esmaecer (s).
const FADE_SECONDS: float = 0.3
## Por cima da HUD e de tudo.
const LAYER: int = 100
## Fundo (o mesmo escuro das telas de login/escolha).
const BACKGROUND: Color = Color8(20, 16, 14)

## Texto em cima do carregamento (mudar antes de pôr na árvore).
var title: String = I18n.t("zone.entering_world")

var _root: Control = null
var _elapsed: float = 0.0
var _ready_frames: int = 0
var _finished: bool = false


func _ready() -> void:
	layer = LAYER
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Segura os toques: nada do jogo por baixo responde enquanto carrega.
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var background: ColorRect = ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(background)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 28)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(column)
	var title_label: Label = Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", PixelMenuPanel.TITLE_FONT_PX)
	title_label.add_theme_color_override("font_color", PixelMenuPanel.TITLE_COLOR)
	column.add_child(title_label)
	var loader: PixelLoader = PixelLoader.new()
	loader.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(loader)


## Chamado pela zona a cada quadro. [param world_ready]: personagem, monstros à vista e modelos prontos.
func update(world_ready: bool, delta: float) -> void:
	if _finished:
		return
	_elapsed += delta
	_ready_frames = _ready_frames + 1 if world_ready else 0
	if (_ready_frames >= SETTLE_FRAMES and _elapsed >= MIN_SECONDS) or _elapsed >= MAX_SECONDS:
		finish()


## Esmaece e sai.
func finish() -> void:
	if _finished:
		return
	_finished = true
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween: Tween = _root.create_tween()
	tween.tween_property(_root, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(queue_free)


## true enquanto cobre a tela (antes de começar a esmaecer).
func is_covering() -> bool:
	return not _finished
