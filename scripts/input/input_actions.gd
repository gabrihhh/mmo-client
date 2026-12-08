class_name InputActions
extends RefCounted
## Nomes das ações de input, registro do teclado e qual jeito de controlar vale neste aparelho.
##
## Celular/tablet: toque ([TouchJoystick], cartas por toque). PC (Windows, Linux, Mac; [CLI-15]): mouse e teclado
## ([DesktopControls], teclas trocáveis em [KeyBindings]). Para testar o toque no PC: `-- --touch`.

const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
const MOVE_FORWARD: StringName = &"move_forward"
const MOVE_BACK: StringName = &"move_back"
## Argumento de desenvolvimento: no PC, usa os controles de toque (joystick com o mouse) em vez do mouse e teclado.
const TOUCH_ARG: String = "--touch"


## Registra as teclas de todas as ações ([KeyBindings.apply]). Pode ser chamado várias vezes.
static func register_defaults() -> void:
	KeyBindings.apply()


## true no PC (Windows, Linux, Mac) sem `-- --touch`: HUD centralizada sem joystick, mira no mouse, cartas no
## teclado e câmera no botão direito ([CLI-15]).
static func is_desktop() -> bool:
	return OS.has_feature("pc") and not OS.get_cmdline_user_args().has(TOUCH_ARG)


## Vetor de movimento do teclado: x = direita, y = trás (forward é y negativo). Zero enquanto um campo de texto
## (chat, busca do Mercado, nome da guilda...) está em foco: digitar "w" não anda.
static func get_keyboard_vector() -> Vector2:
	if is_typing():
		return Vector2.ZERO
	return Input.get_vector(MOVE_LEFT, MOVE_RIGHT, MOVE_FORWARD, MOVE_BACK)


## true se o foco do teclado está num campo de texto ([LineEdit]/[TextEdit]).
static func is_typing() -> bool:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return false
	var focus: Control = tree.root.gui_get_focus_owner()
	return focus is LineEdit or focus is TextEdit
