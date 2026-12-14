class_name TutorialGuide
extends RefCounted
## Regras do tutorial da primeira entrada no cliente ([JOGO-40]): os passos, em que zona cada um acontece e para onde a
## linha-guia aponta. Só dados e contas (sem nós): a [Zone] liga isto à tela ([TutorialOverlay]) e ao chão
## ([TutorialPath]).
##
## ATENÇÃO: os números dos passos espelham [code]TutorialStep[/code] em mmo-server/src/progression/tutorial.ts.

const STEP_WALK: int = 0
const STEP_SMITH: int = 1
const STEP_ALCHEMY: int = 2
const STEP_CRAFT: int = 3
const STEP_UPGRADE: int = 4
const STEP_FIELD: int = 5
const STEP_ATTACK: int = 6
const STEP_SKILL: int = 7
const STEP_HUNT: int = 8
## Concluído (e o valor de quem nunca precisou do tutorial): nada aparece.
const STEP_DONE: int = 9

## Quantos passos o jogador vê ("Tutorial 3/9").
const TOTAL_STEPS: int = 8
## Rubi do passo da melhoria guiada. ATENÇÃO: = TUTORIAL_STONE no servidor.
const STONE: String = "ruby_red"
## Chance (0 a 1) sem o rubi na melhoria guiada: o rubi só tem efeito acima do +5, então o servidor simula a de um item
## +10. ATENÇÃO: = TUTORIAL_BASE_CHANCE no servidor.
const SIMULATED_CHANCE: float = 0.59
## Zona do lobby e da Campina dos Novatos (mapa de nível baixo do passo [constant STEP_FIELD] em diante).
const LOBBY_ZONE: String = "lobby"
const FIELD_ZONE: String = "campina"
## Páginas do quadrado de dicas que abre ao tocar no Ferreiro no passo da melhoria ([TutorialDialog]): a chance, o rubi e
## o bônus de cada rubi, na ordem em que fazem sentido.
const SMITH_HINTS: Array[String] = ["tutorial.smith_1", "tutorial.smith_1_sub", "tutorial.smith_2", "tutorial.smith_2_sub", "tutorial.smith_3", "tutorial.smith_3_sub", "tutorial.smith_4", "tutorial.smith_4_sub", "tutorial.smith_5", "tutorial.smith_5_sub", "tutorial.map_1", "tutorial.map_1_sub", "tutorial.map_2", "tutorial.map_2_sub", "tutorial.map_3", "tutorial.map_3_sub", "tutorial.map_4", "tutorial.map_4_sub", "tutorial.map_5", "tutorial.map_5_sub", "tutorial.map_size_0", "tutorial.map_size_1", "tutorial.map_size_2", "tutorial.map_coins", "tutorial.done_1", "tutorial.done_1_sub", "tutorial.step_6_pc", "tutorial.smith_ok", "tutorial.smith_fail", "tutorial.intro_1", "tutorial.intro_1_sub", "tutorial.intro_2", "tutorial.intro_2_sub"]
## Distância mínima (m) de um acampamento (do baú dele) para o monstro contar como "solto". Acampamento grande tem raio
## 13,5 m + 3 m de folga ([MUN-07]). Nos passos de caçar a linha só leva a monstros soltos.
const SOLO_MIN_DISTANCE: float = 20.0
## Já mostrou as dicas do mapa nesta sessão (ao entrar na Campina, passo [constant STEP_ATTACK]; não repete).
static var map_hint_seen: bool = false
## Já mostrou o quadrado de dicas do Ferreiro nesta sessão (abre uma vez; não repete a cada vez que a janela abre).
static var smith_hint_seen: bool = false
## A linha some quando o jogador chega a esta distância (m) do alvo.
const ARRIVED_DISTANCE: float = 3.0


## `true` se há tutorial em andamento neste passo.
static func is_active(step: int) -> bool:
	return step >= STEP_WALK and step < STEP_DONE


## Zona onde o passo acontece.
static func zone_for(step: int) -> String:
	return LOBBY_ZONE if step < STEP_FIELD else FIELD_ZONE


## Chance simulada da melhoria guiada, ou -1 fora dela (a tela do Ferreiro usa no lugar da chance real do item).
static func simulated_chance() -> float:
	if Network.instance != null and Network.instance.tutorial_step == STEP_UPGRADE:
		return SIMULATED_CHANCE
	return -1.0


