class_name DesktopControls
extends Node
## Mouse e teclado no PC ([CLI-15]); criado pela [Zone] só quando [method InputActions.is_desktop]. Andar (WASD) é
## lido pelo [LocalPlayer]; girar a câmera (botão direito) pela [IsometricCamera]. Aqui:
##
## - **Ataque simples**: clique esquerdo no mundo (fora da HUD). Cartas: teclas de [KeyBindings] (1, 2, 3, Q, E, F).
##   A mira é o **mouse** (o chão debaixo dele). Apertar e soltar rápido (até [constant HOLD_SECONDS]) = sai na hora,
##   sem prévia; **segurar** = mostra a prévia seguindo o mouse e **soltar** lança ([CombatController]). Com
##   Configuração → Jogo → "Segurar habilidade" = Repetir ([method LocalSettings.hold_repeat]): sem prévia; sai na
##   hora ao apertar e, **enquanto segurar**, repete assim que a anterior acaba ([method CombatController.can_repeat]).
## - Consumíveis (C, V), chat (Enter), atalhos de janela (I, M, P, O, G) e **Esc** (fecha a janela aberta; sem nada
##   aberto, abre o Menu).
## Com uma janela aberta, o mundo não recebe clique nem tecla de combate (o Esc continua valendo). Digitando num campo
## de texto, nenhuma tecla daqui vale.

## Apertado por mais que isto (s) = segurar (mostra a prévia); menos = toque rápido (sai na hora).
const HOLD_SECONDS: float = 0.2
## Nada apertado.
const NONE: int = -2
## Repetindo uma CARTA: espera mínima (ms) entre duas tentativas (recusa do servidor, "sem alvo"... não vira rajada de avisos).
const REPEAT_CARD_GAP_MS: int = 300

var _player: LocalPlayer = null
var _hud: Hud = null
var _combat: CombatController = null
## O que está apertado agora: [constant NONE], [constant CombatController.ATTACK_SLOT] ou a carta 0..5. Um por vez:
## apertar outro desiste do anterior.
var _held_slot: int = NONE
## Instante (ms) em que [member _held_slot] foi apertado.
var _held_since_ms: int = 0
## true depois de passar de [constant HOLD_SECONDS]: a prévia está na tela.
var _aiming: bool = false
## "Segurar habilidade" = Repetir: instante (ms) a partir do qual a próxima carta pode ser repetida.
var _next_repeat_ms: int = 0


## Liga no jogador, na HUD e no combate. Chamar uma vez, depois de adicionar à árvore.
func setup(player: LocalPlayer, hud: Hud, combat: CombatController) -> void:
	_player = player
	_hud = hud
	_combat = combat


## Esc digitando (chat, busca...): o campo de texto pegaria a tecla antes do [method _unhandled_input]; aqui solta o
## cursor e faz o voltar (fecha a janela).
func _input(event: InputEvent) -> void:
	if _hud == null or not (event is InputEventKey) or not InputActions.is_typing():
		return
	if event.is_action_pressed(KeyBindings.BACK, false, true):
		get_viewport().gui_release_focus()
		_hud.desktop_back()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _hud == null:
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			if _can_fight():
				_press(CombatController.ATTACK_SLOT)
				get_viewport().set_input_as_handled()
		elif _held_slot == CombatController.ATTACK_SLOT:
			_release()
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey) or InputActions.is_typing():
		return
	if event.is_action_pressed(KeyBindings.BACK, false, true):
		_cancel()
		_hud.desktop_back()
		get_viewport().set_input_as_handled()
		return
	for i: int in range(KeyBindings.CARDS.size()):
		var action: StringName = KeyBindings.CARDS[i]
		if event.is_action_pressed(action, false, true):
			if _can_fight():
				_press(i)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_released(action, true) and _held_slot == i:
			_release()
			get_viewport().set_input_as_handled()
			return
	if event.is_echo() or not event.is_pressed():
		return
	for i: int in range(KeyBindings.CONSUMABLES.size()):
		if event.is_action_pressed(KeyBindings.CONSUMABLES[i], false, true):
			if not _hud.is_any_panel_open():
				_hud.press_consumable(i)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(KeyBindings.OPEN_CHAT, false, true):
		if not _hud.is_any_panel_open():
			_cancel()
			_hud.open_chat()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(KeyBindings.RECALL, false, true):
		if not _hud.is_any_panel_open():
			_cancel()
			_hud.press_recall()
		get_viewport().set_input_as_handled()
		return
	for action: StringName in KeyBindings.SHORTCUTS:
		if event.is_action_pressed(action, false, true):
			_cancel()
			_hud.toggle_shortcut(action)
			get_viewport().set_input_as_handled()
			return


