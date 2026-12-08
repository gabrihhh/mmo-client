class_name CursorSkin
extends Node
## Cursor do mouse do PC em pixel art ([CLI-15]): seta dourada e, enquanto um botão do mouse está apertado, a mesma seta
## em laranja (pedido do dono, 2026-12-08). Imagens geradas por `tools/ui/make_cursor.gd`.
##
## Criado pelo [GameBoot] na raiz da árvore (vale no login, na escolha de personagem e no jogo) só quando
## [method InputActions.is_desktop]. É cursor do sistema ([method Input.set_custom_mouse_cursor]): não atrasa com o FPS.
## Lê o mouse em [method _input] sem consumir nada (cliques continuam indo para a HUD e para o mundo).

## Seta normal e apertada (a ponta é o pixel 0,0).
const NORMAL_PATH: String = "res://assets/ui/pixel/cursor.png"
const PRESSED_PATH: String = "res://assets/ui/pixel/cursor_pressed.png"
## Altura (px) de tela em que a seta sai no tamanho do desenho; telas maiores ampliam por inteiro (1440p, 4K: 2×).
const BASE_SCREEN_HEIGHT: int = 1080
## Formatos do sistema que viram a seta (sem isso, em cima de botão/campo o Windows trocaria pela mãozinha/barra).
const SHAPES: Array[Input.CursorShape] = [Input.CURSOR_ARROW, Input.CURSOR_POINTING_HAND, Input.CURSOR_IBEAM]

var _normal: Image = null
var _pressed: Image = null
## Botões do mouse apertados agora (bits de [enum MouseButtonMask]).
var _held: int = 0


## No PC, cria o nó (uma vez só, mesmo se o [GameBoot] rodar de novo depois de uma atualização) na raiz de [param tree].
static func attach_if_desktop(tree: SceneTree) -> void:
	if not InputActions.is_desktop() or tree.root.has_node(^"CursorSkin"):
		return
	var node: CursorSkin = CursorSkin.new()
	node.name = "CursorSkin"
	tree.root.add_child.call_deferred(node)


func _ready() -> void:
	var zoom: int = maxi(1, roundi(float(DisplayServer.screen_get_size().y) / float(BASE_SCREEN_HEIGHT)))
	_normal = _load_scaled(NORMAL_PATH, zoom)
	_pressed = _load_scaled(PRESSED_PATH, zoom)
	_apply(false)


func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	var button: InputEventMouseButton = event as InputEventMouseButton
	# Só os botões de clicar (rodinha manda apertar/soltar no mesmo instante).
	if button.button_index != MOUSE_BUTTON_LEFT and button.button_index != MOUSE_BUTTON_RIGHT:
		return
	var was_held: bool = _held != 0
	var bit: int = 1 << (button.button_index - 1)
	_held = (_held | bit) if button.pressed else (_held & ~bit)
	if was_held != (_held != 0):
		_apply(_held != 0)


func _notification(what: int) -> void:
	# Soltou o botão fora da janela: o "soltar" não chega; volta ao normal quando o mouse sai/a janela perde o foco.
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held = 0
		_apply(false)


## Põe a seta apertada ([param pressed]) ou a normal em todos os [constant SHAPES].
func _apply(pressed: bool) -> void:
	var image: Image = _pressed if pressed else _normal
	if image == null:
		return
	for shape: Input.CursorShape in SHAPES:
		Input.set_custom_mouse_cursor(image, shape, Vector2.ZERO)


## Imagem de [param path] ampliada [param zoom]× sem filtro (pixels nítidos); null se não carregou.
func _load_scaled(path: String, zoom: int) -> Image:
	var texture: Texture2D = load(path) as Texture2D
	if texture == null:
		return null
	var image: Image = texture.get_image()
	if image.is_compressed():
		image.decompress()
	if zoom > 1:
		image.resize(image.get_width() * zoom, image.get_height() * zoom, Image.INTERPOLATE_NEAREST)
	return image
