extends SceneTree
## Benchmark de desenho do mapa 0-40, repetível e sem servidor (mmo-docs [CLI-13]). Ferramenta de desenvolvimento
## (tools/ não entra no .pck).
##
## Monta o pior caso típico: luz, sol com sombra e ambiente da zona (copiados de scenes/world/zone.tscn), o mapa voxel
## do mapa 0-40 ([VoxelZoneScenery], sem servidor = mapa 0-40), a câmera do jogo em retrato (−55°, 45°, 12 m, FOV 45 na largura,
## [CLI-02]) e N personagens anime correndo (mesma cena e mesmos materiais de anime do jogo, [ToonMaterials]).
## Mede por quadro: draw calls, triângulos, objetos, tempo do quadro e tempo de CPU/GPU do desenho.
##
## PRECISA de GPU (não use --headless). Rodar sem VSync e sem teto de FPS, senão o tempo fica preso no da tela:
##   godot --path . --disable-vsync --max-fps 0 --script res://tools/perf/render_bench.gd -- count=20 outline=on shadows=on
## Argumentos (todos opcionais): count=N personagens (20), outline=on|off (contorno de anime), shadows=on|off (sombra
## do sol), frames=N quadros medidos (600), body=male|female|mix (mix), shot=caminho.png (salva o último quadro),
## shadow_mode=ortho|2|4 (divisões da sombra do sol; padrão = o da cena), shadow_dist=m (distância máxima da sombra;
## padrão = o da cena), scale=0.5..1 (resolução do 3D, Viewport.scaling_3d_scale; 1 = cheia).
## Para pesar como um celular, rode numa janela grande: acrescente --resolution 1080x1920 antes do --script.
## Imprime uma linha "BENCH ..." com médias e p95. Compare sempre na mesma máquina, 3 rodadas por modo.

## Cenas dos corpos usados no jogo ([CharacterBodies]).
const MALE_SCENE: String = "res://assets/characters/male_anime/male_character.tscn"
const FEMALE_SCENE: String = "res://assets/characters/female_anime/female_character.tscn"
## Cena da zona de onde vêm o ambiente e o sol.
const ZONE_SCENE: String = "res://scenes/world/zone.tscn"
## Centro da cena medida (m): no campo, fora da praça, para pegar flores e grama na tela.
const FOCUS: Vector3 = Vector3(24.0, 0.0, 18.0)
## Quadros descartados antes de medir (carregamento, compilação de shader, primeiro uso).
const WARMUP_FRAMES: int = 180
## Espaço (m) entre personagens na grade.
const SPACING_M: float = 1.6

var _count: int = 20
var _outline: bool = true
var _shadows: bool = true
var _frames: int = 600
var _body: String = "mix"
var _shot: String = ""
var _shadow_mode: String = ""
var _shadow_dist: float = 0.0
var _scale: float = 1.0


func _initialize() -> void:
	_read_args()
	OS.low_processor_usage_mode = false
	root.scaling_3d_scale = _scale
	var world: Node3D = Node3D.new()
	world.name = "Bench"
	root.add_child(world)
	_add_environment(world)
	var scenery: VoxelZoneScenery = VoxelZoneScenery.new()
	scenery.name = "Scenery"
	world.add_child(scenery)
	_add_camera(world)
	var models: Array[CharacterModel] = _add_characters(world)
	await process_frame
	await process_frame
	for model: CharacterModel in models:
		model.set_move_speed(1.0)
	if not _outline:
		_remove_outlines(world)
	await _measure()


func _read_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.split("=", true, 1)
		if parts.size() != 2:
			continue
		match parts[0]:
			"count":
				_count = maxi(0, parts[1].to_int())
			"outline":
				_outline = parts[1] != "off"
			"shadows":
				_shadows = parts[1] != "off"
			"frames":
				_frames = maxi(60, parts[1].to_int())
			"body":
				_body = parts[1]
			"shot":
				_shot = parts[1]
			"shadow_mode":
				_shadow_mode = parts[1]
			"shadow_dist":
				_shadow_dist = parts[1].to_float()
			"scale":
				_scale = clampf(parts[1].to_float(), 0.25, 1.0)


