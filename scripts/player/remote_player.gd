class_name RemotePlayer
extends Node3D
## Outro jogador (ou boneco/monstro), desenhado a partir dos snapshots do servidor. Ver mmo-docs [INFRA-09].
## Mostra "[nível] nome", barra de vida e os itens vestidos ([ART-02]); morto, o corpo cai e some até renascer ([JOGO-05]).
## Monstro ([JOGO-13]): só vida, o quadrado do nível ao lado dela e, acima, a barra de lançamento (enche enquanto ele
## carrega um golpe/habilidade: [method show_cast]); sem nome. Membro do meu grupo ([SOC-03], [method set_ally]):
## nome e barra de vida em verde (cor de aliado). **Chefe** ([JOGO-18]): o corpo inteiro na escala que o servidor manda
## (zumbi gigante), as barras sobem junto e o nome aparece em dourado acima da vida.
##
## Não simula nada: a cada frame pede ao [PlayerState] a posição no tick
## [method Network.render_tick] (alguns ticks no PASSADO), interpolando entre dois snapshots reais.
## Isso troca ~100 ms de atraso por movimento suave e sem "adivinhação".

## Id do jogador no servidor (playerId).
var session_id: String = ""
## Virado para um ponto até um instante ([method face_toward]).
var _face_point: Vector3 = Vector3.ZERO
var _face_until_ms: int = 0

## Nome exibido (username como foi cadastrado).
var display_name: String:
	get:
		return _state.name if _state != null and not _state.name.is_empty() else session_id

## Estado vivo do jogador (o [Network] guarda o histórico de snapshots nele).
var _state: PlayerState = null

@onready var _name_label: Label3D = $NameLabel
@onready var _health_bar: HealthBar3D = $HealthBar
## Mana embaixo da vida ([CLI-04]); some em quem não tem mana (bonecos).
@onready var _mana_bar: HealthBar3D = $ManaBar
## Barra de lançamento acima da vida (só monstros, [JOGO-13]); null na cena do boneco de treino.
@onready var _cast_bar: HealthBar3D = get_node_or_null("CastBar") as HealthBar3D
@onready var _body: Node3D = $Body
## Boneco animado ([ART-03]); null nos bonecos de treino (que têm só um corpo simples).
@onready var model: CharacterModel = get_node_or_null("Body/Character") as CharacterModel
## Altura visual do chão sob o personagem (m), suavizada.
var _ground_y: float = 0.0
var _shield_bubble: ShieldBubble = null
## Velocidade (m/s) suavizada, para a animação de correr.
var _anim_speed: float = 0.0
var _last_position: Vector3 = Vector3.ZERO
## Queda ao morrer.
var _death: DeathFall = DeathFall.new()
## Passos ([Footsteps], [CLI-17]); monstros não fazem.
var _footsteps: Footsteps = Footsteps.new()
## Balanço do boneco de treino ao apanhar (1 = acabou de apanhar, some em ~0,6 s).
var _wobble: float = 0.0
var _wobble_time: float = 0.0
## Clarão e recuo ao apanhar ([JOGO-30]); só no desenho (nó Body).
var _hit_feedback: HitFeedback = HitFeedback.new()

## Deslocamento de correção da extrapolação ([PlayerState.take_correction]) que está sumindo, e a velocidade com que
## some (1/s; 25 ≈ some 90% em 0,1 s).
var _correction: Vector3 = Vector3.ZERO
const CORRECTION_DECAY: float = 25.0


## Cor do nome do chefe ([JOGO-18]).
const BOSS_NAME_COLOR: Color = Color(1.0, 0.82, 0.3)

