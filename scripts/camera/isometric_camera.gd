class_name IsometricCamera
extends Camera3D
## Câmera isométrica que segue um alvo (estilo Albion). Ver mmo-docs [CLI-02].
##
## Fica como filha do jogador na cena, mas usa top_level para não herdar a
## rotação dele: só a posição acompanha o alvo. Tremor de tela ([JOGO-30], [ScreenShake]) entra por cima do
## acompanhamento, sem nunca mexer no ponto seguido.
##
## **Girar com o dedo** ([CLI-02]): arrastar na horizontal num lugar da tela SEM botão (toque que nenhum controle
## pegou: chega em [method _unhandled_input]) gira a câmera em volta do personagem. O giro do jogador
## ([member turn_degrees]) é estático: vale para a câmera da próxima zona também (portal, reconexão).
##
## **PC** ([CLI-15]): gira com o botão direito do mouse arrastado; a tela deitada mostra mais dos lados (mesma altura
## de chão no ponto focado, até 16:9), com lente mais fechada e câmera mais longe para não esticar as bordas.

enum ProjectionMode { PERSPECTIVE, ORTHOGRAPHIC }

## Giro (graus) de um arrasto da largura inteira da tela. Arrastar para a direita vira a vista para a direita.
const DRAG_TURN_DEGREES_PER_SCREEN: float = 180.0
## No PC ([CLI-15]): a tela deitada mostra mais dos lados até esta proporção (16:9); mais larga corta em
## cima/embaixo.
const DESKTOP_WIDEST_ASPECT: float = 16.0 / 9.0
## No PC: abertura vertical (graus) da lente, com a câmera mais longe ([method _lens_tan]).
const DESKTOP_VERTICAL_FOV: float = 50.0
## No PC: giro (graus) por pixel arrastado com o botão direito (a tela de 1280 px de altura tem ~2275 px de largura
## em 16:9; igual ao dedo no celular, 180° por largura da coluna da HUD de 720 px).
const MOUSE_TURN_DEGREES_PER_PX: float = 180.0 / 720.0

## Nó seguido. Vazio = usa o nó pai.
@export var target: Node3D
## Inclinação (eixo X), em graus. Mais negativo = mais de cima (-90 = olhando reto para baixo).
@export var pitch_degrees: float = -55.0
## Giro padrão (eixo Y), em graus. O jogador soma [member turn_degrees] arrastando o dedo; o movimento é relativo
## ao giro total ([method get_yaw_radians]).
@export var yaw_degrees: float = 45.0
@export var projection_mode: ProjectionMode = ProjectionMode.PERSPECTIVE
## Campo de visão HORIZONTAL (graus) na tela de referência ([member reference_aspect]), em perspectiva.
@export_range(35.0, 60.0) var perspective_fov: float = 45.0
## Largura da área visível (m) na tela de referência, quando ortográfica.
@export_range(14.0, 30.0) var orthographic_size: float = 22.0
## Proporção (largura ÷ altura) da tela de referência: 9:16 em retrato. A área visível de QUALQUER
## aparelho cabe dentro da área desta tela: ninguém enxerga mais do que ela (justiça no PvP). Tela mais
## comprida corta os lados; mais larga corta em cima/embaixo. Ver mmo-docs [CLI-02].
@export var reference_aspect: float = 9.0 / 16.0
## Distância da câmera até o ponto focado, em metros.
@export var distance: float = 12.0
## Altura do ponto focado acima da origem do alvo (meio do personagem de 1.8 m).
@export var focus_height: float = 0.9
## Suavidade do acompanhamento. 0 = colado no alvo.
@export var follow_smoothing: float = 10.0
## Altura na tela (0 = topo, 1 = base) onde o ponto focado aparece. 0.5 = centro da tela. A zona põe aqui
## o meio do espaço livre entre as molduras da HUD ([method Hud.play_area_center_ratio]), para o boneco não
## ficar colado nos controles. Só desloca a imagem, como uma lente descentralizada (projeção "frustum" com
## [member Camera3D.frustum_offset]): a câmera não sai do lugar, então o ÂNGULO de visão não muda, e o tamanho
## da área visível também não (justiça no PvP, [CLI-02]).
@export_range(0.0, 1.0) var screen_focus_y: float = 0.5:
	set(value):
		screen_focus_y = value
		if is_inside_tree():
			apply_settings()


