class_name CharacterModel
extends Node3D
## Personagem na tela ([ART-03]): esqueleto + malha, animação ([CharacterAnimator]) e itens vestidos ([EquipmentView]).
##
## Serve para qualquer modelo humanoide com os nomes de osso do perfil do Godot: o placeholder
## (assets/placeholders/character.tscn, gerado por tools/placeholders/make_character.gd) e os corpos voxel do jogo
## ([CRIA-08]: assets/characters/<corpo>/<corpo>_character.tscn, masculino, feminino e zumbi). Cada cena diz onde
## estão o esqueleto e a malha e qual biblioteca de animações usar. O modelo olha para +Z: quem usa gira 180° em Y
## (o personagem do jogo olha para −Z). As peças vestidas voxel são malhas presas no mesmo esqueleto ([EquipmentView]).

## Biblioteca padrão (a do placeholder), usada quando a cena não define [member animations].
const ANIMATIONS_PATH: String = "res://assets/placeholders/character_animations.tres"
## Animações do personagem ("idle", "run", ações, "flinch"; [CharacterAnimator]). Vazio = as do placeholder.
## As trilhas apontam para o esqueleto pelo caminho [member skeleton_path].
@export var animations: AnimationLibrary = null
## Corpo deste modelo ("male"/"female"/"zombie", [CharacterBodies]): cada item usa a malha feita para ele ([ItemModels]).
@export var body_id: String = Protocol.BODY_MALE
## Esqueleto, a partir desta raiz.
@export var skeleton_path: NodePath = ^"Skeleton3D"
@onready var skeleton: Skeleton3D = get_node(skeleton_path) as Skeleton3D

var _animator: CharacterAnimator = null
var _equipment: EquipmentView = null
## Aura e rastro da Loja premium ([JOGO-37], [CosmeticEffects]).
var _cosmetics: CosmeticEffects = null
## Estado pedido por [method bind_look] antes de o modelo entrar na árvore (ligado no [method _ready]).
var _pending_look: PlayerState = null
## Brilho de lançamento na mão (um só por personagem, reaproveitado).
var _glow: MeshInstance3D = null
var _glow_material: StandardMaterial3D = null
var _glow_left: float = 0.0
var _glow_total: float = 0.0

## Raio máximo (m) do brilho de lançamento.
const GLOW_RADIUS: float = 0.13
## Margem (m) em volta do personagem que já conta como "na tela": quem está fora da tela + margem dorme (não anima,
## sem IK nem mãos/roupa sendo recalculadas) e acorda ao entrar na margem, antes de aparecer — o jogador nunca vê
## ninguém congelado. A 5 m/s (corrida) são ~0,6 s de folga. Desenho fora da tela o Godot já corta sozinho.
const SCREEN_MARGIN_M: float = 3.0
## Altura (m) da caixa do personagem para o teste de tela (corpo + chapéu/arma erguida).
const SCREEN_BOX_HEIGHT_M: float = 2.4
## Grupo de todos os personagens na árvore (o medidor de desempenho conta os acordados, [PerfOverlay]).
const GROUP: StringName = &"character_models"

## Detecta quando a caixa do personagem (+ margem) entra/sai da tela ([constant SCREEN_MARGIN_M]).
var _screen_notifier: VisibleOnScreenNotifier3D = null
## false = dormindo (fora da tela + margem).
var _awake: bool = true
## Pausa no impacto ([method freeze], [JOGO-30]): segundos que a animação ainda fica parada (≤ 0 = rodando).
var _freeze_left: float = 0.0


func _ready() -> void:
	_animator = CharacterAnimator.new()
	_animator.name = "Animator"
	add_child(_animator)
	var library: AnimationLibrary = animations if animations != null else load(ANIMATIONS_PATH) as AnimationLibrary
	if library != null:
		_animator.setup(library, String(get_path_to(skeleton)))
	_equipment = EquipmentView.new()
	_equipment.name = "Equipment"
	add_child(_equipment)
	_equipment.body_id = body_id
	_equipment.setup(skeleton)
	_equipment.animator = _animator
	_cosmetics = CosmeticEffects.new()
	_cosmetics.name = "Cosmetics"
	add_child(_cosmetics)
	if _pending_look != null:
		bind_look(_pending_look)
		_pending_look = null
	# Cor por vértice, fosco ([VoxelMaterial]); as peças vestidas recebem o mesmo ([EquipmentView]).
	VoxelMaterial.apply(skeleton)
	_setup_screen_sleep()


## Sono fora da tela ([constant SCREEN_MARGIN_M]): o notificador avisa ao entrar/sair; quem já nasce fora da tela
## dorme depois do primeiro quadro desenhado (antes disso o notificador ainda não sabe).
func _setup_screen_sleep() -> void:
	add_to_group(GROUP)
	var m: float = SCREEN_MARGIN_M
	_screen_notifier = VisibleOnScreenNotifier3D.new()
	_screen_notifier.name = "ScreenNotifier"
	_screen_notifier.aabb = AABB(Vector3(-m, -m, -m), Vector3(2.0 * m, SCREEN_BOX_HEIGHT_M + 2.0 * m, 2.0 * m))
	_screen_notifier.screen_entered.connect(_set_awake.bind(true))
	_screen_notifier.screen_exited.connect(_set_awake.bind(false))
	add_child(_screen_notifier)
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(_screen_notifier):
		_set_awake(_screen_notifier.is_on_screen())


