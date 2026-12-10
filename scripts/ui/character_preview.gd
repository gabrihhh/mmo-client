class_name CharacterPreview
extends SubViewportContainer
## Personagem em 3D numa caixa da interface ([JOGO-27], [JOGO-37]): o detalhe da Loja premium (o próprio jogador
## **vestindo** o item à venda) e o Guarda-roupa do Inventário. Mostra um [PlayerState] (corpo, look e visual cosmético)
## com o mesmo modelo do jogo ([CharacterModel]: skins, aura e rastro). Gira devagar sozinho; arrastar gira na mão.
##
## O 3D vai num [SubViewport] com mundo próprio e fundo transparente, e só desenha enquanto está na tela
## ([constant SubViewport.UPDATE_WHEN_VISIBLE]). Como o [PaperDoll] do Inventário, mas sem os quadros dos slots.

## Câmera: altura, distância e para onde olha (m) e campo de visão vertical (graus). O personagem tem ~1,8 m.
const CAMERA_HEIGHT: float = 1.0
const CAMERA_DISTANCE: float = 4.2
const CAMERA_LOOK_HEIGHT: float = 0.9
const CAMERA_FOV: float = 32.0
## Giro inicial (graus; 0 = de frente), giro por px arrastado (graus) e giro sozinho (graus/s).
const START_TURN_DEGREES: float = -18.0
const TURN_DEGREES_PER_PX: float = 0.6
const AUTO_TURN_DEGREES_PER_S: float = 18.0

var _viewport: SubViewport = null
var _turntable: Node3D = null
var _model: CharacterModel = null
var _model_body: String = ""
var _state: PlayerState = null
var _turn_degrees: float = START_TURN_DEGREES
var _dragging: bool = false


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.85, 0.82, 0.78)
	environment.ambient_light_energy = 0.55
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, 30.0, 0.0)
	key.light_energy = 1.15
	_viewport.add_child(key)
	var rim: DirectionalLight3D = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20.0, 200.0, 0.0)
	rim.light_color = Color(0.7, 0.8, 1.0)
	rim.light_energy = 0.6
	_viewport.add_child(rim)
	var camera: Camera3D = Camera3D.new()
	camera.fov = CAMERA_FOV
	_viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, CAMERA_HEIGHT, CAMERA_DISTANCE), Vector3(0.0, CAMERA_LOOK_HEIGHT, 0.0))
	_turntable = Node3D.new()
	_turntable.rotation_degrees.y = _turn_degrees
	_viewport.add_child(_turntable)
	gui_input.connect(_on_input)


## Mostra [param state] (corpo, o que veste e o visual cosmético). Troca o modelo se o corpo mudou.
func show_state(state: PlayerState) -> void:
	_state = state
	if state == null:
		return
	var body: String = state.body if not state.body.is_empty() else Protocol.BODY_MALE
	if _model == null or _model_body != body:
		if _model != null:
			_model.queue_free()
		_model = CharacterBodies.instantiate(body)
		_model_body = body
		if _model != null:
			_turntable.add_child(_model)
	if _model != null:
		_model.bind_look(state)


## O estado mostrado agora (null = nenhum).
func state() -> PlayerState:
	return _state


func _process(delta: float) -> void:
	if _dragging or not is_visible_in_tree():
		return
	_turn_degrees += AUTO_TURN_DEGREES_PER_S * delta
	_turntable.rotation_degrees.y = _turn_degrees


## Arrastar gira o personagem (o toque chega como mouse emulado).
func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_turn_degrees += (event as InputEventMouseMotion).relative.x * TURN_DEGREES_PER_PX
		_turntable.rotation_degrees.y = _turn_degrees
		accept_event()


## Cópia de [param source] para provar roupa sem mexer no jogador: mesmo corpo e look, visual cosmético
## [param cosmetics] e, se [param look_override] não for vazio, essas peças no lugar das do jogador.
static func try_on(source: PlayerState, look_override: Dictionary[String, String], cosmetics: Dictionary) -> PlayerState:
	var copy: PlayerState = PlayerState.new()
	copy.id = "preview"
	if source != null:
		copy.name = source.name
		copy.body = source.body
		copy.has_body = source.has_body
	var look: Dictionary = {}
	if source != null:
		for slot: String in source.look:
			look[slot] = source.look[slot]
	for slot: String in look_override:
		look[slot] = look_override[slot]
	var levels: Dictionary = {}
	if source != null:
		for slot: String in source.look_levels:
			levels[slot] = source.look_levels[slot]
	copy.set_look(look, levels, cosmetics)
	return copy
