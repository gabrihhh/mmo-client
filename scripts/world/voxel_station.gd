class_name VoxelStation
extends Node3D
## Estação fixa em voxel ([CRIA-09]): a **forja do Ferreiro** ([JOGO-16]), a **tenda do Mercador** ([JOGO-25]), o
## **Armazém** ([JOGO-26]), a **bancada de alquimia** (caldeirão com bolhas verdes) e a **Loja premium** ([JOGO-27],
## diamante gigante que gira, flutua e brilha) — todos em base redonda de 4 m, nos encaixes da praça do lobby
## ([CRIA-11]) — ou o
## **portal** de teleporte ([MUN-06]), no lugar do NPC de serviço do servidor, pousada no chão, com o nome em cima. O
## modelo vem do mmo-create (`kind: "prop"`, cor por vértice, origem no chão, frente em +Z) e recebe o
## [VoxelMaterial]. Fica **de frente para o centro da praça** (a origem; no centro, o portal olha para o sul, para a
## câmera). Não anda, não é alvo nem leva dano; perto dela a HUD mostra o botão do serviço.

## Modelo e altura do nome (m) de cada serviço.
## ATENÇÃO: as chaves são os `service` do mmo-server (`TEST_NPCS` em `src/zones/zones.ts`).
const STATIONS: Dictionary[String, Dictionary] = {
	"blacksmith": {"scene": preload("res://assets/props/blacksmith/blacksmith.glb"), "label_height": 3.4},
	"market": {"scene": preload("res://assets/props/market/market.glb"), "label_height": 3.5},
	"storage": {"scene": preload("res://assets/props/storage/storage.glb"), "label_height": 3.5},
	"portal": {"scene": preload("res://assets/props/portal/portal.glb"), "label_height": 4.5},
	"alchemy": {"scene": preload("res://assets/props/alchemy/alchemy.glb"), "label_height": 3.0},
	"premium": {"scene": preload("res://assets/props/premium/premium.glb"), "label_height": 3.4},
}

## Diamante da Loja premium (modelo separado para girar): origem na ponta de baixo.
const DIAMOND_SCENE: PackedScene = preload("res://assets/props/premium/diamond.glb")
## Altura da ponta do diamante acima do chão (m): 0,3 m acima do prato do pedestal (que fica a 1,45 m).
const DIAMOND_HEIGHT: float = 1.75
## Quanto o diamante sobe e desce (m) e em quantos segundos faz uma ida e volta.
const DIAMOND_BOB: float = 0.08
const DIAMOND_BOB_SECONDS: float = 2.4
## Giro do diamante (graus por segundo).
const DIAMOND_SPIN_DEGREES: float = 45.0
## Cor do brilho do diamante (luz e faíscas).
const DIAMOND_GLOW: Color = Color(0.45, 0.9, 1.0)
## Superfície do líquido do caldeirão da alquimia (m acima do chão, no centro do modelo) e o raio dele (m).
const CAULDRON_HEIGHT: float = 0.9
const CAULDRON_RADIUS: float = 0.42

## O diamante (só na Loja premium) e o relógio do giro.
var _diamond: Node3D = null
var _time: float = 0.0


## Se [param service] tem estação voxel (senão o NPC aparece como personagem/boneco).
static func handles(service: String) -> bool:
	return STATIONS.has(service)


## Põe a estação de `state.service` no lugar de [param state] (o NPC do servidor), no chão da zona.
func setup(state: PlayerState) -> void:
	var info: Dictionary = STATIONS[state.service]
	var scene: PackedScene = info["scene"]
	var label_height: float = info["label_height"]
	name = "Station_%s" % state.id
	position = Vector3(state.x, ZoneTerrain.height_at(state.x, state.z), state.z)
	# De frente (+Z do modelo) para a origem; no centro, para o sul (+Z, a câmera).
	rotation.y = 0.0 if Vector2(state.x, state.z).length() < 0.5 else atan2(-state.x, -state.z)
	var model: Node = scene.instantiate()
	VoxelMaterial.apply(model)
	add_child(model)
	var label: Label3D = Label3D.new()
	label.text = state.name
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.pixel_size = 0.0065
	label.font_size = 40
	label.outline_size = 10
	label.position = Vector3(0.0, label_height, 0.0)
	label.modulate = Color(1.0, 0.85, 0.45)
	add_child(label)
	if state.service == "premium":
		_add_diamond()
	elif state.service == "alchemy":
		_add_bubbles()
	set_process(_diamond != null)


