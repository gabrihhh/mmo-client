class_name WorldMap3D
extends Control
## Mapa Global em 3D ([CLI-11]): os 9 mapas da grade 3x3 ([constant ZoneCatalog.WORLD_GRID]) como maquetes pequenas e
## leves, lado a lado, com **só** o nome de cada mapa em cima dele e **uma seta** onde o jogador está. Aberto pelo botão
## do atlas no canto do [ZoneMap] (Menu → Mapa, tecla M).
##
## Leve de propósito: cada maquete é só UM quadrado plano com o mapa 2D visto de cima (`<zona>_map.png`, a imagem que o
## jogo já carrega), sem relevo, cenário, monstros nem sombras. Montadas na primeira vez que o mapa abre (uma vez só) e a 3D
## só desenha com ele visível.
##
## Mexer: **um dedo** (ou arrastar com o mouse) gira em volta e inclina; **pinça** (ou roda do mouse) aproxima e afasta;
## o botão **Redefinir** volta à vista inicial. Norte (−Z) para cima no início, como o mapa 2D.

## Distância (m) entre os centros de dois mapas vizinhos na maquete: o maior mapa tem 190 m, sobra uma rua entre eles.
const CELL_SPACING: float = 215.0
## Lado (m) de cada maquete: todas do mesmo tamanho; o lobby (80 m) é ampliado até aqui (só visual), os mapas (190 m) ficam como são.
const MODEL_SIDE: float = 190.0
## Altura (m) da seta acima do chão e tamanho dela (m, da ponta à base).
const ARROW_LIFT: float = 14.0
const ARROW_SIZE: float = 34.0
## Campo de visão horizontal (graus): fixo, então a largura do mundo sempre cabe, também em retrato.
const FOV_DEGREES: float = 50.0
## Vista inicial e limites: distância da câmera ao centro (m), inclinação (graus, 90 = de cima) e giro.
const START_DISTANCE: float = 820.0
const MIN_DISTANCE: float = 160.0
const MAX_DISTANCE: float = 1200.0
const START_PITCH: float = 52.0
const MIN_PITCH: float = 22.0
const MAX_PITCH: float = 86.0
## Graus de giro/inclinação por pixel arrastado e quanto cada passo da roda do mouse aproxima.
const DRAG_DEGREES_PER_PX: float = 0.3
const WHEEL_ZOOM_STEP: float = 1.12
## Fonte (px) do nome de cada mapa e do título.
const NAME_FONT: int = 28
## Brilho do mapa 2D na maquete (vezes a cor original; sem luz, então não escurece).
const COLOR_BRIGHTNESS: float = 1.15
## Espessura (m) da base escura embaixo de cada maquete.
const BASE_HEIGHT: float = 8.0
const BACKGROUND: Color = Color(0.1, 0.09, 0.12)
const ARROW_COLOR: Color = Color(0.35, 0.65, 1.0)
const OUTLINE: Color = Color8(24, 16, 12)

var _container: SubViewportContainer = null
var _viewport: SubViewport = null
var _camera: Camera3D = null
var _arrow: Node3D = null
var _names: Control = null
## Centro (mundo da maquete) e nome de cada mapa: id → [Label, Vector3].
var _labels: Dictionary[String, Label] = {}
var _label_anchors: Dictionary[String, Vector3] = {}
## Alturas (bytes RGB do `<zona>_height.png`) e dados de cada zona, para pôr a seta no chão: id → [PackedByteArray, side].
var _built: bool = false
var _yaw: float = 0.0
var _pitch: float = START_PITCH
var _distance: float = START_DISTANCE
## Dedos em cima do mapa agora: índice do toque → posição (global, px).
var _touches: Dictionary[int, Vector2] = {}
var _back_button: Button = null
var _reset_button: Button = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	visible = false
	_container = SubViewportContainer.new()
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_container.add_child(_viewport)
	_names = Control.new()
	_names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_names.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_names)
	_back_button = _make_button("common.back")
	_back_button.pressed.connect(hide)
	_reset_button = _make_button("map.reset")
	_reset_button.pressed.connect(reset_view)
	var title: Label = Label.new()
	I18n.bind(title, "map.world")
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_outline_color", OUTLINE)
	title.add_theme_constant_override("outline_size", 8)
	title.position = Vector2(16.0, 12.0)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	add_child(_back_button)
	add_child(_reset_button)
	resized.connect(_place_buttons)
	visibility_changed.connect(_on_visibility_changed)
	_place_buttons()


func _make_button(key: String) -> Button:
	var button: Button = Button.new()
	I18n.bind(button, key)
	button.theme_type_variation = &"PixelButton"
	button.add_theme_font_size_override("font_size", 26)
	button.custom_minimum_size = Vector2(170.0, PixelMenuPanel.TOUCH_MIN_PX)
	button.focus_mode = Control.FOCUS_NONE
	return button