## Tremor de tela ([JOGO-30]): o combate soma trauma com [method add_trauma].
var shake: ScreenShake = ScreenShake.new()
## Posição suavizada SEM o tremor (o acompanhamento parte daqui, então tremor e seguir não brigam).
var _follow_position: Vector3 = Vector3.ZERO
## Giro somado a [member yaw_degrees] pelo jogador arrastando o dedo (graus, -180..180). Estático: sobrevive
## à troca de zona (a câmera é recriada). O mapa do Menu ([ZoneMap]) gira junto.
static var turn_degrees: float = 0.0
## Índice do dedo que está girando a câmera; -1 = nenhum.
var _turn_touch_index: int = -1
## PC: o botão direito do mouse está girando a câmera.
var _mouse_turning: bool = false


func _ready() -> void:
	top_level = true
	if target == null:
		target = get_parent() as Node3D
	apply_settings()
	snap_to_target()
	get_viewport().size_changed.connect(apply_settings)


## Aplica rotação e projeção a partir dos @export e do formato da tela (chamado também quando a
## janela muda de tamanho).
func apply_settings() -> void:
	rotation_degrees = Vector3(pitch_degrees, _total_yaw_degrees(), 0.0)
	_apply_shake_rotation()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var aspect: float = screen.x / screen.y if screen.y > 0.0 else reference_aspect
	# Mais estreita que a mais larga aceita: trava a ALTURA da referência (no celular comprido corta os lados; no PC
	# deitado mostra mais dos lados). Mais larga: trava a LARGURA da mais larga aceita (corta em cima/embaixo).
	var widest: float = _widest_aspect()
	var lock_height: bool = aspect < widest
	keep_aspect = Camera3D.KEEP_HEIGHT if lock_height else Camera3D.KEEP_WIDTH
	# Abertura vertical da referência: tan(v/2) = tan(h/2) / proporção. No PC, mais fechada ([method _lens_tan]).
	var vertical_tan: float = _lens_tan()
	match projection_mode:
		ProjectionMode.PERSPECTIVE:
			# Abertura (graus) no eixo travado: com altura travada, a vertical da referência; com largura travada, a
			# horizontal da mais larga aceita (no celular = [member perspective_fov]).
			var locked_fov: float = rad_to_deg(2.0 * atan(vertical_tan if lock_height else vertical_tan * widest))
			fov = locked_fov
			# Frustum = perspectiva com o centro deslocado. Medidas no plano "near".
			var half_tan: float = tan(deg_to_rad(locked_fov) / 2.0)
			var half_height_tan: float = half_tan if lock_height else half_tan / aspect
			projection = Camera3D.PROJECTION_FRUSTUM
			size = 2.0 * near * half_tan
			frustum_offset = Vector2(0.0, -(1.0 - 2.0 * screen_focus_y) * near * half_height_tan)
			v_offset = 0.0
		ProjectionMode.ORTHOGRAPHIC:
			projection = Camera3D.PROJECTION_ORTHOGONAL
			size = orthographic_size / reference_aspect * (1.0 if lock_height else widest)
			# Ortográfica não tem ângulo de perspectiva: deslocar a câmera no próprio "para cima" basta.
			var half_height: float = size / 2.0 if lock_height else size / 2.0 / aspect
			v_offset = -(1.0 - 2.0 * screen_focus_y) * half_height


## Proporção mais larga cuja área visível cresce para os lados: no celular é a própria referência (ninguém vê mais
## que ela); no PC ([CLI-15]) a tela deitada mostra mais dos lados com a mesma altura, até
## [constant DESKTOP_WIDEST_ASPECT] (monitor ultrawide corta em cima/embaixo, para não ver longe demais no PvP).
func _widest_aspect() -> float:
	return DESKTOP_WIDEST_ASPECT if InputActions.is_desktop() else reference_aspect


## tan(metade da abertura vertical) da lente. Celular: a da referência (72,7°). PC ([CLI-15]): mais fechada
## ([constant DESKTOP_VERTICAL_FOV]) — aberta assim, a tela deitada passaria de 100° na horizontal e esticaria as
## bordas; a câmera recua na mesma proporção ([method _camera_distance]), então a altura do chão visível no ponto
## focado continua a mesma do celular.
func _lens_tan() -> float:
	var reference_tan: float = tan(deg_to_rad(perspective_fov) / 2.0) / reference_aspect
	if InputActions.is_desktop() and projection_mode == ProjectionMode.PERSPECTIVE:
		return minf(reference_tan, tan(deg_to_rad(DESKTOP_VERTICAL_FOV) / 2.0))
	return reference_tan


## Distância (m) da câmera ao ponto focado: [member distance], mais longe no PC na proporção da lente mais fechada.
func _camera_distance() -> float:
	var reference_tan: float = tan(deg_to_rad(perspective_fov) / 2.0) / reference_aspect
	return distance * reference_tan / _lens_tan()


