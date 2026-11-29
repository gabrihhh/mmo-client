class_name CombatFeedback
extends RefCounted
## Regras da sensação do combate ([JOGO-30], skill game-feel): quanto cada evento treme a tela e quanto pausa as
## animações. Só decide números; quem aplica é a zona ([Zone._on_combat_event]): [IsometricCamera.add_trauma],
## [CharacterModel.freeze], [HitFeedback]. Tudo visual: o servidor continua decidindo o combate ([INFRA-09]).
##
## Tremor e pausa só quando a luta é MINHA (eu bati ou eu apanhei): a luta dos outros em volta mostra só clarão,
## recuo e número, sem sacudir a minha tela.

## Tremor (trauma, 0..1) — pequeno: meu golpe normal acertou.
const TRAUMA_MY_HIT: float = 0.12
## Médio: dei um crítico.
const TRAUMA_MY_CRIT: float = 0.35
## Médio: apanhei.
const TRAUMA_HIT_ME: float = 0.3
## Médio-forte: apanhei de uma vez pelo menos [constant HEAVY_HIT_RATIO] da minha vida máxima.
const TRAUMA_HIT_ME_HEAVY: float = 0.5
## Grande: golpe de chefe em mim.
const TRAUMA_BOSS_HIT_ME: float = 0.65
## Grande: derrotei alguém.
const TRAUMA_MY_KILL: float = 0.5
## Fração da vida máxima (0..1) que conta como golpe pesado.
const HEAVY_HIT_RATIO: float = 0.15
## Pausa nas animações (s) de um golpe meu normal e de um crítico/chefe. Curtas (< 0,15 s) para não parecer lag.
const FREEZE_SECONDS: float = 0.05
const FREEZE_BIG_SECONDS: float = 0.08


## Tremor de um dano. [param mine_source]/[param mine_target]: eu bati/eu apanhei; [param boss_source]: quem bateu
## é chefe; [param lost_ratio]: dano ÷ minha vida máxima. 0 = não treme.
static func damage_trauma(mine_source: bool, mine_target: bool, crit: bool, boss_source: bool, lost_ratio: float) -> float:
	var trauma: float = 0.0
	if mine_target:
		if boss_source:
			trauma = TRAUMA_BOSS_HIT_ME
		elif lost_ratio >= HEAVY_HIT_RATIO:
			trauma = TRAUMA_HIT_ME_HEAVY
		else:
			trauma = TRAUMA_HIT_ME
	if mine_source:
		trauma = maxf(trauma, TRAUMA_MY_CRIT if crit else TRAUMA_MY_HIT)
	return trauma


## Pausa nas animações de um dano (s; 0 = sem pausa). Golpe meu: sempre (maior no crítico). Golpe em mim: só
## crítico ou chefe (apanhar de vários monstros seguidos não pode travar o meu boneco a cada golpe).
static func freeze_seconds(mine_source: bool, mine_target: bool, crit: bool, boss_source: bool) -> float:
	var big: bool = crit or boss_source
	if mine_source:
		return FREEZE_BIG_SECONDS if big else FREEZE_SECONDS
	if mine_target and big:
		return FREEZE_BIG_SECONDS
	return 0.0