## Ambiente e sol iguais aos da zona 1 (a cena é instanciada só para copiar os dois nós; o script dela não roda).
func _add_environment(world: Node3D) -> void:
	var zone: Node = (load(ZONE_SCENE) as PackedScene).instantiate()
	var environment: WorldEnvironment = zone.get_node("WorldEnvironment").duplicate() as WorldEnvironment
	var sun: DirectionalLight3D = zone.get_node("Sun").duplicate() as DirectionalLight3D
	zone.free()
	sun.shadow_enabled = _shadows
	match _shadow_mode:
		"ortho":
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		"2":
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		"4":
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	if _shadow_dist > 0.0:
		sun.directional_shadow_max_distance = _shadow_dist
	print("sol: modo=%d distância=%.0f m · janela=%s · escala 3D=%.2f" % [sun.directional_shadow_mode, sun.directional_shadow_max_distance, str(root.size), _scale])
	world.add_child(environment)
	world.add_child(sun)


func _add_camera(world: Node3D) -> void:
	var camera: Camera3D = Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 45.0
	camera.rotation_degrees = Vector3(-55.0, 45.0, 0.0)
	camera.position = FOCUS + camera.transform.basis.z * 12.0
	camera.current = true
	world.add_child(camera)


## N personagens numa grade centrada no foco, virados para lados variados, no chão da zona.
func _add_characters(world: Node3D) -> Array[CharacterModel]:
	var models: Array[CharacterModel] = []
	var male: PackedScene = load(MALE_SCENE) as PackedScene
	var female: PackedScene = load(FEMALE_SCENE) as PackedScene
	var columns: int = maxi(1, ceili(sqrt(float(_count))))
	for i: int in _count:
		var use_female: bool = _body == "female" or (_body == "mix" and i % 2 == 1)
		var model: CharacterModel = (female if use_female else male).instantiate() as CharacterModel
		var col: int = i % columns
		var row: int = i / columns
		var x: float = FOCUS.x + (float(col) - float(columns - 1) / 2.0) * SPACING_M
		var z: float = FOCUS.z + (float(row) - float(columns - 1) / 2.0) * SPACING_M
		model.position = Vector3(x, ZoneTerrain.height_at(x, z), z)
		model.rotation.y = float(i) * 0.9
		world.add_child(model)
		models.append(model)
	return models


## Tira a passada do contorno (next_pass) de todos os materiais de anime. Os materiais são compartilhados entre
## personagens ([ToonMaterials]), então desligar num desliga em todos.
func _remove_outlines(world: Node) -> void:
	for node: Node in world.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface: int in mesh.mesh.get_surface_count():
			var material: ShaderMaterial = mesh.get_surface_override_material(surface) as ShaderMaterial
			if material != null:
				material.next_pass = null


func _measure() -> void:
	var viewport: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	for i: int in WARMUP_FRAMES:
		await process_frame
	var frame_ms: PackedFloat64Array = PackedFloat64Array()
	var gpu_ms: PackedFloat64Array = PackedFloat64Array()
	var cpu_ms: PackedFloat64Array = PackedFloat64Array()
	var draw_calls: float = 0.0
	var primitives: float = 0.0
	var objects: float = 0.0
	var last: int = Time.get_ticks_usec()
	for i: int in _frames:
		await process_frame
		var now: int = Time.get_ticks_usec()
		frame_ms.append(float(now - last) / 1000.0)
		last = now
		gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(viewport))
		cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(viewport))
		draw_calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME) / float(_frames)
		primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / float(_frames)
		objects += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME) / float(_frames)
	print("BENCH count=%d outline=%s shadows=%s mode=%s dist=%s scale=%.2f | draw_calls=%d tris=%dk objects=%d | quadro avg=%.2fms p95=%.2fms | gpu avg=%.2fms p95=%.2fms | cpu_desenho avg=%.2fms | adapter=%s" % [
		_count, "on" if _outline else "off", "on" if _shadows else "off", _shadow_mode if not _shadow_mode.is_empty() else "cena",
		str(_shadow_dist) if _shadow_dist > 0.0 else "cena", _scale,
		roundi(draw_calls), roundi(primitives / 1000.0), roundi(objects),
		_average(frame_ms), _percentile(frame_ms, 0.95), _average(gpu_ms), _percentile(gpu_ms, 0.95),
		_average(cpu_ms), RenderingServer.get_video_adapter_name()])
	if not _shot.is_empty():
		root.get_texture().get_image().save_png(_shot)
	quit(0)


func _average(values: PackedFloat64Array) -> float:
	var total: float = 0.0
	for v: float in values:
		total += v
	return total / float(maxi(1, values.size()))


func _percentile(values: PackedFloat64Array, fraction: float) -> float:
	var sorted: PackedFloat64Array = values.duplicate()
	sorted.sort()
	return sorted[clampi(int(float(sorted.size()) * fraction), 0, sorted.size() - 1)]
