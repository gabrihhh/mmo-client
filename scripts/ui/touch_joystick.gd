class_name TouchJoystick
extends Control
## Joystick virtual de toque **flutuante** (controle principal no Android/iOS).
## Não se chama VirtualJoystick porque o Godot 4.7 já tem uma classe nativa com esse nome.
##
## O Control é uma **caixa** (só a borda fraca aparece parada). Encostar o dedo em qualquer lugar dela cria o
## joystick ali: a base fica **parada no ponto do primeiro toque** e o botão segue o dedo até a borda da base
## (arrastar mais longe não move a base). Tirar o dedo = o joystick some. Ver mmo-docs [CLI-08].
##
## Leia [member output]: vetor de -1 a 1 em cada eixo (y negativo = para cima/frente).
## Desenhado via _draw, sem texturas. No PC fica invisível e desligado ([member accepts_touch], [CLI-15]: WASD anda);
## com `-- --touch` funciona com o mouse (input_devices/pointing/emulate_touch_from_mouse).
##
## MULTITOQUE: lê os toques em [method _input] e acompanha o próprio dedo pelo índice, em vez de
## usar o _gui_input (que trata um toque por vez). Assim dá para mover e usar cartas/ataque juntos
## ([TouchActionButton] faz igual).

## Raio da base, em pixels.
@export var base_radius: float = 90.0
## Raio do botão que o dedo arrasta, em pixels.
@export var knob_radius: float = 40.0
## Fração do raio ignorada no centro (evita drift).
@export_range(0.0, 0.9) var dead_zone: float = 0.15
@export var base_color: Color = Color(1.0, 1.0, 1.0, 0.15)
@export var knob_color: Color = Color(1.0, 1.0, 1.0, 0.5)
## Cor da borda da caixa (fraca: só mostra onde dá para encostar).
@export var box_border_color: Color = Color(1.0, 0.9, 0.75, 0.22)
## Cor do fundo da caixa (quase transparente).
@export var box_fill_color: Color = Color(0.1, 0.06, 0.03, 0.12)
## Espessura da borda da caixa, em pixels.
@export var box_border_width: int = 3
## Raio dos cantos da caixa, em pixels.
@export var box_corner_radius: int = 18

## false no PC ([CLI-15]): o joystick fica invisível e não pega o mouse (WASD anda), mas continua ocupando o lugar na
## linha de baixo (ataque e Menu não mudam de posição).
var accepts_touch: bool = true:
	set(value):
		accepts_touch = value
		_release()

## Direção atual do joystick, comprimento entre 0 e 1.
var output: Vector2 = Vector2.ZERO

## Índice do dedo que está controlando; -1 = nenhum (joystick escondido).
var _touch_index: int = -1
## Centro da base (ponto do primeiro toque), em coordenadas locais da caixa.
var _base_center: Vector2 = Vector2.ZERO
## Deslocamento do botão em relação ao centro da base, em pixels.
var _knob_offset: Vector2 = Vector2.ZERO
## Estilo da caixa (borda fraca), montado uma vez.
var _box_style: StyleBoxFlat = StyleBoxFlat.new()


func _ready() -> void:
	custom_minimum_size = custom_minimum_size.max(Vector2.ONE * base_radius * 2.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box_style.bg_color = box_fill_color
	_box_style.border_color = box_border_color
	_box_style.set_border_width_all(box_border_width)
	_box_style.set_corner_radius_all(box_corner_radius)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not accepts_touch:
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1 and get_global_rect().has_point(touch.position):
			_touch_index = touch.index
			_base_center = touch.position - global_position
			_update_knob(_base_center)
			get_viewport().set_input_as_handled()
		elif not touch.pressed and touch.index == _touch_index:
			_release()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_knob(drag.position - global_position)
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Solta o joystick se o app for para segundo plano ou o controle sumir.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_release()


func _draw() -> void:
	if not accepts_touch:
		return
	draw_style_box(_box_style, Rect2(Vector2.ZERO, size))
	if _touch_index == -1:
		return
	draw_circle(_base_center, base_radius, base_color)
	draw_circle(_base_center + _knob_offset, knob_radius, knob_color)


func _update_knob(local_position: Vector2) -> void:
	_knob_offset = (local_position - _base_center).limit_length(base_radius)
	var raw: Vector2 = _knob_offset / base_radius
	if raw.length() < dead_zone:
		output = Vector2.ZERO
	else:
		# Reescala para que a saída comece em 0 logo após a dead zone.
		output = raw.normalized() * inverse_lerp(dead_zone, 1.0, raw.length())
	queue_redraw()


## Solta o joystick (ex.: o menu abriu com o dedo nele).
func release() -> void:
	_release()


func _release() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	queue_redraw()
