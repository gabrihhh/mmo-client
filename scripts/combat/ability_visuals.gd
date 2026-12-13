class_name AbilityVisuals
extends RefCounted
## Como cada habilidade aparece ([JOGO-08]): animação do personagem, cor dos efeitos e projétil visual.
##
## Regra (dano, alcance, tempo) é do servidor; aqui é só o visual. Habilidade nova: uma linha em cada tabela
## que fizer sentido (sem linha = animação "cast_forward" e cor padrão).
## ATENÇÃO: ids de habilidade vêm de mmo-server/src/items/catalog.ts; animações de CharacterAnimator.HIT_TIMES.

## Habilidade → animação do personagem (por tipo de arma no ataque simples; cardápio genérico nas cartas).
const ANIMATIONS: Dictionary[String, String] = {
	"punch": "attack_punch",
	# Conjunto do Mago
	"arcane_attack": "attack_staff",
	"ice_lance": "cast_forward",
	"arcane_nova": "cast_up",
	"starfall": "cast_up",
	"meditation": "buff",
	"arcane_barrier": "buff",
	"blink": "cast_up",
	# Conjunto do Cavaleiro
	"knight_attack": "attack_greatsword",
	"line_cleave": "heavy_strike",
	"heroic_charge": "dash",
	"challenge": "heavy_strike",
	"rallying_cry": "buff",
	"steel_wall": "buff",
	"iron_stance": "buff",
	# Conjunto do Atirador (besta: tiros como o cajado, para a frente)
	"crossbow_attack": "shoot_rifle",
	"piercing_bolt": "shoot_rifle",
	"bolt_rain": "cast_up",
	"quick_shot": "shoot_rifle",
	"bandage": "buff",
	"leather_guard": "buff",
	"roll": "dash",
	# Conjunto do Assassino
	"dagger_attack": "attack_daggers",
	"shadow_leap": "dash",
	"backstab": "attack_daggers",
	"blade_flurry": "spin",
	"evasion": "buff",
	"smoke_veil": "buff",
	"shadow_step": "buff",
	# Conjunto do Curandeiro (cura em aliado = magia para a frente, [JOGO-09])
	"tome_attack": "cast_heal",
	"greater_heal": "cast_heal",
	"healing_circle": "cast_up",
	"holy_shield": "cast_heal",
	"grace": "buff",
	"aegis": "cast_up",
	"light_steps": "buff",
	# Monstros ([JOGO-18], MONSTER_ABILITIES no servidor): zumbi bate com a mão / cospe; chefe murro e o golpe
	# especial de cada um ([JOGO-36]).
	"zombie_punch": "attack_punch",
	"zombie_bash": "heavy_strike",
	"zombie_spit": "cast_forward",
	"acid_glob": "cast_forward",
	"boss_smash": "attack_punch",
	"farmer_hoe": "heavy_strike",
	"bone_rain": "cast_up",
	"wail_scream": "cast_up",
	"slime_wave": "cast_forward",
	"boulder_throw": "cast_forward",
	"shovel_spin": "spin",
	"blood_thrust": "heavy_strike",
	"king_wrath": "heavy_strike",
}
## Habilidades de teleporte: o personagem some e reaparece no ponto, sem investida ([TeleportFx]).
const TELEPORTS: Array[String] = ["blink"]
## Cor dos efeitos (projétil, aviso no chão).
const COLORS: Dictionary[String, Color] = {
	"arcane_attack": Color(0.6, 0.5, 1.0),
	"ice_lance": Color(0.6, 0.95, 1.0),
	"arcane_nova": Color(0.85, 0.4, 1.0),
	"starfall": Color(1.0, 0.9, 0.4),
	"meditation": Color(0.5, 0.9, 1.0),
	"arcane_barrier": Color(0.75, 0.5, 1.0),
	"blink": Color(0.7, 0.55, 1.0),
	"line_cleave": Color(0.9, 0.95, 1.0),
	"challenge": Color(1.0, 0.4, 0.25),
	"rallying_cry": Color(0.5, 0.75, 1.0),
	"steel_wall": Color(0.8, 0.85, 0.95),
	"iron_stance": Color(1.0, 0.85, 0.4),
	"crossbow_attack": Color(0.75, 0.95, 0.5),
	"piercing_bolt": Color(0.6, 1.0, 0.4),
	"bolt_rain": Color(0.85, 0.95, 0.6),
	"quick_shot": Color(1.0, 0.95, 0.5),
	"bandage": Color(0.4, 1.0, 0.45),
	"leather_guard": Color(0.6, 0.85, 0.5),
	"backstab": Color(0.8, 0.3, 1.0),
	"blade_flurry": Color(0.7, 0.35, 0.9),
	"evasion": Color(1.0, 0.85, 0.4),
	"smoke_veil": Color(0.55, 0.5, 0.65),
	"tome_attack": Color(1.0, 0.95, 0.6),
	"greater_heal": Color(0.4, 1.0, 0.45),
	"healing_circle": Color(0.5, 1.0, 0.55),
	"holy_shield": Color(1.0, 0.9, 0.5),
	"grace": Color(1.0, 0.85, 0.4),
	"aegis": Color(1.0, 0.9, 0.55),
	"zombie_bash": Color(0.65, 0.85, 0.45),
	"zombie_spit": Color(0.55, 0.85, 0.2),
	"acid_glob": Color(0.5, 0.95, 0.2),
	"boss_smash": Color(0.8, 0.5, 1.0),
	"farmer_hoe": Color(0.85, 0.65, 0.3),
	"bone_rain": Color(0.95, 0.92, 0.8),
	"wail_scream": Color(0.6, 0.85, 1.0),
	"slime_wave": Color(0.45, 0.8, 0.25),
	"boulder_throw": Color(0.7, 0.62, 0.5),
	"shovel_spin": Color(0.75, 0.6, 0.45),
	"blood_thrust": Color(0.95, 0.15, 0.15),
	"king_wrath": Color(1.0, 0.8, 0.2),
}
const DEFAULT_COLOR: Color = Color(1.0, 0.85, 0.5)
## Ataque simples do jogador ([JOGO-05]): sai na hora, então a animação toca rápida para o momento do golpe cair a
## estes segundos do toque (não no fim do tempo de execução, como num lançamento).
const INSTANT_HIT_SECONDS: float = 0.15
## Golpes corpo a corpo com clarão no momento do golpe: alcance do clarão (m). Negativo = anel inteiro (ao redor).
const SLASH_REACH: Dictionary[String, float] = {
	"punch": 1.1,
	"knight_attack": 1.9,
	"line_cleave": 3.0,
	"challenge": -6.0,
	"dagger_attack": 1.5,
	"backstab": 1.8,
	"blade_flurry": -2.5,
	"zombie_punch": 1.2,
	"zombie_bash": 3.2,
	"boss_smash": 2.2,
	"farmer_hoe": 6.0,
	"wail_scream": -6.5,
	"shovel_spin": 4.0,
	"blood_thrust": 9.0,
	"king_wrath": -7.0,
}
## Magias que acendem um brilho na mão durante o lançamento (mostra aos outros que vem coisa aí).
const CAST_GLOW: Array[String] = [
	"ice_lance", "arcane_nova", "starfall", "meditation", "arcane_barrier",
	"bandage", "tome_attack", "greater_heal", "healing_circle", "holy_shield", "aegis",
]
## Habilidades de alvo com projétil só visual: tempo de voo (s). Ele sai de modo a chegar junto com o dano.
## Reserva: o tempo de verdade vem do servidor no `cast_start.release` (AbilityDef.releaseTime em
## mmo-server/src/items/catalog.ts); manter igual.
const HOMING_FLIGHT: Dictionary[String, float] = {
	"quick_shot": 0.1,
}


