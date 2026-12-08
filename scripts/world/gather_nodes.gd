class_name GatherNodes
extends Node3D
## Pontos de coleta da zona no mundo ([JOGO-34]): montinho de areia e cogumelos vermelho/azul, nos lugares que o
## servidor manda no welcome ([member Network.gather_nodes]). Modelos voxel do mmo-create ([CRIA-09]) em
## `assets/props/gather/<item>.glb`, desenhados em **MultiMesh** (uma malha por tipo = 3 desenhos para os ~90 pontos)
## com um brilho leve na própria cor (para achar no mapa). Ponto que eu coletei some (escala zero na instância) e volta
## sozinho quando o tempo dele acaba ([method GatherNode.is_available]). Também diz qual ponto está perto do jogador
## ([method nearest_available]) para o botão "Coletar".

## Nome de cada item de coleta (dica do botão de coletar, a mão). ATENÇÃO: nomes de STACKABLES em
## mmo-server/src/items/stackables.ts.
const NAMES: Dictionary[String, String] = {"sand": "Areia", "red_mushroom": "Cogumelo vermelho", "blue_mushroom": "Cogumelo azul"}
## Modelo de cada tipo (voxel do mmo-create: montinho-areia-voxel, cogumelo-vermelho-voxel, cogumelo-azul-voxel).
const MODELS: Dictionary[String, PackedScene] = {
	"sand": preload("res://assets/props/gather/sand.glb"),
	"red_mushroom": preload("res://assets/props/gather/red_mushroom.glb"),
	"blue_mushroom": preload("res://assets/props/gather/blue_mushroom.glb"),
}
## Brilho: a cor do vértice também vai como emissão, nesta força (0 = sem brilho).
const GLOW: float = 0.2
## A cada quantos segundos confere quem voltou (barato: só troca a escala das instâncias que mudaram).
const CHECK_SECONDS: float = 0.5

## Material com cor por vértice + brilho na mesma cor (fosco, como o resto do voxel).
const _SHADER_CODE: String = """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform float glow = 0.2;
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * glow;
	ROUGHNESS = 1.0;
}
"""

var _nodes: Array[GatherNode] = []
## Por tipo: a MultiMesh e, para cada instância, o ponto e se está visível agora.
var _multimeshes: Dictionary[String, MultiMesh] = {}
var _instances: Dictionary[String, Array] = {}
var _shown: Dictionary[String, bool] = {}
var _transforms: Dictionary[String, Transform3D] = {}
var _check_left: float = 0.0


## Cria as MultiMesh com os pontos de [param nodes], em cima do chão ([ZoneTerrain]).
func setup(nodes: Array[GatherNode]) -> void:
	_nodes = nodes
	var material: ShaderMaterial = ShaderMaterial.new()
	var shader: Shader = Shader.new()
	shader.code = _SHADER_CODE
	material.shader = shader
	material.set_shader_parameter("glow", GLOW)
	var by_type: Dictionary[String, Array] = {}
	for node: GatherNode in nodes:
		if not MODELS.has(node.item_id):
			continue
		if not by_type.has(node.item_id):
			by_type[node.item_id] = []
		by_type[node.item_id].append(node)
	for item_id: String in by_type:
		var mesh: Mesh = _mesh_of(MODELS[item_id])
		if mesh == null:
			push_warning("GatherNodes: %s sem malha" % item_id)
			continue
		var list: Array = by_type[item_id]
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = list.size()
		for i: int in range(list.size()):
			var node: GatherNode = list[i]
			# Gira um pouco cada um (não ficam todos iguais).
			var basis: Basis = Basis(Vector3.UP, float(hash(node.id) % 628) / 100.0)
			var at: Transform3D = Transform3D(basis, Vector3(node.x, ZoneTerrain.height_at(node.x, node.z), node.z))
			_transforms[node.id] = at
			_shown[node.id] = true
			multimesh.set_instance_transform(i, at)
		var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		view.name = "Gather_%s" % item_id
		view.multimesh = multimesh
		view.material_override = material
		add_child(view)
		_multimeshes[item_id] = multimesh
		_instances[item_id] = list
	_refresh()


## O ponto disponível mais perto de ([param x], [param z]) a até [constant GatherNode.RANGE] m, ou null.
func nearest_available(x: float, z: float) -> GatherNode:
	var best: GatherNode = null
	var best_distance: float = GatherNode.RANGE
	for node: GatherNode in _nodes:
		var distance: float = Vector2(node.x - x, node.z - z).length()
		if distance <= best_distance and node.is_available():
			best = node
			best_distance = distance
	return best


## Algum ponto foi coletado/voltou: confere a visibilidade já (sem esperar o próximo [constant CHECK_SECONDS]).
func refresh_now() -> void:
	_refresh()


func _process(delta: float) -> void:
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_refresh()


## Esconde (escala zero) os pontos sumidos e mostra os que voltaram; só mexe em quem mudou.
func _refresh() -> void:
	for item_id: String in _instances:
		var list: Array = _instances[item_id]
		var multimesh: MultiMesh = _multimeshes[item_id]
		for i: int in range(list.size()):
			var node: GatherNode = list[i]
			var available: bool = node.is_available()
			if _shown.get(node.id, true) == available:
				continue
			_shown[node.id] = available
			var at: Transform3D = _transforms[node.id]
			multimesh.set_instance_transform(i, at if available else Transform3D(Basis().scaled(Vector3.ZERO), at.origin))


## A primeira malha da cena voxel (o prop é um objeto só).
static func _mesh_of(scene: PackedScene) -> Mesh:
	var root: Node = scene.instantiate()
	var found: Mesh = null
	var stack: Array[Node] = [root]
	while not stack.is_empty() and found == null:
		var current: Node = stack.pop_back()
		if current is MeshInstance3D:
			found = (current as MeshInstance3D).mesh
		for child: Node in current.get_children():
			stack.append(child)
	root.free()
	return found