## Cor de aliado ([SOC-03]): nome e barra de vida de quem é do meu grupo.
const ALLY_NAME_COLOR: Color = Color(0.45, 1.0, 0.5)
const ALLY_HEALTH_COLOR: Color = Color(0.25, 0.8, 0.3)
## Cor de guildeiro (nome e vida, [SOC-06]): azul.
const GUILD_NAME_COLOR: Color = Color(0.45, 0.75, 1.0)
const GUILD_HEALTH_COLOR: Color = Color(0.25, 0.55, 0.95)
## Cor normal da vida (a da cena) e do nome, para voltar quando sai do grupo.
const _DEFAULT_NAME_COLOR: Color = Color(1, 1, 1)

## É do meu grupo agora (ver [method set_ally]).
var _ally: bool = false
## É da minha guilda agora (ver [method set_guildmate]).
var _guildmate: bool = false
## É cavaleiro do castelo da MINHA guilda ([JOGO-29], ver [method set_castle_ally]).
var _castle_ally: bool = false
## Cor da vida antes de virar aliado (a da cena).
var _health_color: Color = Color(0.85, 0.2, 0.2)

## Lançamento em andamento (monstros): segundos que já passaram e o total; total 0 = nenhum.
var _cast_elapsed: float = 0.0
var _cast_duration: float = 0.0
## Último texto/nível mostrado (só refaz o rótulo quando muda).
var _shown_level: int = -1
## Tag de guilda mostrada no nome ([SOC-06]).
var _shown_tag: String = ""


## Liga este nó ao estado do servidor. Chamar antes de adicionar à árvore.
func setup(id: String, state: PlayerState) -> void:
	session_id = id
	_state = state


func _ready() -> void:
	_shield_bubble = ShieldBubble.new()
	add_child(_shield_bubble)
	if model != null:
		# Modelo do corpo que este jogador escolheu ([CharacterBodies]).
		if _state != null:
			model = CharacterBodies.swap(model, _state.body)
		model.bind_look(_state)
	# Username exatamente como foi cadastrado (o id é interno). Monstro: sem nome ([JOGO-13]); chefe: com nome.
	_name_label.text = display_name
	I18n.player_text(_name_label)
	# Idioma trocado: NPC muda de nome na hora; jogador refaz "[TAG][nv] nome" no próximo quadro (_process).
	I18n.changed().connect(func() -> void:
		_shown_level = -1
		_name_label.text = display_name)
	_name_label.visible = not is_monster() or (_state != null and _state.boss)
	if _state != null:
		_apply_scale(_state.scale)
		if _state.boss:
			_name_label.modulate = BOSS_NAME_COLOR
	_health_color = _health_bar.fill_color
	if _ally or _guildmate or _castle_ally:
		_apply_ally_color()
	if _state != null:
		_ground_y = ZoneTerrain.height_at(_state.position.x, _state.position.z)
		position = _state.position + Vector3.UP * _ground_y
		rotation.y = _state.rot_y
	_last_position = position


func _process(delta: float) -> void:
	if _state == null or Network.instance == null:
		return
	if not _sync_view():
		return
	var render_tick: float = Network.instance.render_tick()
	# Extrapolação ([INFRA-12]): o palpite errado (parou/virou) vira um deslocamento que some em ~0,1 s, sem tranco.
	_correction += _state.take_correction()
	_correction *= exp(-CORRECTION_DECAY * delta)
	position = _state.sample_position(render_tick) + _correction
	# Altura do chão (só visual, [MUN-03]), suavizada nos degraus.
	_ground_y = lerpf(_ground_y, ZoneTerrain.height_at(position.x, position.z), 1.0 - exp(-18.0 * delta))
	position.y += _ground_y
	rotation.y = _face_yaw() if Time.get_ticks_msec() < _face_until_ms else _state.sample_rot_y(render_tick)
	_health_bar.set_values(_state.hp_ratio(), _state.shield_ratio())
	_refresh_level()
	_update_cast_bar(delta)
	_death.update(_body, _state.dead, delta)
	if not _hit_feedback.is_resting():
		_hit_feedback.update(_body, delta)
	_health_bar.visible = not _state.dead
	_mana_bar.set_ratio(_state.mana_ratio())
	_mana_bar.visible = _state.has_mana() and not _state.dead
	_shield_bubble.set_active(_state.shield > 0.0 and not _state.dead, _state.guard > 0.0 and not _state.dead)
	if model != null and delta > 0.0:
		var moved: Vector3 = position - _last_position
		moved.y = 0.0
		_anim_speed = lerpf(_anim_speed, moved.length() / delta, 1.0 - exp(-10.0 * delta))
		model.set_move_speed(_anim_speed / maxf(Network.instance.move_speed, 0.1))
		if not is_monster() and visible and not _state.dead:
			_footsteps.update(delta, _anim_speed, global_position, false)
	_last_position = position
	# Boneco de treino apanhando: balança para trás e para a frente e para.
	if _wobble > 0.0 and not _death.is_dead():
		_wobble = maxf(_wobble - delta / 0.6, 0.0)
		_wobble_time += delta
		_body.rotation.x = sin(_wobble_time * 28.0) * 0.14 * _wobble
	elif _wobble_time > 0.0:
		_wobble = 0.0
		_wobble_time = 0.0
		if not _death.is_dead():
			_body.rotation.x = 0.0