## Som do golpe/magia por animação ([SoundPlayer], [CLI-17]): animação → nome do som. Sem entrada = sem som. Toca quando
## a habilidade SAI (no fim do lançamento), não ao tocar no botão ([method Zone._on_cast_start]).
const SOUNDS: Dictionary[String, String] = {
	"attack_greatsword": "swing_heavy",
	"heavy_strike": "swing_heavy",
	"attack_punch": "swing_heavy",
	"attack_daggers": "swing_light",
	"spin": "swing_light",
	"dash": "dash",
	"shoot_rifle": "shot_bolt",
	"attack_staff": "cast_magic",
	"cast_forward": "cast_magic",
	"cast_up": "cast_big",
	"cast_heal": "cast_heal",
	"buff": "buff",
}
## Nome do som de [param ability_id] ("" = nenhum), pela animação dele.
static func sound(ability_id: String) -> String:
	return SOUNDS.get(ANIMATIONS.get(ability_id, ""), "")


## true se [param ability_id] é um teleporte (some e aparece, sem investida).
static func is_teleport(ability_id: String) -> bool:
	return ability_id in TELEPORTS


## Animação do personagem para [param ability_id].
static func animation(ability_id: String) -> String:
	return ANIMATIONS.get(ability_id, "cast_forward")


## Cor dos efeitos de [param ability_id].
static func color(ability_id: String) -> Color:
	return COLORS.get(ability_id, DEFAULT_COLOR)


## Alcance (m) do clarão do golpe de [param ability_id]; 0 = não tem; negativo = anel inteiro.
static func slash_reach(ability_id: String) -> float:
	return SLASH_REACH.get(ability_id, 0.0)


## true se [param ability_id] acende o brilho na mão durante o lançamento.
static func has_cast_glow(ability_id: String) -> bool:
	return ability_id in CAST_GLOW


## Tempo de voo (s) do projétil visual de [param ability_id]; 0 = não tem.
static func homing_flight(ability_id: String) -> float:
	return HOMING_FLIGHT.get(ability_id, 0.0)
