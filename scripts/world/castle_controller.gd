class_name CastleController
extends Node3D
## Castelo das guildas e bolsas de gold do mapa em que estou ([JOGO-29]): desenha o que o servidor manda em
## [signal Network.castle_state_changed] e [signal Network.bag_state_changed] e leva os toques ao servidor. O servidor
## decide tudo; aqui é só visual e atalho:
## - **bandeira** de captura no centro do 3º andar (mastro + pano pintado com a cor da guilda dona, balançando), só
##   aparece com todos os cavaleiros mortos;
## - **baú** no canto do topo, com luz dourada pulsando quando há bolsa nele;
## - **bolsas** no chão (balançam devagar) e nas costas de quem carrega (menor);
## - **círculo de PvP livre** (anel vermelho no chão, [code]bag_ring.gdshader[/code], raio [member CastleState.BagState.radius]) em volta de cada
##   carregador e de cada bolsa no chão, visível de longe;
## - botão de ação da HUD (Capturar / Pegar bolsa do baú / Pegar do chão / Cancelar) e as barras de captura (30 s) e de
##   pegar a bolsa (10 s);
## - avisos: castelo do mapa ao entrar, capturado, bolsa solta/entregue.
## O lobby não tem castelo: nunca chega `castle_state` e este nó fica vazio.

## Lugar da bandeira e do baú no mapa (m, x e z). ATENÇÃO: = CASTLE_FLAG e CASTLE_CHEST em
## mmo-server/src/castles/castleLayout.ts.
const FLAG_POS: Vector2 = Vector2(0.0, 0.0)
const CHEST_POS: Vector2 = Vector2(3.9, -3.9)
## Distâncias (m) em que o botão aparece: um pouco menos que o servidor (2 m, 3 m e 2,5 m), para o botão nunca
## aparecer onde o servidor vai recusar.
const FLAG_RANGE: float = 1.8
const CHEST_RANGE: float = 2.7
const PICKUP_RANGE: float = 2.3
## Pano: posição em relação ao mastro (m) e balanço (graus e segundos de ida e volta). ATENÇÃO: = o `_doc` do
## bandeira-pano-voxel no mmo-create (centro a 0,9 m do mastro, base a 2,65 m do chão).
const CLOTH_OFFSET: Vector3 = Vector3(0.1, 2.65, 0.0)
const CLOTH_WAVE_DEGREES: float = 9.0
const CLOTH_WAVE_SECONDS: float = 1.6
## Pano sem dono (branco levemente quente) e brilho do baú com bolsa.
const NEUTRAL_CLOTH: Color = Color(0.95, 0.93, 0.88)
const CHEST_GLOW: Color = Color(1.0, 0.78, 0.3)
## Bolsa nas costas: escala, posição em relação ao personagem (m; costas = −Z) e a do chão (balança).
const BAG_BACK_SCALE: float = 0.6
const BAG_BACK_OFFSET: Vector3 = Vector3(0.0, 0.85, -0.32)
const BAG_BOB: float = 0.06
## Anel do círculo: largura (m), altura sobre o chão (m), pedaço (m) que segue o chão, e de quanto o carregador anda (m)
## antes de o anel dele ser refeito.
const RING_WIDTH: float = 1.3
const RING_LIFT: float = 0.1
const RING_SEGMENT: float = 4.0
const RING_REBUILD_DISTANCE: float = 2.0
const RING_COLOR: Color = Color(1.0, 0.22, 0.18)
## De quanto em quanto tempo (s) o botão de ação e os anéis são conferidos.
const CHECK_SECONDS: float = 0.1

const _FLAG_SCENE: PackedScene = preload("res://assets/props/castle/flag.glb")
const _CLOTH_SCENE: PackedScene = preload("res://assets/props/castle/flag_cloth.glb")
const _CHEST_SCENE: PackedScene = preload("res://assets/props/castle/chest.glb")
const _BAG_SCENE: PackedScene = preload("res://assets/props/castle/bag.glb")
const _RING_SHADER: Shader = preload("res://assets/shaders/bag_ring.gdshader")

var _zone: Zone = null
var _hud: Hud = null
var _built: bool = false
var _flag: Node3D = null
var _cloth: Node3D = null
var _cloth_material: StandardMaterial3D = null
var _chest_light: OmniLight3D = null
var _ring_material: ShaderMaterial = null
## Bolsas no chão por id, e o anel de cada uma.
var _drops: Dictionary[String, Node3D] = {}
var _drop_rings: Dictionary[String, MeshInstance3D] = {}
## Bolsa nas costas de cada carregador (id do jogador), e o anel dele com o ponto de onde foi desenhado.
var _carried: Dictionary[String, Node3D] = {}
var _carrier_rings: Dictionary[String, MeshInstance3D] = {}
var _carrier_ring_at: Dictionary[String, Vector2] = {}
var _time: float = 0.0
var _since_check: float = 0.0
## Último estado visto (para só avisar quando muda) e a ação que o botão mostra agora.
var _last_owner: String = "?"
var _last_capture: bool = false
var _last_pickup: bool = false
var _action: String = ""