## Liga/desliga a cor de aliado ([param ally] = é do meu grupo, [SOC-03]): nome e barra de vida em verde.
## Mantém o modelo virado para [param world_point] por [param seconds] (golpe do ataque simples, [JOGO-05]): quem bate
## andando continua de frente para onde golpeou. Só visual.
func face_toward(world_point: Vector3, seconds: float) -> void:
	_face_point = world_point
	_face_until_ms = Time.get_ticks_msec() + int(maxf(seconds, 0.05) * 1000.0)


## Ângulo (rad) para olhar para [member _face_point] de onde está.
func _face_yaw() -> float:
	var flat: Vector3 = Vector3(_face_point.x - position.x, 0.0, _face_point.z - position.z)
	return atan2(-flat.x, -flat.z) if flat.length_squared() > 0.0001 else rotation.y


func set_ally(ally: bool) -> void:
	if ally == _ally:
		return
	_ally = ally
	if is_node_ready():
		_apply_ally_color()


## Liga/desliga a vida verde do cavaleiro do castelo ([JOGO-29]): [param ally] = o castelo é da minha guilda, então
## ele não me ataca nem eu a ele. Só a barra de vida muda (o nome fica como está).
func set_castle_ally(ally: bool) -> void:
	if ally == _castle_ally:
		return
	_castle_ally = ally
	if is_node_ready():
		_apply_ally_color()


## Liga/desliga a cor de guildeiro ([param mate] = é da minha guilda, [SOC-06]): nome e barra de vida em azul. Do
## mesmo grupo também, o verde vence.
func set_guildmate(mate: bool) -> void:
	if mate == _guildmate:
		return
	_guildmate = mate
	if is_node_ready():
		_apply_ally_color()


func _apply_ally_color() -> void:
	if _ally:
		_name_label.modulate = ALLY_NAME_COLOR
		_health_bar.set_fill_color(ALLY_HEALTH_COLOR)
	elif _castle_ally:
		_name_label.modulate = _DEFAULT_NAME_COLOR
		_health_bar.set_fill_color(ALLY_HEALTH_COLOR)
	elif _guildmate:
		_name_label.modulate = GUILD_NAME_COLOR
		_health_bar.set_fill_color(GUILD_HEALTH_COLOR)
	else:
		_name_label.modulate = _DEFAULT_NAME_COLOR
		_health_bar.set_fill_color(_health_color)


## Chefe maior ([JOGO-18]): o corpo cresce [param factor] vezes e as barras/nome sobem para cima da cabeça dele.
func _apply_scale(factor: float) -> void:
	if is_equal_approx(factor, 1.0):
		return
	_body.scale *= factor
	var lift: float = 1.8 * (factor - 1.0)
	for bar: Node3D in [_name_label, _health_bar, _mana_bar, _cast_bar]:
		if bar != null:
			bar.position.y += lift
	# Nome acima da barra de lançamento (que fica no lugar do nome nos monstros).
	if _state != null and _state.boss:
		_name_label.position.y += 0.2


