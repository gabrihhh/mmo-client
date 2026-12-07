extends SceneTree
## Foto de conferência das estações voxel da praça ([CRIA-09], [VoxelStation]): Ferreiro, Mercador e Armazém nos
## lugares da praça ([JOGO-25]: Ferreiro 6/−6, Armazém 6/6, Mercador −6/6), vistos pela câmera do jogo (pitch −55°,
## yaw 45°, [CLI-02]) e de mais perto, sem precisar do servidor.
##
## Rodar da pasta mmo-client (precisa de tela, não roda com --headless):
##   godot --path . --script res://tools/placeholders/preview_stations.gd -- /caminho/saida.png [distancia_m]

## Serviço, nome e lugar (x, z em m) de cada estação, como no `spawn.blend`.
const STATIONS: Array[Array] = [
	["blacksmith", "Ferreiro", 6.0, -6.0], ["storage", "Armazém", 6.0, 6.0], ["market", "Mercador", -6.0, 6.0],
]
## Distância padrão (m) da câmera ao centro da praça.
const DEFAULT_DISTANCE_M: float = 22.0

var _frames: int = 0
var _output: String = ""


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 1:
		_build()
	if _frames < 8:
		return false
	get_root().get_texture().get_image().save_png(_output)
	print("prévia: %s" % _output)
	return true


func _build() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_output = args[0] if args.size() > 0 else "user://preview_stations.png"
	var distance: float = float(args[1]) if args.size() > 1 else DEFAULT_DISTANCE_M
	var world: Node3D = Node3D.new()
	get_root().add_child(world)
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.45, 0.62, 0.4)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.environment = environment
	world.add_child(world_environment)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(20.0, 20.0)
	floor_mesh.mesh = plane
	var floor_material: StandardMaterial3D = StandardMaterial3D.new()
	floor_material.albedo_color = Color(0.62, 0.6, 0.56)
	floor_mesh.material_override = floor_material
	world.add_child(floor_mesh)
	for entry: Array in STATIONS:
		var state: PlayerState = PlayerState.new()
		state.id = entry[0]
		state.service = entry[0]
		state.name = entry[1]
		state.x = entry[2]
		state.z = entry[3]
		var station: VoxelStation = VoxelStation.new()
		station.setup(state)
		world.add_child(station)
	var camera: Camera3D = Camera3D.new()
	world.add_child(camera)
	camera.fov = 45.0
	camera.rotation_degrees = Vector3(-55.0, 45.0, 0.0)
	camera.position = Vector3(0.0, 0.9, 0.0) + camera.basis.z * distance