## Liga o controlador à zona [param zone] e à HUD [param hud]; já lê o que chegou antes desta cena existir.
func setup(zone: Zone, hud: Hud) -> void:
	_zone = zone
	_hud = hud
	_ring_material = ShaderMaterial.new()
	_ring_material.shader = _RING_SHADER
	var network: Network = Network.instance
	network.castle_state_changed.connect(_on_castle_state)
	network.bag_state_changed.connect(_on_bag_state)
	network.bag_notice.connect(_on_bag_notice)
	_hud.castle_action_requested.connect(_on_action_requested)
	if network.castle != null:
		_on_castle_state(network.castle)
	if network.bags != null:
		_on_bag_state(network.bags)


## A ação do botão da HUD ([param action]: "capture", "take_bag", "pickup", "cancel_capture" ou "cancel_pickup").
func _on_action_requested(action: String) -> void:
	var network: Network = Network.instance
	match action:
		"capture":
			network.send_castle_capture()
		"take_bag":
			network.send_castle_take_bag()
		"pickup":
			network.send_bag_pickup()
		"cancel_capture":
			network.send_castle_capture_cancel()
		"cancel_pickup":
			network.send_bag_pickup_cancel()


## Monta o cenário fixo do castelo (bandeira e baú) na primeira vez que o mapa manda o estado.
func _build() -> void:
	if _built:
		return
	_built = true
	_flag = Node3D.new()
	_flag.name = "Flag"
	_flag.position = _ground(FLAG_POS)
	var pole: Node = _FLAG_SCENE.instantiate()
	VoxelMaterial.apply(pole)
	_flag.add_child(pole)
	_cloth = Node3D.new()
	_cloth.name = "Cloth"
	_cloth.position = CLOTH_OFFSET
	var cloth_model: Node = _CLOTH_SCENE.instantiate()
	# Pano com material próprio: a cor da guilda multiplica o cinza claro do modelo.
	_cloth_material = VoxelMaterial.shared().duplicate() as StandardMaterial3D
	_apply_material(cloth_model, _cloth_material)
	# A origem do modelo é o centro do pano; para balançar em volta da borda do mastro, sobe um pivô na borda.
	var pivot: Node3D = Node3D.new()
	pivot.position = Vector3(0.0, 0.0, 0.0)
	cloth_model.position = Vector3(0.8, 0.0, 0.0)
	pivot.add_child(cloth_model)
	_cloth.add_child(pivot)
	_flag.add_child(_cloth)
	_flag.visible = false
	add_child(_flag)
	var chest: Node3D = Node3D.new()
	chest.name = "Chest"
	chest.position = _ground(CHEST_POS)
	# De frente (+Z do modelo) para a bandeira (o centro).
	chest.rotation.y = atan2(-CHEST_POS.x, -CHEST_POS.y)
	var chest_model: Node = _CHEST_SCENE.instantiate()
	VoxelMaterial.apply(chest_model)
	chest.add_child(chest_model)
	_chest_light = OmniLight3D.new()
	_chest_light.light_color = CHEST_GLOW
	_chest_light.omni_range = 5.0
	_chest_light.light_energy = 0.0
	_chest_light.position = Vector3(0.0, 1.1, 0.0)
	_chest_light.shadow_enabled = false
	chest.add_child(_chest_light)
	add_child(chest)


## Estado do castelo do mapa ([signal Network.castle_state_changed]).
func _on_castle_state(state: CastleState) -> void:
	_build()
	_flag.visible = state.flag_active
	_cloth_material.albedo_color = _owner_color(state)
	_chest_light.light_energy = 1.4 if state.chest_bags > 0 else 0.0
	_chest_light.visible = state.chest_bags > 0
	if _last_owner != state.owner_guild_id:
		var first: bool = _last_owner == "?"
		_last_owner = state.owner_guild_id
		if first:
			_hud.show_toast(_arrival_text(state))
		elif state.has_owner():
			_hud.show_toast(I18n.t("castle.captured", {"tag": state.owner_tag, "name": state.owner_name}))
		else:
			_hud.show_toast(I18n.t("castle.lost"))
	# Barra da MINHA captura: começa quando chega o tempo, some quando cancela ou termina.
	if state.is_capturing() and not _last_capture:
		_hud.show_castle_bar("capture", state.capture_ends_in)
	elif not state.is_capturing() and _last_capture:
		_hud.hide_castle_bar()
	_last_capture = state.is_capturing()
	_refresh_action()


