class_name EquipmentView
extends Node
## Mostra no boneco voxel os itens vestidos ([ART-02], [ART-03], [CRIA-08]): segue o [member PlayerState.look] e troca
## as peças.
##
## **Roupas** (cabeça, peito, pés): no voxel nada deforma. Cada roupa vem do mmo-create como uma malha **já presa no
## mesmo esqueleto padrão** do corpo (cada pedaço com peso 1 num osso). Vestir = pegar a malha do .glb da peça
## ([ItemModels]) e pendurá-la no esqueleto do personagem: a pele da peça liga pelos nomes dos ossos e ela segue todas
## as animações sozinha, sem encaixe nem ajuste por quadro.
## **Arma** (mão): vem solta (origem na empunhadura, lâmina em +Y). Ela fica no punho direito (arma em par,
## [method ItemModels.is_dual]: uma cópia em cada punho, a da esquerda girada 180° na lâmina) e a direção da lâmina é
## posta a cada quadro: parado/correndo, para a frente e um pouco para cima ([constant HOLD_DIRECTION]); durante uma
## ação (golpe, magia), continua o antebraço (cotovelo → mão), acompanhando o golpe. Arma com giro próprio
## ([method ItemModels.hold_roll], a besta) gira em volta da lâmina depois disso. Presa rígida no osso da mão, a
## lâmina apontava para o lado: as animações vêm de outros rigs, que giram o braço em volta do próprio eixo de outro
## jeito.
## Item sem malha voxel (hoje nenhum: os 5 conjuntos têm malha) continua vestido, com atributos e cartas, mas não
## aparece no boneco (pedido do dono, 2026-12-07).
## **Skins** ([JOGO-37]): com [member PlayerState.cosmetics] (o servidor já decidiu a regra do conjunto completo), a
## malha da skin entra no lugar da peça ([method ItemModels.shown_model_path]); o brilho de melhoria continua o do item
## original, por cima ([JOGO-17]); empunhadura, par e giro da arma também vêm do item original.

## Slots do look que podem ter peça no boneco. ATENÇÃO: = slots de mmo-server/src/items/catalog.ts.
const SLOTS: Array[String] = ["hand", "head", "chest", "feet"]
## Direção da lâmina parado/correndo (espaço do personagem: +Z frente, +Y cima): para a frente, erguida ~30°.
const HOLD_DIRECTION: Vector3 = Vector3(0.0, 0.55, 1.0)
## Rapidez com que a lâmina alcança a direção nova (1/s): não pula ao começar/terminar um golpe.
const DIRECTION_BLEND_RATE: float = 14.0
## Altura (m) das faíscas do brilho máximo na lâmina, a partir da empunhadura.
const SPARKS_HEIGHT_M: float = 0.45

## Corpo do personagem ("male"/"female"/"zombie"): escolhe a malha de cada peça feita para ele ([ItemModels.model_path]).
var body_id: String = Protocol.BODY_MALE

## Animador do personagem (postura parada e corrida da arma; está golpeando?); null = sem isso.
var animator: CharacterAnimator = null

var _skeleton: Skeleton3D = null
var _state: PlayerState = null
## Nós criados para o look atual (malhas das roupas e a arma); liberados a cada troca.
var _worn: Array[Node] = []
## Armas nas mãos (vazio = nenhuma aparecendo; arma em par = duas), cada uma com o lado ("Right"/"Left") e a direção
## atual da lâmina (global; zero = ainda não definida).
var _weapons: Array[Node3D] = []
var _weapon_sides: Array[String] = []
var _weapon_directions: Array[Vector3] = []
## Giro (rad) de cada arma em volta da lâmina ([method ItemModels.hold_roll]; a besta fica com o arco deitado).
var _weapon_rolls: Array[float] = []


func _ready() -> void:
	process_priority = 100  # depois do AnimationTree, com a pose do quadro já aplicada


## Liga ao esqueleto do personagem (onde as roupas são penduradas).
func setup(skeleton: Skeleton3D) -> void:
	_skeleton = skeleton


## Passa a seguir a aparência de [param state] (troca na hora e a cada [signal PlayerState.look_changed]).
func bind(state: PlayerState) -> void:
	if _state != null and _state.look_changed.is_connected(_refresh):
		_state.look_changed.disconnect(_refresh)
	_state = state
	if _state != null:
		_state.look_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	if _skeleton == null:
		return
	for i: int in range(_weapons.size()):
		if is_instance_valid(_weapons[i]):
			_place_weapon(i, delta)