## Acorda/adormece as partes que gastam por quadro (animação, esqueleto e IK, equipamento). O próprio modelo continua
## (brilho de lançamento) e os nós continuam visíveis: fora da tela o Godot não desenha mesmo.
func _set_awake(awake: bool) -> void:
	if awake == _awake:
		return
	_awake = awake
	for child: Node in get_children():
		if child != _screen_notifier:
			child.process_mode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
	if awake:
		_freeze_left = 0.0


## Pausa no impacto ([JOGO-30]): congela SÓ a animação por [param seconds] (a pose para no lugar e depois segue de
## onde estava). Não usa Engine.time_scale: no MMO a câmera lenta global tiraria a previsão de movimento do ritmo do
## servidor ([INFRA-09]). Movimento, rede e o resto do jogo continuam. Dormindo (fora da tela) não faz nada; pedido
## durante outra pausa não estica a que está rodando.
func freeze(seconds: float) -> void:
	if not _awake or _freeze_left > 0.0 or seconds <= 0.0 or _animator == null:
		return
	_freeze_left = seconds
	_animator.process_mode = Node.PROCESS_MODE_DISABLED


## true durante a pausa no impacto.
func is_frozen() -> bool:
	return _freeze_left > 0.0


## true se está acordado (na tela + margem, [constant SCREEN_MARGIN_M]).
func is_awake() -> bool:
	return _awake


## Passa a mostrar o que [param state] veste ([member PlayerState.look]) e o visual cosmético dele (skins, aura e
## rastro, [member PlayerState.cosmetics]).
func bind_look(state: PlayerState) -> void:
	if _equipment == null:
		# Ainda fora da árvore (prévia montada antes de aparecer): liga quando ficar pronto.
		_pending_look = state
		return
	_equipment.bind(state)
	_cosmetics.bind(state)


## Velocidade de movimento como fração da normal (0 = parado, 1 = correndo).
func set_move_speed(ratio: float) -> void:
	_animator.set_move_speed(ratio)


## Ação sincronizada com o lançamento: corpo todo se parado, só tronco/braços andando ([method CharacterAnimator.play_action]).
func play_action(animation_name: String, duration: float) -> void:
	_animator.play_action(animation_name, duration)


## Ação da habilidade [param ability_id]: a animação própria do item ("skill_<abilityId>", das pastas
## animation-* em res://assets/itens, [ART-08]) se a biblioteca tiver; senão a genérica de [AbilityVisuals].
## [param duration] = lançamento (s).
func play_ability(ability_id: String, duration: float) -> void:
	var own: String = ItemAnimations.SKILL_PREFIX + ability_id
	play_action(own if _animator.has_animation(own) else AbilityVisuals.animation(ability_id), duration)


## Interrompe a ação em andamento.
func stop_action() -> void:
	_animator.stop_action()


## Recuo ao apanhar.
func flinch() -> void:
	_animator.flinch()


## Brilho na mão durante o lançamento de uma magia ([JOGO-08]): cresce até o momento do efeito e some.
func show_cast_glow(color: Color, seconds: float) -> void:
	if _glow == null:
		_create_glow()
	if _glow == null:
		return
	_glow_material.albedo_color = color.lightened(0.3)
	_glow_total = maxf(seconds, 0.1)
	_glow_left = _glow_total
	_glow.visible = true


## Apaga o brilho do lançamento na hora (lançamento cancelado).
func hide_cast_glow() -> void:
	_glow_left = 0.0
	if _glow != null:
		_glow.visible = false


func _process(delta: float) -> void:
	if _freeze_left > 0.0:
		_freeze_left -= delta
		if _freeze_left <= 0.0:
			_freeze_left = 0.0
			if _awake:
				_animator.process_mode = Node.PROCESS_MODE_INHERIT
	if _glow == null or _glow_left <= 0.0:
		return
	_glow_left -= delta
	var t: float = 1.0 - clampf(_glow_left / _glow_total, 0.0, 1.0)
	_glow.scale = Vector3.ONE * lerpf(0.25, 1.0, t) * (1.0 + 0.12 * sin(t * 40.0))
	if _glow_left <= 0.0:
		_glow.visible = false


func _create_glow() -> void:
	if skeleton.find_bone("RightHand") < 0:
		return
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = "CastGlowMount"
	attachment.bone_name = "RightHand"
	skeleton.add_child(attachment)
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = GLOW_RADIUS
	sphere.height = GLOW_RADIUS * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	_glow_material = StandardMaterial3D.new()
	_glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_glow = MeshInstance3D.new()
	_glow.mesh = sphere
	_glow.material_override = _glow_material
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Na frente do punho (medido no osso do placeholder; mount_fix converte para o osso deste modelo).
	_glow.position = SkeletonRetarget.mount_fix(skeleton, "RightHand") * Vector3(0.0, -0.08, 0.12)
	_glow.visible = false
	attachment.add_child(_glow)


## Posição (global) de onde saem as magias: um pouco acima da mão da arma.
func cast_point() -> Vector3:
	var bone: int = skeleton.find_bone("RightHand")
	if bone < 0:
		return global_position + Vector3.UP * 1.2
	return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin + Vector3.UP * 0.15
