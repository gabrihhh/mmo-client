class_name ItemPreview3D
extends SubViewportContainer
## Miniatura 3D girando nos cartões da Loja premium ([JOGO-27]): a malha de um item ou skin ([method show_model]) ou
## as partículas de uma aura/rastro num pedestal ([method show_effect]). Sem malha (skin ainda sem modelo, produto que
## não é visual) o cartão usa o ícone 2D e esta caixa fica vazia.
##
## Custo no celular: cada miniatura é um [SubViewport] pequeno com mundo próprio que só desenha enquanto está na tela
## ([constant SubViewport.UPDATE_WHEN_VISIBLE]); fora da tela (lista rolada, outra aba) não gasta nada.

## Lado da imagem 3D (px) e giro sozinho (graus/s).
const SIZE_PX: int = 160
const TURN_DEGREES_PER_S: float = 40.0
## Câmera: distância (m) e campo de visão (graus). A peça é escalada para caber em ~[constant FIT_SIZE_M].
const CAMERA_DISTANCE: float = 2.2
const CAMERA_FOV: float = 30.0
const FIT_SIZE_M: float = 0.9

var _viewport: SubViewport = null
var _turntable: Node3D = null
## O que está aparecendo: caminho da malha ou "efeito:<id>"; vazio = nada.
var shown: String = ""


func _init() -> void:
	stretch = true
	custom_minimum_size = Vector2(SIZE_PX, SIZE_PX)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_viewport)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.9, 0.88, 0.85)
	environment.ambient_light_energy = 0.7
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, 30.0, 0.0)
	_viewport.add_child(key)
	var camera: Camera3D = Camera3D.new()
	camera.fov = CAMERA_FOV
	_viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 0.35, CAMERA_DISTANCE), Vector3.ZERO)
	_turntable = Node3D.new()
	_viewport.add_child(_turntable)


## Mostra a malha do .glb [param path] centrada e do tamanho da caixa. false = não carregou (fica vazia).
func show_model(path: String) -> bool:
	_clear()
	var model: Node3D = ItemModels.instantiate_path(path)
	if model == null:
		return false
	VoxelMaterial.apply(model)
	_turntable.add_child(model)
	var bounds: AABB = _bounds(model)
	var longest: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	if longest > 0.001:
		var fit: float = FIT_SIZE_M / longest
		model.scale = Vector3.ONE * fit
		model.position = -bounds.get_center() * fit
	shown = path
	return true


## Mostra a aura/rastro [param cosmetic_id] ([CosmeticEffects]) girando num pedestal invisível.
func show_effect(cosmetic_kind: String, cosmetic_id: String) -> void:
	_clear()
	var state: PlayerState = PlayerState.new()
	state.set_look({}, {}, {cosmetic_kind: cosmetic_id})
	var effects: CosmeticEffects = CosmeticEffects.new()
	effects.position = Vector3(0.0, -0.5, 0.0)
	effects.scale = Vector3.ONE * 0.7
	_turntable.add_child(effects)
	effects.bind(state)
	shown = "efeito:%s" % cosmetic_id


func _process(delta: float) -> void:
	if is_visible_in_tree():
		_turntable.rotation_degrees.y += TURN_DEGREES_PER_S * delta


func _clear() -> void:
	for child: Node in _turntable.get_children():
		child.queue_free()
	shown = ""


## Caixa (em coordenadas da raiz [param root]) de todas as malhas dentro dela.
static func _bounds(root: Node3D) -> AABB:
	var result: AABB = AABB()
	var first: bool = true
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box: AABB = (root.global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb() if mesh.is_inside_tree() else mesh.transform * mesh.get_aabb()
		result = box if first else result.merge(box)
		first = false
	return result