## Põe a arma [param index] no punho do lado dela, com a lâmina na direção de agora (suavizada em [param delta] s).
func _place_weapon(index: int, delta: float) -> void:
	var side: String = _weapon_sides[index]
	var body: Node3D = get_parent() as Node3D
	var body_basis: Basis = body.global_basis
	var axes: Basis = body_basis.orthonormalized()
	var hand: Vector3 = _bone_position(side + "Hand")
	var want: Vector3 = axes * HOLD_DIRECTION.normalized()
	if animator != null and animator.is_acting():
		var forearm: Vector3 = hand - _bone_position(side + "LowerArm")
		if forearm.length() > 0.001:
			want = forearm.normalized()
	var current: Vector3 = _weapon_directions[index]
	current = want if current == Vector3.ZERO \
		else current.slerp(want, minf(1.0, DIRECTION_BLEND_RATE * delta)).normalized()
	_weapon_directions[index] = current
	# Lâmina (+Y) na direção; a largura (+X) o mais perto possível do lado do personagem (o fio corta na horizontal).
	# Na mão esquerda a largura vai para o outro lado: giro de 180° na lâmina (não espelho), a curva fica do outro lado.
	var side_axis: Vector3 = axes.x if side == "Right" else -axes.x
	var y: Vector3 = current
	var x: Vector3 = side_axis - y * side_axis.dot(y)
	if x.length() < 0.01:
		x = axes.z - y * axes.z.dot(y)
	x = x.normalized()
	if _weapon_rolls[index] != 0.0:
		x = x.rotated(y, _weapon_rolls[index])
	var weapon_basis: Basis = Basis(x, y, x.cross(y)).scaled_local(body_basis.get_scale())
	_weapons[index].global_transform = Transform3D(weapon_basis, hand)


## Recria as peças de todos os slots a partir do look atual.
func _refresh() -> void:
	for node: Node in _worn:
		if is_instance_valid(node):
			node.queue_free()
	_worn.clear()
	_weapons.clear()
	_weapon_sides.clear()
	_weapon_directions.clear()
	_weapon_rolls.clear()
	var hand_item: String = String(_state.look.get("hand", "")) if _state != null else ""
	if animator != null:
		# Postura da arma só com a arma aparecendo (mão vazia não segura cajado invisível).
		var shown: bool = not ItemModels.model_path(hand_item, body_id).is_empty()
		animator.set_idle_animation(ItemModels.idle_animation(hand_item) if shown else "idle")
		animator.set_run_animation(ItemModels.run_animation(hand_item) if shown else "run")
	if _state == null or _skeleton == null:
		return
	for slot: String in SLOTS:
		var item_id: String = String(_state.look.get(slot, ""))
		if item_id.is_empty():
			continue
		var path: String = ItemModels.shown_model_path(slot, item_id, _state.cosmetics, body_id)
		var model: Node3D = ItemModels.instantiate_path(path)
		if model == null:
			continue
		# Brilho do item melhorado ([JOGO-17], [ItemGlow]): na cor do conjunto, mais claro a cada 5 níveis.
		var level: int = int(_state.look_levels.get(slot, 0))
		var glow: ShaderMaterial = ItemGlow.material(item_id, level)
		if slot == "hand":
			_hold(model, glow, level, "Right", ItemModels.hold_roll(item_id))
			if ItemModels.is_dual(item_id):
				var pair: Node3D = ItemModels.instantiate_path(path)
				if pair != null:
					_hold(pair, glow, level, "Left", ItemModels.hold_roll(item_id))
			continue
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			_wear(node as MeshInstance3D, glow)
		model.free()


## Pendura a malha [param mesh] (tirada da cena da roupa) no esqueleto do personagem: a pele dela liga pelos nomes dos
## ossos, que são os mesmos do corpo (esqueleto padrão do voxel, mesmo mapa de ossos na importação).
func _wear(mesh: MeshInstance3D, glow: ShaderMaterial) -> void:
	mesh.get_parent().remove_child(mesh)
	mesh.owner = null
	_skeleton.add_child(mesh)
	mesh.skeleton = NodePath("..")
	mesh.material_override = VoxelMaterial.shared()
	mesh.material_overlay = glow
	_worn.append(mesh)


## Põe a arma [param model] na mão do lado [param side] ("Right"/"Left"): filha da raiz do personagem, posta no punho
## a cada quadro ([method _process]), girada [param roll] rad em volta da lâmina. Faíscas brancas no brilho máximo do
## nível [param level].
func _hold(model: Node3D, glow: ShaderMaterial, level: int, side: String, roll: float) -> void:
	VoxelMaterial.apply(model)
	ItemGlow.apply(model, glow)
	if ItemGlow.has_sparks(level):
		var sparks: CPUParticles3D = ItemGlow.make_sparks(ItemGlow.spark_amount(level))
		sparks.position = Vector3(0.0, SPARKS_HEIGHT_M, 0.0)
		model.add_child(sparks)
	(get_parent() as Node3D).add_child(model)
	_weapons.append(model)
	_weapon_sides.append(side)
	_weapon_directions.append(Vector3.ZERO)
	_weapon_rolls.append(roll)
	_worn.append(model)


## Posição global do osso [param bone_name] na pose atual.
func _bone_position(bone_name: String) -> Vector3:
	var bone: int = _skeleton.find_bone(bone_name)
	if bone < 0:
		return _skeleton.global_position
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin
