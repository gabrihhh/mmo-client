class_name RecallFx
extends Node3D
## Ritual de voltar ao lobby ([MUN-08], tecla B): círculo azul brilhante no chão que gira e pulsa, uma coluna de luz que
## sobe e faíscas azuis subindo em volta do personagem. Fica pendurado no nó dele durante o ritual e some sozinho (fim do
## tempo) ou quando [method stop] é chamado (cancelado). Só visual: quem decide é o servidor.

## Cor do brilho (azul claro).
const COLOR: Color = Color(0.35, 0.65, 1.0)
## Raio (m) do círculo no chão e altura (m) da coluna de luz.
const RING_RADIUS: float = 1.1
const COLUMN_HEIGHT: float = 3.2
## Faíscas subindo (menos com "Reduzir clarões", [LocalSettings.reduce_flash]).
const SPARKS: int = 36
const SPARKS_REDUCED: int = 12

var _ring: MeshInstance3D = null
var _column: MeshInstance3D = null
var _material: StandardMaterial3D = null
var _total: float = 8.0
var _left: float = 8.0


## Cria o ritual de [param seconds] s em [param parent] (o personagem).
static func start(parent: Node3D, seconds: float) -> RecallFx:
	var fx: RecallFx = RecallFx.new()
	fx._total = maxf(seconds, 0.5)
	fx._left = fx._total
	parent.add_child(fx)
	return fx


## Cancela: apaga o ritual na hora.
func stop() -> void:
	queue_free()


func _ready() -> void:
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.albedo_color = Color(COLOR, 0.55)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = RING_RADIUS
	disc.bottom_radius = RING_RADIUS
	disc.height = 0.02
	disc.radial_segments = 8
	_ring = MeshInstance3D.new()
	_ring.mesh = disc
	_ring.material_override = _material
	_ring.position = Vector3(0.0, 0.05, 0.0)
	add_child(_ring)
	var tube: CylinderMesh = CylinderMesh.new()
	tube.top_radius = RING_RADIUS * 0.7
	tube.bottom_radius = RING_RADIUS * 0.7
	tube.height = COLUMN_HEIGHT
	tube.radial_segments = 8
	_column = MeshInstance3D.new()
	_column.mesh = tube
	_column.material_override = _material
	_column.position = Vector3(0.0, COLUMN_HEIGHT * 0.5, 0.0)
	add_child(_column)
	var particles: CPUParticles3D = CPUParticles3D.new()
	var cube: BoxMesh = BoxMesh.new()
	cube.size = Vector3.ONE * 0.12
	var spark_material: StandardMaterial3D = StandardMaterial3D.new()
	spark_material.albedo_color = COLOR.lightened(0.4)
	spark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cube.material = spark_material
	particles.mesh = cube
	particles.amount = SPARKS_REDUCED if LocalSettings.reduce_flash() else SPARKS
	particles.lifetime = 1.6
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
	particles.emission_sphere_radius = RING_RADIUS
	particles.direction = Vector3.UP
	particles.spread = 8.0
	particles.initial_velocity_min = 1.2
	particles.initial_velocity_max = 2.2
	particles.gravity = Vector3.ZERO
	particles.emitting = true
	add_child(particles)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = COLOR
	light.omni_range = 5.0
	light.light_energy = 1.2
	light.position = Vector3(0.0, 1.0, 0.0)
	add_child(light)


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var t: float = 1.0 - _left / _total
	# Gira, pulsa e intensifica até o fim; pisca de leve (menos com "Reduzir clarões").
	var pulse: float = 0.5 + 0.5 * sin(t * 40.0)
	var strength: float = lerpf(0.35, 0.8, t)
	var flicker: float = 0.1 if LocalSettings.reduce_flash() else 0.25
	_material.albedo_color = Color(COLOR, strength * (1.0 - flicker + flicker * pulse) * 0.7)
	_ring.rotation.y += delta * 2.5
	_ring.scale = Vector3.ONE * (1.0 + 0.1 * pulse)
	_column.scale = Vector3(1.0 + 0.15 * pulse, clampf(t * 3.0, 0.05, 1.0), 1.0 + 0.15 * pulse)
	_column.position.y = COLUMN_HEIGHT * 0.5 * _column.scale.y