func _process(_delta: float) -> void:
	if _held_slot == NONE:
		return
	if not _can_fight():
		_cancel()
		return
	if LocalSettings.hold_repeat():
		_repeat_held()
		return
	if not _aiming and Time.get_ticks_msec() - _held_since_ms >= int(HOLD_SECONDS * 1000.0):
		_aiming = true
	if _aiming:
		_combat.aim_at_point(_held_slot, mouse_ground_point())


func _notification(what: int) -> void:
	# A janela do jogo perdeu o foco (Alt+Tab): a tecla pode soltar sem o evento chegar.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel()


## Pode atacar/usar carta agora? (nenhuma janela aberta e o combate já ligado.)
func _can_fight() -> bool:
	return _combat != null and _player != null and not _hud.is_any_panel_open()


func _press(slot: int) -> void:
	if _held_slot != NONE:
		_cancel()
	_held_slot = slot
	_held_since_ms = Time.get_ticks_msec()
	_aiming = false
	_next_repeat_ms = 0
	# Repetir: sai já ao apertar (o resto é o [method _process]).
	if LocalSettings.hold_repeat():
		_repeat_held()


## "Segurar habilidade" = Repetir: lança de novo o que está apertado, mirando no mouse, assim que a anterior acaba.
func _repeat_held() -> void:
	var now: int = Time.get_ticks_msec()
	if now < _next_repeat_ms or not _combat.can_repeat(_held_slot):
		return
	if _held_slot != CombatController.ATTACK_SLOT:
		_next_repeat_ms = now + REPEAT_CARD_GAP_MS
	_combat.tap_at_point(_held_slot, mouse_ground_point())


## Soltou: segurando = lança onde a prévia está; rápido = sai na hora na direção do mouse.
func _release() -> void:
	var slot: int = _held_slot
	var was_aiming: bool = _aiming
	_held_slot = NONE
	_aiming = false
	# Repetir: já lançou enquanto segurava; soltar não lança mais nada.
	if LocalSettings.hold_repeat():
		return
	if was_aiming:
		_combat.release_at_point(slot, mouse_ground_point())
	else:
		_combat.tap_at_point(slot, mouse_ground_point())


## Desiste do que estava apertado, sem lançar.
func _cancel() -> void:
	if _aiming and _combat != null:
		_combat.cancel_aim()
	_held_slot = NONE
	_aiming = false


## Ponto do chão (na altura dos pés do personagem) debaixo do mouse. Mouse acima do horizonte: um ponto bem longe na
## direção dele (as cartas puxam para dentro do alcance).
func mouse_ground_point() -> Vector3:
	var camera: IsometricCamera = _player.get_camera()
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var origin: Vector3 = camera.project_ray_origin(mouse)
	var direction: Vector3 = camera.project_ray_normal(mouse)
	var ground_y: float = _player.global_position.y
	if direction.y < -0.001:
		return origin + direction * ((ground_y - origin.y) / direction.y)
	var flat: Vector3 = Vector3(direction.x, 0.0, direction.z)
	return _player.global_position + (flat.normalized() if flat.length() > 0.001 else _player.get_facing()) * 100.0
