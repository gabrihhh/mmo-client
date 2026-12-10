class_name CosmeticEffects
extends Node3D
## Aura e rastro da Loja premium ([JOGO-37]) em volta de um personagem: segue o [member PlayerState.cosmetics] (o que
## o servidor diz que todos veem) e troca as partículas a cada [signal PlayerState.look_changed]. Partículas de CPU
## ([CPUParticles3D]): o renderer mobile não tem as de GPU com bom custo, e são poucas.
## - **Aura**: partículas em volta do corpo (só uma aura ativa).
## - **Rastro**: partículas soltas no mundo, que ficam para trás; só sai enquanto o personagem anda.
## ATENÇÃO: ids de mmo-server/src/premium/cosmetics.ts (COSMETICS, tipos "aura" e "trail").

## Aparência de cada aura: cor, quantas partículas, velocidade de subida (m/s) e se gira em volta do corpo.
const AURAS: Dictionary[String, Dictionary] = {
	"aura_arcane": {"color": Color(0.45, 0.7, 1.0), "amount": 18, "rise": 0.25, "orbit": true},
	"aura_ember": {"color": Color(1.0, 0.5, 0.15), "amount": 16, "rise": 0.9, "orbit": false},
}
## Aparência de cada rastro: cor e quantas partículas (por segundo de vida).
const TRAILS: Dictionary[String, Dictionary] = {
	"trail_stardust": {"color": Color(1.0, 0.92, 0.55), "amount": 24},
}
## Raio (m) em volta do corpo onde nascem as partículas da aura.
const AURA_RADIUS_M: float = 0.55
## Altura (m) do meio do corpo.
const BODY_HEIGHT_M: float = 0.9
## Andou menos que isto (m) num quadro = parado: o rastro para de sair.
const TRAIL_MIN_STEP_M: float = 0.004

var _state: PlayerState = null
var _aura: CPUParticles3D = null
var _trail: CPUParticles3D = null
var _aura_id: String = ""
var _trail_id: String = ""
var _last_position: Vector3 = Vector3.ZERO


## Passa a seguir o visual cosmético de [param state] (troca na hora e a cada mudança).
func bind(state: PlayerState) -> void:
	if _state != null and _state.look_changed.is_connected(_refresh):
		_state.look_changed.disconnect(_refresh)
	_state = state
	if _state != null:
		_state.look_changed.connect(_refresh)
	_refresh()


## Aura ativa agora ("" = nenhuma).
func aura_id() -> String:
	return _aura_id


## Rastro ativo agora ("" = nenhum).
func trail_id() -> String:
	return _trail_id


func _refresh() -> void:
	var aura: String = "" if _state == null else String(_state.cosmetics.get("aura", ""))
	var trail: String = "" if _state == null else String(_state.cosmetics.get("trail", ""))
	if aura != _aura_id:
		_aura_id = aura if AURAS.has(aura) else ""
		if _aura != null:
			_aura.queue_free()
			_aura = null
		if not _aura_id.is_empty():
			_aura = _make_aura(AURAS[_aura_id])
			add_child(_aura)
	if trail != _trail_id:
		_trail_id = trail if TRAILS.has(trail) else ""
		if _trail != null:
			_trail.queue_free()
			_trail = null
		if not _trail_id.is_empty():
			_trail = _make_trail(TRAILS[_trail_id])
			add_child(_trail)
			_last_position = global_position if is_inside_tree() else Vector3.ZERO


func _process(_delta: float) -> void:
	if _trail == null or not is_inside_tree():
		return
	var moved: float = global_position.distance_to(_last_position)
	_last_position = global_position
	_trail.emitting = moved > TRAIL_MIN_STEP_M


## Partículas da aura: nascem num anel em volta do corpo e sobem devagar (ou giram, na arcana).
static func _make_aura(look: Dictionary) -> CPUParticles3D:
	var particles: CPUParticles3D = _base_particles(look.get("color", Color.WHITE), int(look.get("amount", 12)))
	particles.name = "Aura"
	particles.position = Vector3(0.0, BODY_HEIGHT_M * 0.4, 0.0)
	particles.lifetime = 1.6
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particles.emission_ring_axis = Vector3.UP
	particles.emission_ring_radius = AURA_RADIUS_M
	particles.emission_ring_inner_radius = AURA_RADIUS_M * 0.8
	particles.emission_ring_height = BODY_HEIGHT_M
	particles.direction = Vector3.UP
	particles.spread = 10.0
	particles.gravity = Vector3.ZERO
	particles.initial_velocity_min = float(look.get("rise", 0.3)) * 0.6
	particles.initial_velocity_max = float(look.get("rise", 0.3))
	if bool(look.get("orbit", false)):
		particles.orbit_velocity_min = 0.25
		particles.orbit_velocity_max = 0.4
	return particles


## Partículas do rastro: soltas no mundo (ficam para trás), caem devagar e somem.
static func _make_trail(look: Dictionary) -> CPUParticles3D:
	var particles: CPUParticles3D = _base_particles(look.get("color", Color.WHITE), int(look.get("amount", 20)))
	particles.name = "Trail"
	particles.local_coords = false
	particles.position = Vector3(0.0, 0.15, 0.0)
	particles.lifetime = 1.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 0.18
	particles.gravity = Vector3(0.0, -0.4, 0.0)
	particles.initial_velocity_min = 0.0
	particles.initial_velocity_max = 0.15
	particles.emitting = false
	return particles


## Partícula quadrada pequena, sem luz, que brilha na cor [param color] e some no fim da vida.
static func _base_particles(color: Color, amount: int) -> CPUParticles3D:
	var particles: CPUParticles3D = CPUParticles3D.new()
	particles.amount = maxi(1, amount)
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(0.06, 0.06)
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	quad.material = material
	particles.mesh = quad
	particles.color = color
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	particles.color_ramp = fade
	particles.scale_amount_min = 0.7
	particles.scale_amount_max = 1.3
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return particles