## Estado das bolsas ([signal Network.bag_state_changed]): redesenha as do chão, as nas costas e os círculos.
func _on_bag_state(state: CastleState.BagState) -> void:
	_build()
	# No chão.
	var seen: Dictionary[String, bool] = {}
	for drop: CastleState.BagState.Drop in state.drops:
		seen[drop.id] = true
		if not _drops.has(drop.id):
			var bag: Node3D = _make_bag(1.0)
			bag.position = _ground(Vector2(drop.x, drop.z))
			add_child(bag)
			_drops[drop.id] = bag
			_drop_rings[drop.id] = _make_ring(Vector2(drop.x, drop.z), state.radius)
	for id: String in _drops.keys():
		if not seen.has(id):
			_drops[id].queue_free()
			_drops.erase(id)
			_drop_rings[id].queue_free()
			_drop_rings.erase(id)
	# Nas costas (de mim e dos outros) e o anel de cada carregador.
	var carrying: Dictionary[String, bool] = {}
	for id: String in state.carriers:
		carrying[id] = true
		if not _carried.has(id):
			var holder: Node3D = _zone.get_entity_node(id)
			if holder != null:
				var bag: Node3D = _make_bag(BAG_BACK_SCALE)
				bag.position = BAG_BACK_OFFSET
				holder.add_child(bag)
				_carried[id] = bag
		if not _carrier_rings.has(id):
			var at: Vector2 = _player_xz(id)
			_carrier_rings[id] = _make_ring(at, state.radius)
			_carrier_ring_at[id] = at
	for id: String in _carried.keys():
		if not carrying.has(id):
			if is_instance_valid(_carried[id]):
				_carried[id].queue_free()
			_carried.erase(id)
	for id: String in _carrier_rings.keys():
		if not carrying.has(id):
			_carrier_rings[id].queue_free()
			_carrier_rings.erase(id)
			_carrier_ring_at.erase(id)
	# Barra de pegar a bolsa do chão.
	if state.is_picking_up() and not _last_pickup:
		_hud.show_castle_bar("pickup", state.pickup_ends_in)
	elif not state.is_picking_up() and _last_pickup:
		_hud.hide_castle_bar()
	_last_pickup = state.is_picking_up()
	_refresh_action()


## Aviso da bolsa ([signal Network.bag_notice]): vira aviso no topo.
func _on_bag_notice(_kind: String, message: String) -> void:
	_hud.show_toast(message)


func _process(delta: float) -> void:
	_time += delta
	if _flag != null and _flag.visible:
		var angle: float = sin(_time * TAU / CLOTH_WAVE_SECONDS) * deg_to_rad(CLOTH_WAVE_DEGREES)
		_cloth.get_child(0).rotation.y = angle
	for id: String in _drops:
		var bag: Node3D = _drops[id]
		bag.rotation.y = _time * 0.6
		bag.position.y = _ground(Vector2(bag.position.x, bag.position.z)).y + (sin(_time * 2.0 + float(id.hash() % 7)) * 0.5 + 0.5) * BAG_BOB
	if _chest_light != null and _chest_light.visible:
		_chest_light.light_energy = 1.1 + 0.5 * sin(_time * 3.0)
	_since_check += delta
	# Sem rede (a prévia de tools/placeholders/preview_zone.gd) só anima.
	if _since_check < CHECK_SECONDS or Network.instance == null or _hud == null:
		return
	_since_check = 0.0
	# Carregadores que se mexeram: refaz o anel (acompanha o chão); bolsa nas costas que ainda não achou o dono (entrou na vista).
	var state: CastleState.BagState = Network.instance.bags
	for id: String in _carrier_rings.keys():
		var at: Vector2 = _player_xz(id)
		if at.distance_to(_carrier_ring_at[id]) >= RING_REBUILD_DISTANCE:
			_carrier_rings[id].queue_free()
			_carrier_rings[id] = _make_ring(at, state.radius if state != null else 40.0)
			_carrier_ring_at[id] = at
		if not _carried.has(id):
			var holder: Node3D = _zone.get_entity_node(id)
			if holder != null:
				var bag: Node3D = _make_bag(BAG_BACK_SCALE)
				bag.position = BAG_BACK_OFFSET
				holder.add_child(bag)
				_carried[id] = bag
	_refresh_action()