## Gira e balança o diamante da Loja premium.
func _process(delta: float) -> void:
	# Pode rodar antes do [method setup] (a estação entra na árvore antes); só a Loja premium tem diamante.
	if _diamond == null:
		set_process(false)
		return
	_time += delta
	_diamond.rotation.y = deg_to_rad(DIAMOND_SPIN_DEGREES) * _time
	_diamond.position.y = DIAMOND_HEIGHT + sin(_time * TAU / DIAMOND_BOB_SECONDS) * DIAMOND_BOB


## Diamante gigante acima do pedestal: brilho próprio (emissão azul), uma luz azul em volta e faíscas.
func _add_diamond() -> void:
	_diamond = Node3D.new()
	_diamond.name = "Diamond"
	_diamond.position.y = DIAMOND_HEIGHT
	add_child(_diamond)
	var model: Node = DIAMOND_SCENE.instantiate()
	_apply_material(model, _diamond_material())
	_diamond.add_child(model)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = DIAMOND_GLOW
	light.light_energy = 1.6
	light.omni_range = 3.5
	light.position.y = DIAMOND_HEIGHT + 0.5
	add_child(light)
	var sparks: CPUParticles3D = _make_particles(10, 1.6, DIAMOND_GLOW, 0.04, false)
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = 0.55
	sparks.position.y = DIAMOND_HEIGHT + 0.5
	sparks.initial_velocity_min = 0.05
	sparks.initial_velocity_max = 0.15
	sparks.gravity = Vector3(0.0, 0.1, 0.0)
	add_child(sparks)


## Bolhas verdes (cubinhos, no estilo voxel) subindo do caldeirão da alquimia.
func _add_bubbles() -> void:
	var bubbles: CPUParticles3D = _make_particles(8, 1.2, Color(0.55, 1.0, 0.45), 0.06, true)
	bubbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bubbles.emission_sphere_radius = CAULDRON_RADIUS * 0.8
	bubbles.position.y = CAULDRON_HEIGHT
	bubbles.direction = Vector3.UP
	bubbles.spread = 10.0
	bubbles.initial_velocity_min = 0.25
	bubbles.initial_velocity_max = 0.45
	bubbles.gravity = Vector3.ZERO
	add_child(bubbles)


## Partículas simples de [param amount] por vez durando [param lifetime] s: quadradinhos ([param cube] = cubo de
## verdade) da cor [param color] e lado [param size] m, sem sombra, somem no fim (curva de tamanho).
func _make_particles(amount: int, lifetime: float, color: Color, size: float, cube: bool) -> CPUParticles3D:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = lifetime
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	var mesh: PrimitiveMesh
	if cube:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3.ONE * size
		mesh = box
	else:
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2.ONE * size
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mesh = quad
	mesh.material = material
	particles.mesh = mesh
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.7, 0.8))
	shrink.add_point(Vector2(1.0, 0.0))
	particles.scale_amount_curve = shrink
	return particles


## Material do diamante: cor por vértice como o [VoxelMaterial], mais um brilho azul próprio (aparece até na sombra).
static func _diamond_material() -> StandardMaterial3D:
	var material: StandardMaterial3D = VoxelMaterial.shared().duplicate() as StandardMaterial3D
	material.emission_enabled = true
	material.emission = DIAMOND_GLOW
	material.emission_energy_multiplier = 0.35
	material.roughness = 0.3
	return material


## Põe [param material] em todas as malhas de [param root] (e filhas).
static func _apply_material(root: Node, material: Material) -> void:
	if root is MeshInstance3D:
		(root as MeshInstance3D).material_override = material
	for child: Node in root.get_children():
		_apply_material(child, material)