## Serviço (NPC) que o passo pede para chegar perto, ou "" se não é de estação.
static func service_for(step: int) -> String:
	match step:
		STEP_SMITH, STEP_UPGRADE:
			return "blacksmith"
		STEP_ALCHEMY, STEP_CRAFT:
			return "alchemy"
	return ""


## Para onde a linha aponta (x, z em metros): a estação do passo, o portão para a zona certa, ou o monstro vivo mais
## perto. No passo de andar aponta o Ferreiro (primeiro destino). `null` = sem linha (sem alvo à vista ou já chegou).
## [param zone_id]: zona atual. [param own]: onde o jogador está. [param npcs]: NPCs/monstros da zona.
static func target_of(step: int, zone_id: String, own: Vector2, npcs: Array[PlayerState], exits: Array[ZoneExit], chests: Array[ChestInfo] = []) -> Variant:
	if not is_active(step):
		return null
	var wanted: String = zone_for(step)
	var point: Variant = null
	if zone_id != wanted:
		# Zona errada: o portão para a zona certa; sem ele (estou num mapa vizinho), o de volta ao lobby.
		point = _exit_point(exits, wanted)
		if point == null:
			point = _exit_point(exits, LOBBY_ZONE)
	elif step == STEP_FIELD:
		point = _exit_point(exits, FIELD_ZONE)
	elif step == STEP_WALK:
		point = _service_point(npcs, "blacksmith")
	elif not service_for(step).is_empty():
		point = _service_point(npcs, service_for(step))
	else:
		point = _nearest_monster(npcs, own, chests)
	if point == null:
		return null
	var target: Vector2 = point
	# Já chegou: sem linha (no passo da Bancada/Ferreiro o jogador fica ali para tocar no botão).
	if own.distance_to(target) <= ARRIVED_DISTANCE and step != STEP_FIELD:
		return null
	return target


static func _exit_point(exits: Array[ZoneExit], to: String) -> Variant:
	for exit: ZoneExit in exits:
		if exit.to == to and not exit.closed:
			return Vector2(exit.x, exit.z)
	return null


static func _service_point(npcs: Array[PlayerState], service: String) -> Variant:
	for npc: PlayerState in npcs:
		if npc.service == service:
			return Vector2(npc.x, npc.z)
	return null


## `true` se [param at] fica longe de todo acampamento (o baú marca o centro): monstro solto.
static func is_solo(at: Vector2, chests: Array[ChestInfo]) -> bool:
	for chest: ChestInfo in chests:
		if at.distance_to(Vector2(chest.x, chest.z)) < SOLO_MIN_DISTANCE:
			return false
	return true


## Monstro que a linha está seguindo (id do NPC; vazio = nenhum ainda). Fica o mesmo até ele morrer ou sumir da lista: passar
## perto de outro monstro não troca o foco da missão.
static var locked_monster_id: String = ""


## O monstro solto da missão: o que a linha já segue enquanto estiver vivo e à vista (mesmo que, perseguindo o jogador, já
## não esteja longe dos acampamentos); senão o vivo mais perto de
## [param own] (só quem o servidor marca como alvo: boneco de treino e monstros), que passa a ser o seguido.
static func _nearest_monster(npcs: Array[PlayerState], own: Vector2, chests: Array[ChestInfo]) -> Variant:
	var best: PlayerState = null
	var best_distance: float = INF
	for npc: PlayerState in npcs:
		if not npc.targetable or npc.ally or not npc.service.is_empty() or npc.dead or not npc.in_view:
			continue
		# O seguido vale onde estiver: ao ser atacado o monstro persegue o jogador e pode passar perto de um acampamento.
		if not locked_monster_id.is_empty() and npc.id == locked_monster_id:
			return Vector2(npc.x, npc.z)
		if not is_solo(Vector2(npc.x, npc.z), chests):
			continue
		var distance: float = own.distance_to(Vector2(npc.x, npc.z))
		if distance < best_distance:
			best_distance = distance
			best = npc
	if best == null:
		locked_monster_id = ""
		return null
	locked_monster_id = best.id
	return Vector2(best.x, best.z)