## true se é monstro (zumbi, [JOGO-13]).
## É cavaleiro ou capitão do castelo ([JOGO-29])?
func is_castle_knight() -> bool:
	return _state != null and (_state.kind == "knight" or _state.kind == "knight_boss")


func is_monster() -> bool:
	return _state != null and _state.monster


## Tamanho do corpo (1 = normal; chefe maior, [JOGO-18]): textos em cima dele sobem junto ([JOGO-32]).
func body_scale() -> float:
	return _body.scale.y


## true se é chefe ([JOGO-18]): golpe dele treme mais a tela ([JOGO-30]).
func is_boss() -> bool:
	return _state != null and _state.boss


## Monstro começou a carregar algo que dura [param duration] s: a barra acima da vida enche até sair.
## Instantâneo (0 s) não mostra nada. Outros (jogadores, NPCs de teste) ignoram.
func show_cast(duration: float) -> void:
	if not is_monster() or duration <= 0.0:
		return
	_cast_elapsed = 0.0
	_cast_duration = duration


## O lançamento acabou antes (cancelado, morreu): some a barra.
func hide_cast() -> void:
	_cast_duration = 0.0


## Nível no rótulo (jogador: "[nível] nome") ou no quadrado ao lado da vida (monstro). Só quando muda.
func _refresh_level() -> void:
	if is_monster():
		if _state.level != _shown_level:
			_shown_level = _state.level
			_health_bar.set_level_badge(_state.level)
	elif Network.instance.get_player(session_id) != null:
		# Só jogadores: bonecos de treino e NPCs de teste continuam com o nome. Muda com o nível e a tag da guilda.
		if _state.level != _shown_level or _state.guild_tag != _shown_tag:
			_shown_level = _state.level
			_shown_tag = _state.guild_tag
			_name_label.text = _state.title()


func _update_cast_bar(delta: float) -> void:
	if _cast_bar == null:
		return
	if _cast_duration > 0.0:
		_cast_elapsed += delta
		if _cast_elapsed >= _cast_duration or _state.dead:
			_cast_duration = 0.0
	_cast_bar.visible = _cast_duration > 0.0
	if _cast_bar.visible:
		_cast_bar.set_ratio(_cast_elapsed / _cast_duration)


## Apanhou ([JOGO-30]): clarão no corpo e recuo na direção [param away] (do atacante para cá; zero = sem recuo),
## maior se [param crit]; o personagem faz o tranco (se não estiver no meio de um golpe) e o boneco de treino (sem
## personagem) balança.
func react_to_hit(away: Vector3 = Vector3.ZERO, crit: bool = false) -> void:
	if _state != null and _state.dead:
		return
	_hit_feedback.hit(_body, away, crit)
	if model != null:
		model.flinch()
	else:
		_wobble = 1.0


## true se está vivo e por perto (pode ser alvo). Fora da área de interesse não conta ([INFRA-04]).
func is_alive() -> bool:
	return _state != null and not _state.dead and _state.in_view


## Área de interesse ([INFRA-04]): fora dela o nó some e o modelo para de animar (não gasta GPU nem CPU); ao voltar,
## reaparece já no lugar certo (sem deslizar de onde estava). Devolve true se está à vista.
func _sync_view() -> bool:
	if _state.in_view == visible:
		return visible
	visible = _state.in_view
	if model != null:
		model.process_mode = Node.PROCESS_MODE_INHERIT if visible else Node.PROCESS_MODE_DISABLED
	if visible:
		_correction = Vector3.ZERO
		_state.take_correction()
		_ground_y = ZoneTerrain.height_at(_state.x, _state.z)
		position = _state.position + Vector3.UP * _ground_y
		_last_position = position
	return visible