## Qual botão mostrar agora (e no PC/toque o mesmo): captura/pegar em andamento = Cancelar; senão o que está ao alcance.
func _refresh_action() -> void:
	var network: Network = Network.instance
	var own: PlayerState = network.get_player(network.player_id)
	var action: String = ""
	var castle: CastleState = network.castle
	var bags: CastleState.BagState = network.bags
	if own != null and not own.dead and castle != null:
		var here: Vector2 = Vector2(own.x, own.z)
		if castle.is_capturing():
			action = "cancel_capture"
		elif bags != null and bags.is_picking_up():
			action = "cancel_pickup"
		elif castle.flag_active and not own.guild_id.is_empty() and own.guild_id != castle.owner_guild_id \
				and here.distance_to(FLAG_POS) <= FLAG_RANGE:
			action = "capture"
		elif bags != null and not bags.carrying() and castle.chest_bags > 0 and not castle.owner_guild_id.is_empty() \
				and own.guild_id == castle.owner_guild_id and here.distance_to(CHEST_POS) <= CHEST_RANGE:
			action = "take_bag"
		elif bags != null and not bags.carrying() and _nearest_drop_distance(here) <= PICKUP_RANGE:
			action = "pickup"
	if action != _action:
		_action = action
		_hud.set_castle_action(action)


## Distância (m) da bolsa do chão mais perto de [param here]; um número grande se não há.
func _nearest_drop_distance(here: Vector2) -> float:
	var best: float = 9999.0
	var bags: CastleState.BagState = Network.instance.bags
	if bags == null:
		return best
	for drop: CastleState.BagState.Drop in bags.drops:
		best = minf(best, here.distance_to(Vector2(drop.x, drop.z)))
	return best


## Texto de chegada: de quem é o castelo deste mapa, ou como tomá-lo.
static func _arrival_text(state: CastleState) -> String:
	if state.has_owner():
		return I18n.t("castle.owner_here", {"tag": state.owner_tag, "name": state.owner_name})
	return I18n.t("castle.no_owner")


## Cor do pano: a da guilda dona (a mesma da tag, por id) ou o branco neutro sem dono.
static func _owner_color(state: CastleState) -> Color:
	if not state.has_owner():
		return NEUTRAL_CLOTH
	var hue: float = float(absi(state.owner_guild_id.hash()) % 360) / 360.0
	return Color.from_hsv(hue, 0.65, 0.95)


## Uma bolsa de escala [param scale] (modelo do mmo-create com o material voxel).
func _make_bag(scale_factor: float) -> Node3D:
	var holder: Node3D = Node3D.new()
	var model: Node = _BAG_SCENE.instantiate()
	VoxelMaterial.apply(model)
	holder.add_child(model)
	holder.scale = Vector3.ONE * scale_factor
	return holder


## Posição (x, z) do jogador [param id] (a última conhecida); a origem se não conhece.
func _player_xz(id: String) -> Vector2:
	var state: PlayerState = Network.instance.get_player(id)
	if state == null:
		return Vector2.ZERO
	return Vector2(state.x, state.z)


## Ponto do chão (com a altura do terreno) sob (x, z).
static func _ground(point: Vector2) -> Vector3:
	return Vector3(point.x, ZoneTerrain.height_at(point.x, point.y), point.y)


## Anel neon de PvP livre de raio [param radius] m em volta de [param center]; segue a altura do chão.
func _make_ring(center: Vector2, radius: float) -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = maxi(24, ceili(TAU * radius / RING_SEGMENT))
	var half: float = RING_WIDTH / 2.0
	var along: float = 0.0
	for i: int in range(steps):
		var a0: float = TAU * float(i) / float(steps)
		var a1: float = TAU * float(i + 1) / float(steps)
		var d0: Vector2 = Vector2(cos(a0), sin(a0))
		var d1: Vector2 = Vector2(cos(a1), sin(a1))
		var p1: Vector3 = _ring_point(center + d0 * (radius + half))
		var p2: Vector3 = _ring_point(center + d0 * (radius - half))
		var q1: Vector3 = _ring_point(center + d1 * (radius + half))
		var q2: Vector3 = _ring_point(center + d1 * (radius - half))
		var length: float = TAU * radius / float(steps)
		var corners: Array[Array] = [[p1, Vector2(0.0, along)], [q1, Vector2(0.0, along + length)], [q2, Vector2(1.0, along + length)],
			[p1, Vector2(0.0, along)], [q2, Vector2(1.0, along + length)], [p2, Vector2(1.0, along)]]
		for corner: Array in corners:
			var vertex: Vector3 = corner[0]
			var uv: Vector2 = corner[1]
			st.set_color(RING_COLOR)
			st.set_uv(uv)
			st.add_vertex(vertex)
		along += length
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = "Ring"
	instance.mesh = st.commit()
	instance.material_override = _ring_material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


## Ponto do anel no chão (um pouco acima, para não afundar nos degraus); fora da área andável usa a altura do terreno.
static func _ring_point(point: Vector2) -> Vector3:
	return Vector3(point.x, ZoneTerrain.height_at(point.x, point.y) + RING_LIFT, point.y)


## Põe [param material] em todas as malhas de [param root].
static func _apply_material(root: Node, material: Material) -> void:
	if root is MeshInstance3D:
		(root as MeshInstance3D).material_override = material
	for child: Node in root.get_children():
		_apply_material(child, material)
