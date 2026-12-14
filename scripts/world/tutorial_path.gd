class_name TutorialPath
extends Node3D
## Linha-guia do tutorial da primeira entrada ([JOGO-40]): setas douradas no chão, do jogador até o destino, andando
## para a frente, e um facho de luz com um anel no destino. Só existe no cliente de quem faz o tutorial (nenhum outro
## jogador vê). Acompanha a altura do chão ([ZoneTerrain]); a linha é reta (não desvia de muros).
##
## Uso: [method setup] uma vez com o nó do jogador; [method set_target] quando o alvo muda (ou `null` = esconde).

## Distância (m) entre duas setas.
const _SPACING: float = 1.1
## Máximo de setas (a linha mais longa que isso fica só com as mais perto do jogador: ~60 m).
const _MAX_DOTS: int = 56
## Quanto antes do alvo a linha para (m): o facho fica livre.
const _STOP_BEFORE: float = 1.2
## Velocidade (m/s) das setas andando para o alvo.
const _FLOW_SPEED: float = 1.8
## Altura (m) acima do chão: acima dos degraus do mapa voxel, sem boiar.
const _LIFT: float = 0.18
const _GOLD: Color = Color(1.0, 0.62, 0.0)

var _follow: Node3D = null
var _target: Variant = null
var _dots: MultiMeshInstance3D = null
var _beam: MeshInstance3D = null
var _ring: MeshInstance3D = null
var _time: float = 0.0


## Liga a linha ao nó do jogador (de onde ela sai) e monta as malhas.
func setup(follow: Node3D) -> void:
	name = "TutorialPath"
	_follow = follow
	top_level = true
	_dots = MultiMeshInstance3D.new()
	_dots.multimesh = MultiMesh.new()
	_dots.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_dots.multimesh.use_colors = true
	_dots.multimesh.mesh = _arrow_mesh()
	_dots.multimesh.instance_count = _MAX_DOTS
	_dots.multimesh.visible_instance_count = 0
	_dots.material_override = _material(1.0, true)
	_dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dots)
	var beam_mesh: CylinderMesh = CylinderMesh.new()
	beam_mesh.top_radius = 0.7
	beam_mesh.bottom_radius = 1.1
	beam_mesh.height = 7.0
	beam_mesh.radial_segments = 12
	beam_mesh.rings = 1
	beam_mesh.cap_top = false
	beam_mesh.cap_bottom = false
	_beam = MeshInstance3D.new()
	_beam.mesh = beam_mesh
	_beam.material_override = _material(0.5, true)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	var ring_mesh: TorusMesh = TorusMesh.new()
	ring_mesh.inner_radius = 1.25
	ring_mesh.outer_radius = 1.6
	ring_mesh.rings = 20
	ring_mesh.ring_segments = 6
	_ring = MeshInstance3D.new()
	_ring.mesh = ring_mesh
	_ring.scale = Vector3(1.0, 0.12, 1.0)
	_ring.material_override = _material(0.9, true)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	set_target(null)


## Aponta para [param target] (Vector2 x/z em metros) ou, com `null`, esconde tudo.
func set_target(target: Variant) -> void:
	_target = target
	visible = target != null


func _process(delta: float) -> void:
	if _target == null or _follow == null or not is_instance_valid(_follow):
		return
	_time += delta
	var goal: Vector2 = _target
	var from: Vector2 = Vector2(_follow.global_position.x, _follow.global_position.z)
	var span: Vector2 = goal - from
	var length: float = span.length()
	# Facho e anel no destino (o anel pulsa).
	var ground: float = ZoneTerrain.height_at(goal.x, goal.y)
	_beam.position = Vector3(goal.x, ground + 3.5, goal.y)
	_ring.position = Vector3(goal.x, ground + _LIFT, goal.y)
	var pulse: float = 1.0 + 0.12 * sin(_time * 4.0)
	_ring.scale = Vector3(pulse, 0.12, pulse)
	var line: float = length - _STOP_BEFORE
	if line <= 0.2:
		_dots.multimesh.visible_instance_count = 0
		return
	var direction: Vector2 = span / length
	var forward: Vector3 = Vector3(direction.x, 0.0, direction.y)
	var basis: Basis = Basis.looking_at(forward, Vector3.UP)
	# As setas andam para o alvo: o começo da fila desliza e recomeça a cada espaçamento.
	var offset: float = fmod(_time * _FLOW_SPEED, _SPACING)
	var count: int = 0
	var distance: float = offset + 1.2
	while distance < line and count < _MAX_DOTS:
		var point: Vector2 = from + direction * distance
		var height: float = ZoneTerrain.height_at(point.x, point.y) + _LIFT
		_dots.multimesh.set_instance_transform(count, Transform3D(basis, Vector3(point.x, height, point.y)))
		# Some perto do jogador e perto do fim da linha.
		var fade: float = clampf(minf(distance / 1.5, (line - distance) / 1.5), 0.0, 1.0)
		_dots.multimesh.set_instance_color(count, Color(1.0, 1.0, 1.0, 0.7 + 0.3 * fade))
		count += 1
		distance += _SPACING
	_dots.multimesh.visible_instance_count = count


## Seta (~1,1 m de comprimento) no plano XZ apontando para −Z (a frente do [method Basis.looking_at]).
static func _arrow_mesh() -> ArrayMesh:
	var vertices: PackedVector3Array = PackedVector3Array([
		Vector3(0.0, 0.0, -0.75), Vector3(-0.55, 0.0, 0.5), Vector3(0.0, 0.0, 0.2),
		Vector3(0.0, 0.0, -0.75), Vector3(0.0, 0.0, 0.2), Vector3(0.55, 0.0, 0.5),
	])
	var normals: PackedVector3Array = PackedVector3Array()
	normals.resize(vertices.size())
	normals.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Material laranja-dourado sem luz e transparente ([param alpha] = opacidade base; as setas usam a cor de cada uma).
## [param on_top]: desenhado por cima de tudo, sem teste de profundidade.
static func _material(alpha: float, on_top: bool = false) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	# Sempre à vista: o chão da praça e os cenários não escondem a linha (a cor forte também a separa do piso claro).
	material.no_depth_test = on_top
	material.render_priority = 10
	material.albedo_color = Color(_GOLD.r, _GOLD.g, _GOLD.b, alpha)
	return material