## Posiciona a câmera no alvo sem suavização (ex.: após teleporte/spawn).
func snap_to_target() -> void:
	if target != null:
		_follow_position = _desired_position()
		global_position = _follow_position


## Tremor de tela ([ScreenShake]): soma [param amount] (0..1) de trauma. Força do jogador já aplicada.
func add_trauma(amount: float) -> void:
	# Lida a cada golpe (fica em memória): mudou na Configuração, vale no próximo golpe.
	shake.strength = LocalSettings.shake_strength()
	if shake.strength > 0.0:
		shake.add_trauma(amount)


## Giro da câmera em radianos; usado para converter input de tela em direção no mundo.
func get_yaw_radians() -> float:
	return deg_to_rad(_total_yaw_degrees())


## Giro que o jogador somou à câmera (rad); usado pelo mapa do Menu para girar igual.
static func turn_radians() -> float:
	return deg_to_rad(turn_degrees)


## Soma [param degrees] ao giro da câmera em volta do ponto focado (positivo = vista vira para a esquerda).
func turn_by(degrees: float) -> void:
	if is_zero_approx(degrees):
		return
	var before: Vector3 = _desired_position() if target != null else Vector3.ZERO
	turn_degrees = wrapf(turn_degrees + degrees, -180.0, 180.0)
	if target != null:
		# Gira o ponto suavizado junto: senão a suavização cortaria caminho por dentro do círculo e o
		# personagem sairia do lugar na tela durante o giro.
		_follow_position += _desired_position() - before
	_apply_shake_rotation()


## Arrasto horizontal fora dos botões gira a câmera. Só chegam aqui toques que nenhum controle pegou: o
## joystick e as cartas consomem os seus em _input, e botões/painéis (MOUSE_FILTER_STOP) no _gui_input.
## No PC ([CLI-15]) só o botão direito do mouse arrastado gira (o clique esquerdo é o ataque, e o toque emulado pelo
## mouse é ignorado aqui).
func _unhandled_input(event: InputEvent) -> void:
	if InputActions.is_desktop():
		_desktop_turn_input(event)
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed and _turn_touch_index == -1:
			_turn_touch_index = touch.index
		elif not touch.pressed and touch.index == _turn_touch_index:
			_turn_touch_index = -1
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if drag.index != _turn_touch_index:
			return
		var width: float = get_viewport().get_visible_rect().size.x
		if width > 0.0:
			turn_by(-drag.relative.x / width * DRAG_TURN_DEGREES_PER_SCREEN)
		get_viewport().set_input_as_handled()


## Botão direito apertado fora da HUD começa a girar; mover o mouse com ele apertado gira; soltar para.
func _desktop_turn_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_turning = button.pressed
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _mouse_turning:
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			_mouse_turning = false
			return
		turn_by(-(event as InputEventMouseMotion).relative.x * MOUSE_TURN_DEGREES_PER_PX)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# App em segundo plano: o dedo pode soltar sem o evento chegar.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_turn_touch_index = -1
		_mouse_turning = false


## Giro total em Y (graus): o padrão da cena + o que o jogador girou.
func _total_yaw_degrees() -> float:
	return yaw_degrees + turn_degrees


func _process(delta: float) -> void:
	if target == null:
		return
	var desired: Vector3 = _desired_position()
	if follow_smoothing <= 0.0:
		_follow_position = desired
	else:
		_follow_position = _follow_position.lerp(desired, 1.0 - exp(-follow_smoothing * delta))
	var was_resting: bool = shake.is_resting()
	shake.step(delta)
	var basis_now: Basis = global_transform.basis
	global_position = _follow_position + basis_now.x * shake.offset.x + basis_now.y * shake.offset.y
	if not (was_resting and shake.is_resting()):
		_apply_shake_rotation()


## Giro do tremor no próprio eixo da câmera (zero em repouso).
func _apply_shake_rotation() -> void:
	rotation = Vector3(deg_to_rad(pitch_degrees), deg_to_rad(_total_yaw_degrees()), shake.roll)


func _desired_position() -> Vector3:
	var focus: Vector3 = target.global_position + Vector3.UP * focus_height
	# Direção "para trás" da câmera SEM o giro do tremor (o ponto seguido não pode tremer).
	var back: Vector3 = Basis.from_euler(Vector3(deg_to_rad(pitch_degrees), deg_to_rad(_total_yaw_degrees()), 0.0)).z
	return focus + back * _camera_distance()
