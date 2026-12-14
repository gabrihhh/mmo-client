class_name KeyBindings
extends RefCounted
## Teclas do PC ([CLI-15]): a lista das ações que o jogador pode trocar na Configuração, as teclas padrão e as
## escolhidas (guardadas só neste aparelho, em [LocalSettings]). [method apply] grava tudo no [InputMap].
##
## Teclas fixas, que não entram aqui: setas (andar, além do WASD), Esc (voltar/Menu) e Enter do teclado numérico
## (chat). Mouse: clique esquerdo = ataque, botão direito = girar a câmera ([DesktopControls], [IsometricCamera]).
## As teclas são FÍSICAS (posição no teclado): WASD fica no mesmo lugar num teclado AZERTY.

## Uma ação que dá para trocar de tecla.
class Binding:
	extends RefCounted
	## Nome da ação no [InputMap].
	var action: StringName
	## Nome mostrado na Configuração, no idioma atual (`keys.<ação>`, [I18n]).
	var title: String:
		get:
			return I18n.t("keys.%s" % action) if I18n.has("keys.%s" % action) else _title
		set(value):
			_title = value
	var _title: String = ""
	## Tecla padrão (física).
	var default_key: Key

	func _init(action_name: StringName, binding_title: String, key: Key) -> void:
		action = action_name
		title = binding_title
		default_key = key


## Cartas de habilidade 1..6 ([JOGO-01]: 3 da arma + cabeça + peito + pés).
const CARDS: Array[StringName] = [&"card_1", &"card_2", &"card_3", &"card_4", &"card_5", &"card_6"]
## Cartas de consumível 1 e 2 ([JOGO-34]).
const CONSUMABLES: Array[StringName] = [&"consumable_1", &"consumable_2"]
## Abre o chat ([SOC-09]).
const OPEN_CHAT: StringName = &"open_chat"
## Voltar ao lobby ([MUN-08]).
const RECALL: StringName = &"recall_lobby"
## Atalhos das janelas do Menu ([Hud.toggle_shortcut]).
const OPEN_INVENTORY: StringName = &"open_inventory"
const OPEN_MAP: StringName = &"open_map"
const OPEN_PLAYERS: StringName = &"open_players"
const OPEN_FRIENDS: StringName = &"open_friends"
const OPEN_GUILD: StringName = &"open_guild"
## Atalhos de janela, na ordem da Configuração.
const SHORTCUTS: Array[StringName] = [OPEN_INVENTORY, OPEN_MAP, OPEN_PLAYERS, OPEN_FRIENDS, OPEN_GUILD]
## Voltar / abrir o Menu (Esc, fixo).
const BACK: StringName = &"desktop_back"


## Todas as ações trocáveis, na ordem em que aparecem na Configuração.
static func all() -> Array[Binding]:
	return [
		Binding.new(InputActions.MOVE_FORWARD, "", KEY_W),
		Binding.new(InputActions.MOVE_LEFT, "", KEY_A),
		Binding.new(InputActions.MOVE_BACK, "", KEY_S),
		Binding.new(InputActions.MOVE_RIGHT, "", KEY_D),
		Binding.new(CARDS[0], "Carta 1", KEY_1),
		Binding.new(CARDS[1], "Carta 2", KEY_2),
		Binding.new(CARDS[2], "Carta 3", KEY_3),
		Binding.new(CARDS[3], "Carta 4", KEY_Q),
		Binding.new(CARDS[4], "Carta 5", KEY_E),
		Binding.new(CARDS[5], "Carta 6", KEY_F),
		Binding.new(CONSUMABLES[0], "", KEY_C),
		Binding.new(CONSUMABLES[1], "", KEY_V),
		Binding.new(OPEN_CHAT, "Chat", KEY_ENTER),
		Binding.new(OPEN_INVENTORY, "", KEY_I),
		Binding.new(OPEN_MAP, "Mapa", KEY_M),
		Binding.new(OPEN_PLAYERS, "", KEY_P),
		Binding.new(OPEN_FRIENDS, "Amigos", KEY_O),
		Binding.new(OPEN_GUILD, "Guilda", KEY_G),
		Binding.new(RECALL, "", KEY_B),
	]


## Teclas extras que não mudam (andar pelas setas, chat pelo Enter do teclado numérico).
static func _fixed_extra(action: StringName) -> Array[Key]:
	match action:
		InputActions.MOVE_FORWARD:
			return [KEY_UP]
		InputActions.MOVE_LEFT:
			return [KEY_LEFT]
		InputActions.MOVE_BACK:
			return [KEY_DOWN]
		InputActions.MOVE_RIGHT:
			return [KEY_RIGHT]
		OPEN_CHAT:
			return [KEY_KP_ENTER]
	return []


## Tecla atual de [param action]: a escolhida na Configuração ou a padrão.
static func key_for(action: StringName) -> Key:
	for binding: Binding in all():
		if binding.action == action:
			return LocalSettings.bound_key(action, binding.default_key)
	return KEY_NONE


## Nome curto da tecla de [param action] para mostrar (ex.: "Q", "1", "Enter").
static func key_label(action: StringName) -> String:
	return label_of(key_for(action))


## Nome curto de [param key] ("Q", "1", "Enter", "Espaço").
static func label_of(key: Key) -> String:
	match key:
		KEY_NONE:
			return "—"
		KEY_SPACE:
			return I18n.t("keys.space")
		KEY_ENTER:
			return "Enter"
		KEY_TAB:
			return "Tab"
		KEY_SHIFT:
			return "Shift"
		KEY_CTRL:
			return "Ctrl"
		KEY_ALT:
			return "Alt"
	# Nome da tecla no layout do teclado do jogador (AZERTY: a posição do Q mostra "A"). Sem tela (testes), o nome
	# da posição física.
	if DisplayServer.get_name() == "headless":
		return OS.get_keycode_string(key)
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(key))


## Grava no [InputMap] a tecla de cada ação (as fixas também) e a do Esc. Pode ser chamado várias vezes: troca
## as teclas das ações que já existem.
static func apply() -> void:
	for binding: Binding in all():
		var keys: Array[Key] = [LocalSettings.bound_key(binding.action, binding.default_key)]
		keys.append_array(_fixed_extra(binding.action))
		_set_keys(binding.action, keys)
	_set_keys(BACK, [KEY_ESCAPE])


## Troca a tecla de [param action] por [param key]. Se outra ação usava essa tecla, ela fica com a tecla antiga de
## [param action] (troca as duas de lugar: nenhuma ação fica sem tecla e nenhuma tecla faz duas coisas).
static func rebind(action: StringName, key: Key) -> void:
	var old_key: Key = key_for(action)
	for binding: Binding in all():
		if binding.action != action and key_for(binding.action) == key:
			LocalSettings.set_bound_key(binding.action, old_key)
	LocalSettings.set_bound_key(action, key)
	apply()


## Volta todas as teclas para o padrão.
static func reset_all() -> void:
	LocalSettings.clear_bound_keys()
	apply()


## true se [param key] não pode ser escolhida (Esc é o voltar; teclas de sistema).
static func is_reserved(key: Key) -> bool:
	return key in [KEY_ESCAPE, KEY_META, KEY_PRINT, KEY_NONE, KEY_UNKNOWN]


static func _set_keys(action: StringName, keys: Array[Key]) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
	for key: Key in keys:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
