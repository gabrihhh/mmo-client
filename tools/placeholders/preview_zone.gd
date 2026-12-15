extends SceneTree
## Foto de conferência de uma zona voxel ([MUN-06]) sem servidor: o cenário de verdade ([VoxelZoneScenery]: chão,
## cenários em MultiMesh, fogueiras) e as estações ([VoxelStation]) nos lugares do servidor, vistos pela câmera
## do jogo (pitch −55°, yaw 45°, [CLI-02]) a partir de um ponto e distância.
##
## Rodar da pasta mmo-client (precisa de tela, não roda com --headless):
##   godot --path . --resolution 1280x720 --script res://tools/placeholders/preview_zone.gd -- saida.png lobby 0 0 24
## Argumentos: arquivo, zona (lobby | campina | bosque | vala | charco | arena = coliseu da partida, [ArenaScenery]), x e z
## do ponto olhado (m), distância da câmera (m) e, opcional, um JSON com os pontos de coleta ([JOGO-34], lista de
## { id, itemId, x, z } como no welcome) para desenhar com [GatherNodes].

## Estações de cada zona: serviço, nome e lugar (x, z em m). ATENÇÃO: = ZONE_CONFIGS em mmo-server/src/zones/zones.ts
## (encaixes do lobby a 6,8 m: norte, nordeste, noroeste, sul, sudeste, sudoeste). Os mapas da grade não têm estações.
const STATIONS: Dictionary[String, Array] = {
	"lobby": [["colosseum", "Coliseu", 0.0, 6.8], ["market", "Mercador", 0.0, -6.8], ["storage", "Armazém", 5.89, -3.4],
		["blacksmith", "Ferreiro", -5.89, -3.4], ["alchemy", "Alquimia", 5.89, 3.4], ["premium", "Loja premium", -5.89, 3.4]],
}

var _frames: int = 0
var _output: String = ""


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		_build()
	if _frames < 10:
		return false
	get_root().get_texture().get_image().save_png(_output)
	print("prévia: %s" % _output)
	return true


func _build() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_output = args[0] if args.size() > 0 else "user://preview_zone.png"
	ZoneCatalog.forced_id = args[1] if args.size() > 1 else ZoneCatalog.LOBBY
	var focus: Vector3 = Vector3(float(args[2]) if args.size() > 2 else 0.0, 0.0, float(args[3]) if args.size() > 3 else 0.0)
	var distance: float = float(args[4]) if args.size() > 4 else 24.0
	var arena: bool = args.size() > 1 and args[1] == "arena"
	var zone: PackedScene = load("res://scenes/world/arena.tscn" if arena else "res://scenes/world/zone.tscn") as PackedScene
	var world: Node3D = Node3D.new()
	get_root().add_child(world)
	# Céu e sol da cena da zona (sem o script da zona, que pede o servidor).
	var template: Node = zone.instantiate()
	for node_name: String in ["WorldEnvironment", "Sun"]:
		var node: Node = template.get_node(node_name)
		template.remove_child(node)
		world.add_child(node)
	template.free()
	if arena:
		world.add_child(ArenaScenery.new())
	else:
		world.add_child(VoxelZoneScenery.new())
	for entry: Array in ([] if arena else STATIONS.get(ZoneCatalog.current_id(), [])):
		var state: PlayerState = PlayerState.new()
		state.id = entry[0]
		state.service = entry[0]
		state.name = entry[1]
		state.x = entry[2]
		state.z = entry[3]
		var station: VoxelStation = VoxelStation.new()
		station.setup(state)
		world.add_child(station)
	# Castelo das guildas ([JOGO-29]) com estado de mentira: `--castle` no fim dos argumentos (bandeira de pé, pano de uma guilda,
	# baú com bolsa, uma bolsa no chão e o círculo dela).
	if "--castle" in args:
		var castle: CastleController = CastleController.new()
		castle._ring_material = ShaderMaterial.new()
		castle._ring_material.shader = load("res://assets/shaders/bag_ring.gdshader") as Shader
		world.add_child(castle)
		castle._build()
		castle._flag.visible = true
		castle._cloth_material.albedo_color = CastleController._owner_color(CastleState.from_dict({"ownerGuildId": "g1"}))
		castle._chest_light.visible = true
		castle._chest_light.light_energy = 1.5
		var drop: Node3D = castle._make_bag(1.0)
		drop.position = CastleController._ground(Vector2(-3.0, 3.0))
		world.add_child(drop)
		castle._make_ring(Vector2(-3.0, 3.0), 40.0)
	# Pontos de coleta ([JOGO-34]), se veio o JSON.
	if args.size() > 5 and args[5] != "--castle":
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[5]))
		var nodes: Array[GatherNode] = []
		if parsed is Array:
			for entry: Variant in parsed as Array:
				if entry is Dictionary:
					var node: GatherNode = GatherNode.from_dict(entry as Dictionary)
					if node != null:
						nodes.append(node)
		var gather: GatherNodes = GatherNodes.new()
		world.add_child(gather)
		gather.setup(nodes)
	var camera: Camera3D = Camera3D.new()
	world.add_child(camera)
	camera.fov = 45.0
	camera.rotation_degrees = Vector3(-55.0, 45.0, 0.0)
	focus.y = ZoneTerrain.height_at(focus.x, focus.z)
	camera.position = focus + camera.basis.z * distance
