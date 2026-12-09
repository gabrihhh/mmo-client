class_name VoxelZoneScenery
extends Node3D
## Cenário da zona atual ([MUN-06]): o mapa voxel do mmo-create ([CRIA-10] mapa 0-40, [CRIA-11] lobby), escolhido pelo
## [ZoneCatalog] a partir do welcome ([member Network.zone_id]):
## - o chão voxel (`.glb`: blocos do chão, praça, trilhas, montanhas), um objeto por bloco de 40 m (a câmera só desenha
##   os que vê), com o [VoxelMaterial] (cor por vértice);
## - os cenários (barracas, paliçadas, árvores, flores, muralha...) em **MultiMesh**: uma malha por cenário
##   (`props/<nome>.glb`) repetida em cada lugar da lista `<zona>_props.json`, agrupada por bloco de
##   [constant CHUNK_SIZE] m (só desenha os blocos na tela). Assim o pacote do jogo guarda uma cópia de cada cenário;
## - fogo animado ([CampfireFlame]) em cima de cada fogueira dos acampamentos ([JOGO-18], [ZoneInfo]);
## - linhas no chão na cor de cada zona de nível ([RegionLines], [JOGO-22]), só onde há zonas de nível.
## Liga a altura do chão ([ZoneTerrain]) e as zonas de nível ([ZoneInfo]) da zona. Portal e estações (Ferreiro,
## Mercador, Armazém) não estão aqui: vêm dos NPCs do servidor ([VoxelStation]). Só visual.

## Lado (m) dos blocos de MultiMesh dos cenários (igual aos blocos do chão).
const CHUNK_SIZE: float = 40.0


func _ready() -> void:
	ZoneTerrain.flat = false
	ZoneTerrain.use_zone()
	ZoneTerrain.preload_heights()
	ZoneInfo.use_zone()
	add_map(self, ZoneCatalog.path("model"))
	add_props(self, ZoneCatalog.path("props"), ZoneCatalog.path("props_dir"))
	_add_fires()
	if not ZoneInfo.regions().is_empty():
		add_child(RegionLines.new())


## Põe em [param parent] o chão voxel [param model_path] (.glb do mmo-create), com o material de cor por vértice (o do
## .glb é só um marcador). Também usado pela arena do Coliseu ([ArenaScenery], [CRIA-12]).
static func add_map(parent: Node3D, model_path: String) -> void:
	var scene: PackedScene = load(model_path) as PackedScene
	if scene == null:
		push_error("VoxelZoneScenery: não li %s" % model_path)
		return
	var map: Node3D = scene.instantiate() as Node3D
	map.name = "Map"
	parent.add_child(map)
	VoxelMaterial.apply(map)


## Põe em [param parent] os cenários da lista [param list_path] em MultiMesh, um por (cenário, bloco); a malha de cada
## um vem de [param props_dir]/<nome>.glb. Formato do JSON (mmo-create, `buildVoxelMap`): `props` = nomes;
## `instances` = [índice em props, x, altura do chão, z, giro em graus em volta do Y].
static func add_props(parent: Node3D, list_path: String, props_dir: String) -> void:
	if list_path.is_empty() or not ResourceLoader.exists(list_path):
		return
	var json: JSON = load(list_path) as JSON
	if json == null or not (json.data is Dictionary):
		push_error("VoxelZoneScenery: %s inválido" % list_path)
		return
	var data: Dictionary = json.data
	var names: Array = data.get("props", []) if data.get("props") is Array else []
	var instances: Array = data.get("instances", []) if data.get("instances") is Array else []
	var meshes: Array[Mesh] = []
	for prop_name: Variant in names:
		meshes.append(_prop_mesh(props_dir + str(prop_name) + ".glb"))
	# (índice do cenário, bloco) → transformações.
	var groups: Dictionary[String, Array] = {}
	for entry: Variant in instances:
		if not (entry is Array) or (entry as Array).size() != 5:
			continue
		var row: Array = entry
		var index: int = int(row[0])
		if index < 0 or index >= meshes.size() or meshes[index] == null:
			continue
		var at: Vector3 = Vector3(float(row[1]), float(row[2]), float(row[3]))
		var key: String = "%d:%d:%d" % [index, floori(at.x / CHUNK_SIZE), floori(at.z / CHUNK_SIZE)]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(Transform3D(Basis(Vector3.UP, deg_to_rad(float(row[4]))), at))
	for key: String in groups:
		var transforms: Array = groups[key]
		var multimesh: MultiMesh = MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = meshes[int(key.get_slice(":", 0))]
		multimesh.instance_count = transforms.size()
		for i: int in range(transforms.size()):
			multimesh.set_instance_transform(i, transforms[i])
		var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
		instance.name = "Props_%s" % key.replace(":", "_")
		instance.multimesh = multimesh
		instance.material_override = VoxelMaterial.shared()
		parent.add_child(instance)


## Malha do cenário [param prop_path] (a primeira do .glb, sem esqueleto); null se não existir.
static func _prop_mesh(prop_path: String) -> Mesh:
	var scene: PackedScene = load(prop_path) as PackedScene
	if scene == null:
		push_error("VoxelZoneScenery: não li %s" % prop_path)
		return null
	var root: Node = scene.instantiate()
	var found: Array[Node] = root.find_children("*", "MeshInstance3D", true, false)
	var mesh: Mesh = (found[0] as MeshInstance3D).mesh if not found.is_empty() else null
	root.free()
	return mesh


## Fogo animado em cima de cada fogueira dos acampamentos ([JOGO-18], [ZoneInfo]).
func _add_fires() -> void:
	var index: int = 0
	for fire: ZoneInfo.Fire in ZoneInfo.fires():
		var flame: CampfireFlame = CampfireFlame.new()
		flame.setup(fire.size / 1.6, float(index) * 1.7)
		flame.position = Vector3(fire.position.x, ZoneTerrain.height_at(fire.position.x, fire.position.z), fire.position.z)
		add_child(flame)
		index += 1
