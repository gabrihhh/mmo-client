class_name CharacterBodies
extends RefCounted
## Corpo do personagem → modelo 3D ([CharacterModel]). O corpo é escolhido uma vez na primeira entrada e vale para
## sempre ([INFRA-07], tela [CharacterSelect]); o servidor manda o de cada jogador no PlayerInfo.
## As cenas de jogador (local_player.tscn, remote_player.tscn) vêm com o masculino; [method swap] troca na entrada.

## Corpo → cena do modelo. ATENÇÃO: corpos = NPC_BODY_TYPES em mmo-server/src/net/protocol.ts (os de jogador e os
## de monstro: o zumbi, [JOGO-13], e um por mapa da grade, [JOGO-35]; os monstros usam as animações do zumbi, mesmo
## esqueleto voxel).
const SCENES: Dictionary[String, String] = {
	Protocol.BODY_MALE: "res://assets/characters/male/male_character.tscn",
	Protocol.BODY_FEMALE: "res://assets/characters/female/female_character.tscn",
	Protocol.BODY_ZOMBIE: "res://assets/characters/zombie/zombie_character.tscn",
	Protocol.BODY_PEASANT_ZOMBIE: "res://assets/characters/peasant_zombie/peasant_zombie_character.tscn",
	Protocol.BODY_SKELETON: "res://assets/characters/skeleton/skeleton_character.tscn",
	Protocol.BODY_GHOST: "res://assets/characters/ghost/ghost_character.tscn",
	Protocol.BODY_SWAMP_ZOMBIE: "res://assets/characters/swamp_zombie/swamp_zombie_character.tscn",
	Protocol.BODY_STONE_GOLEM: "res://assets/characters/stone_golem/stone_golem_character.tscn",
	Protocol.BODY_GRAVEDIGGER: "res://assets/characters/gravedigger/gravedigger_character.tscn",
	Protocol.BODY_BLOOD_KNIGHT: "res://assets/characters/blood_knight/blood_knight_character.tscn",
	Protocol.BODY_ROYAL_GUARD: "res://assets/characters/royal_guard/royal_guard_character.tscn",
}


## Cena do modelo de [param body] (corpo desconhecido = masculino).
static func scene_path(body: String) -> String:
	return SCENES.get(body, SCENES[Protocol.BODY_MALE])


## Cria o modelo de [param body].
static func instantiate(body: String) -> CharacterModel:
	return (load(scene_path(body)) as PackedScene).instantiate() as CharacterModel


## Troca [param current] (já na árvore) pelo modelo de [param body], no mesmo lugar, com o mesmo nome e transform.
## Devolve o modelo que ficou (o próprio [param current] se já for o certo).
static func swap(current: CharacterModel, body: String) -> CharacterModel:
	if current == null or current.scene_file_path == scene_path(body):
		return current
	var parent: Node = current.get_parent()
	var replacement: CharacterModel = instantiate(body)
	replacement.name = current.name
	replacement.transform = current.transform
	var index: int = current.get_index()
	parent.remove_child(current)
	current.queue_free()
	parent.add_child(replacement)
	parent.move_child(replacement, index)
	return replacement