func _place_buttons() -> void:
	_reset_button.position = Vector2(size.x - _reset_button.size.x - 8.0, 8.0)
	_back_button.position = Vector2(size.x - _back_button.size.x - 8.0, size.y - _back_button.size.y - 8.0)


## Volta à vista inicial (norte para cima, inclinada, mundo inteiro).
func reset_view() -> void:
	_yaw = 0.0
	_pitch = START_PITCH
	_distance = START_DISTANCE
	_update_camera()


func _on_visibility_changed() -> void:
	_touches.clear()
	if visible and not _built:
		_build()
		reset_view()


## Monta a cena 3D (uma vez): luz, câmera, as 9 maquetes, a seta e os nomes.
func _build() -> void:
	_built = true
	var root: Node3D = Node3D.new()
	_viewport.add_child(root)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = BACKGROUND
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	environment.ambient_light_energy = 1.0
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = environment
	root.add_child(world_environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	sun.light_energy = 1.0
	sun.shadow_enabled = false
	root.add_child(sun)
	_camera = Camera3D.new()
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.fov = FOV_DEGREES
	_camera.near = 5.0
	_camera.far = 4000.0
	root.add_child(_camera)
	for cell: Dictionary in ZoneCatalog.WORLD_GRID:
		var id: String = cell["name"]
		if not ZoneCatalog.ZONES.has(id):
			continue
		var grid: Vector2i = cell["grid"]
		var center: Vector3 = Vector3(float(grid.x), 0.0, float(grid.y)) * CELL_SPACING
		var model: MeshInstance3D = _make_model(id, center)
		if model != null:
			root.add_child(model)
		_add_label(id, center + Vector3(0.0, 40.0, 0.0))
	_arrow = _make_arrow()
	root.add_child(_arrow)


## Maquete do mapa [param id]: o mapa 2D visto de cima (`<zona>_map.png`, o mesmo do mapa do Menu) esticado num quadrado
## plano centrado em [param center], com uma base escura embaixo que dá borda e espessura. Sem relevo.
func _make_model(id: String, center: Vector3) -> MeshInstance3D:
	var data: Dictionary = ZoneCatalog.ZONES[id]
	var half: float = data["half"]
	var color_image: Image = load(data["map"]) as Image
	if color_image == null:
		push_error("WorldMap3D: não li a imagem de %s" % id)
		return null
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * half * 2.0
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = ImageTexture.create_from_image(color_image)
	material.albedo_color = Color(COLOR_BRIGHTNESS, COLOR_BRIGHTNESS, COLOR_BRIGHTNESS)
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	plane.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = plane
	instance.position = center
	instance.scale = Vector3.ONE * model_scale(id)
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var base: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	var edge: float = 6.0 / model_scale(id)
	box.size = Vector3(half * 2.0 + edge, BASE_HEIGHT / model_scale(id), half * 2.0 + edge)
	var base_material: StandardMaterial3D = StandardMaterial3D.new()
	base_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	base_material.albedo_color = Color(0.16, 0.12, 0.1)
	box.material = base_material
	base.mesh = box
	base.position = Vector3(0.0, -box.size.y / 2.0 - 0.2, 0.0)
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.add_child(base)
	return instance


## Quanto a maquete do mapa [param id] é ampliada para ter o tamanho padrão [constant MODEL_SIDE].
static func model_scale(id: String) -> float:
	var half: float = ZoneCatalog.ZONES[id]["half"]
	return MODEL_SIDE / (half * 2.0)


func _add_label(id: String, anchor: Vector3) -> void:
	var label: Label = Label.new()
	label.text = I18n.map_name(id)
	label.add_theme_font_size_override("font_size", NAME_FONT)
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.add_theme_constant_override("outline_size", 10)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_names.add_child(label)
	_labels[id] = label
	_label_anchors[id] = anchor


## Seta chata (ponta em −Z, olhando para onde o jogador olha com [member Node3D.rotation] y), azul com contorno escuro,
## desenhada por cima do mapa (sem teste de profundidade).
func _make_arrow() -> Node3D:
	var root: Node3D = Node3D.new()
	root.add_child(_arrow_mesh(1.0, ARROW_COLOR, 1))
	root.add_child(_arrow_mesh(1.35, OUTLINE, 0))
	return root


func _arrow_mesh(scale_factor: float, color: Color, priority: int) -> MeshInstance3D:
	var s: float = ARROW_SIZE * scale_factor
	var tip: Vector3 = Vector3(0.0, 0.0, -s * 0.6)
	var left: Vector3 = Vector3(-s * 0.4, 0.0, s * 0.4)
	var notch: Vector3 = Vector3(0.0, 0.0, s * 0.2)
	var right: Vector3 = Vector3(s * 0.4, 0.0, s * 0.4)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([tip, left, notch, tip, notch, right])
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.no_depth_test = true
	material.render_priority = priority
	mesh.surface_set_material(0, material)
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O contorno fica um pouco abaixo da seta.
	instance.position = Vector3(0.0, 0.0 if priority > 0 else -0.5, 0.0)
	return instance


func _process(_delta: float) -> void:
	if not visible or not _built:
		return
	_update_arrow()
	_update_labels()


## Põe a seta no jogador: no mapa da zona atual, virada para onde ele olha.
func _update_arrow() -> void:
	var network: Network = Network.instance
	_arrow.visible = false
	if network == null:
		return
	var id: String = ZoneCatalog.current_id()
	if not _labels.has(id):
		return
	for player: PlayerState in network.get_players():
		if player.id != network.player_id:
			continue
		var grid: Vector2i = ZoneCatalog.grid_of(id)
		var center: Vector3 = Vector3(float(grid.x), 0.0, float(grid.y)) * CELL_SPACING
		_arrow.position = center + Vector3(player.x, 0.0, player.z) * model_scale(id) + Vector3(0.0, ARROW_LIFT, 0.0)
		_arrow.rotation.y = player.rot_y
		_arrow.visible = true
		return


## Põe o nome de cada mapa em cima dele na tela (esconde o que ficou atrás da câmera).
func _update_labels() -> void:
	for id: String in _labels:
		var label: Label = _labels[id]
		var anchor: Vector3 = _label_anchors[id]
		if _camera.is_position_behind(anchor):
			label.visible = false
			continue
		label.visible = true
		var point: Vector2 = _camera.unproject_position(anchor)
		label.position = point - label.size / 2.0


## Câmera em órbita em volta do centro do mundo da maquete.
func _update_camera() -> void:
	if _camera == null:
		return
	_pitch = clampf(_pitch, MIN_PITCH, MAX_PITCH)
	_distance = clampf(_distance, MIN_DISTANCE, MAX_DISTANCE)
	var pitch: float = deg_to_rad(_pitch)
	var yaw: float = deg_to_rad(_yaw)
	_camera.position = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * _distance
	_camera.look_at(Vector3.ZERO, Vector3.UP)


## Toques (o mouse vira toque, `emulate_touch_from_mouse`) e roda do mouse; igual ao [ZoneMap._input] (precisa do segundo dedo).
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		_touches.clear()
		return
	if event is InputEventScreenTouch:
		var touch: InputEventScreenTouch = event as InputEventScreenTouch
		if touch.pressed:
			if _accepts_point(touch.position):
				_touches[touch.index] = touch.position
				get_viewport().set_input_as_handled()
		elif _touches.has(touch.index):
			_touches.erase(touch.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag: InputEventScreenDrag = event as InputEventScreenDrag
		if _touches.has(drag.index):
			_on_finger_moved(drag.index, drag.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if (button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN) and button.pressed and _accepts_point(button.position):
			_zoom_by(WHEEL_ZOOM_STEP if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / WHEEL_ZOOM_STEP)
			get_viewport().set_input_as_handled()
	elif event is InputEventMagnifyGesture:
		var magnify: InputEventMagnifyGesture = event as InputEventMagnifyGesture
		if _accepts_point(magnify.position):
			_zoom_by(magnify.factor)


## Ponto (tela) dentro da área do mapa 3D e fora dos botões.
func _accepts_point(point: Vector2) -> bool:
	return get_global_rect().has_point(point) and not _back_button.get_global_rect().has_point(point) and not _reset_button.get_global_rect().has_point(point)


## Aproxima ([param factor] > 1) ou afasta a câmera.
func _zoom_by(factor: float) -> void:
	_distance /= factor
	_update_camera()


## Um dedo andou: um dedo gira (lado) e inclina (cima/baixo); dois dedos, pinça = zoom.
func _on_finger_moved(index: int, point: Vector2) -> void:
	var before: Dictionary[int, Vector2] = _touches.duplicate()
	_touches[index] = point
	var keys: Array[int] = _touches.keys()
	if keys.size() == 1:
		var delta: Vector2 = point - before[index]
		_yaw -= delta.x * DRAG_DEGREES_PER_PX
		_pitch += delta.y * DRAG_DEGREES_PER_PX
		_update_camera()
		return
	var other: int = keys[0] if keys[0] != index else keys[1]
	var old_span: float = (before[index] - before[other]).length()
	var new_span: float = (point - _touches[other]).length()
	if old_span >= 1.0 and new_span >= 1.0:
		_zoom_by(new_span / old_span)
