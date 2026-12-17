class_name HordeHud
extends Control
## Camada de tela da partida da Horda ([JOGO-42]): faixa do topo ("Horda N · monstros 14/20"), contagem grande no centro
## (5-4-3-2-1 antes da horda 1; 3-2-1 entre as hordas), aviso "Morto — assistindo" e a **votação** (hordas 5, 10, 15...: botões
## **Ficar** vermelho e **Sair** verde, 15 s, quem já votou). Só exibição e o voto: o servidor decide tudo
## ([HordeData.State]). A [Hud] cria e repassa o voto para o [Network].

## Votou [param choice] ([constant HordeData.VOTE_STAY] ou [constant HordeData.VOTE_LEAVE]).
signal voted(choice: String)

## Distância do topo da faixa (px; logo abaixo das barras de vida).
const BANNER_TOP_PX: float = 180.0
const STAY_COLOR: Color = Color(1.0, 0.55, 0.5)
const LEAVE_COLOR: Color = Color(0.55, 1.0, 0.55)
const DIM_COLOR: Color = Color(1, 1, 1, 0.75)

var _state: HordeData.State = null
var _banner: Label = null
var _countdown: Label = null
var _dead: Label = null
var _vote_panel: PanelContainer = null
var _vote_title: Label = null
var _vote_status: Label = null
var _stay: Button = null
var _leave: Button = null


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_banner = _big_label(32, BANNER_TOP_PX, BANNER_TOP_PX + 90.0)
	add_child(_banner)
	_countdown = _big_label(220, 0.0, 0.0)
	_countdown.set_anchors_preset(Control.PRESET_FULL_RECT)
	_countdown.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown.add_theme_constant_override("outline_size", 16)
	add_child(_countdown)
	_dead = _big_label(28, BANNER_TOP_PX + 100.0, BANNER_TOP_PX + 170.0)
	_dead.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5))
	add_child(_dead)
	_build_vote()
	I18n.changed().connect(_refresh)
	set_process(false)


## Rótulo grande centralizado com contorno (legível sobre o jogo).
func _big_label(font_size: int, top: float, bottom: float) -> Label:
	var label: Label = PixelMenuPanel.make_label("")
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_top = top
	label.offset_bottom = bottom
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _build_vote() -> void:
	_vote_panel = PanelContainer.new()
	_vote_panel.theme_type_variation = &"PixelPanel"
	_vote_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vote_panel.set_anchors_preset(Control.PRESET_CENTER)
	_vote_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_vote_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_vote_panel.custom_minimum_size = Vector2(640.0, 0.0)
	_vote_panel.visible = false
	add_child(_vote_panel)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	_vote_panel.add_child(column)
	_vote_title = PixelMenuPanel.make_label("")
	_vote_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_vote_title)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	column.add_child(row)
	_stay = PixelMenuPanel.make_button(I18n.t("horde.vote_stay"))
	_stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stay.add_theme_color_override("font_color", STAY_COLOR)
	_stay.modulate = Color(1.0, 0.75, 0.72)
	_stay.pressed.connect(_vote.bind(HordeData.VOTE_STAY))
	row.add_child(_stay)
	_leave = PixelMenuPanel.make_button(I18n.t("horde.vote_leave"))
	_leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leave.add_theme_color_override("font_color", LEAVE_COLOR)
	_leave.modulate = Color(0.75, 1.0, 0.75)
	_leave.pressed.connect(_vote.bind(HordeData.VOTE_LEAVE))
	row.add_child(_leave)
	_vote_status = PixelMenuPanel.make_label("", DIM_COLOR)
	_vote_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_vote_status)


## Liga/desliga a camada (só dentro da arena da Horda).
func set_active(on: bool) -> void:
	visible = on
	set_process(on)
	if not on:
		_state = null
	_refresh()


## Estado novo da partida.
func set_state(state: HordeData.State) -> void:
	_state = state
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


func _vote(choice: String) -> void:
	voted.emit(choice)
	# O servidor confirma no próximo estado; já marca para o toque não parecer ignorado.
	if _state != null:
		_state.my_vote = choice
		_refresh()


func _refresh() -> void:
	if _banner == null or not visible:
		return
	var state: HordeData.State = _state
	if state == null:
		_banner.text = I18n.t("hud.horde")
		_countdown.visible = false
		_dead.visible = false
		_vote_panel.visible = false
		return
	var seconds: int = state.seconds_now()
	match state.phase:
		HordeData.PHASE_LOADING:
			_banner.text = I18n.t("horde.loading", {"time": "%d:%02d" % [seconds / 60, seconds % 60]})
		HordeData.PHASE_COUNTDOWN:
			_banner.text = I18n.t("horde.banner_next", {"wave": state.wave})
		HordeData.PHASE_VOTE:
			_banner.text = I18n.t("horde.banner_vote", {"wave": state.wave})
		HordeData.PHASE_OVER:
			_banner.text = I18n.t("horde.over")
		_:
			_banner.text = I18n.t("horde.banner", {"wave": state.wave, "alive": state.monsters_alive, "total": state.monsters_total})
	_countdown.visible = state.phase == HordeData.PHASE_COUNTDOWN
	if _countdown.visible:
		_countdown.text = str(maxi(1, ceili((state.seconds_left * 1000.0 - (Time.get_ticks_msec() - state.received_ms)) / 1000.0)))
	var own_id: String = Network.instance.player_id if Network.instance != null else ""
	var dead: bool = state.is_dead(own_id) and state.phase != HordeData.PHASE_OVER
	_dead.visible = dead
	_dead.text = I18n.t("horde.dead")
	var voting: bool = state.phase == HordeData.PHASE_VOTE
	_vote_panel.visible = voting
	if voting:
		var voted_count: int = 0
		for member: HordeData.Member in state.members:
			if member.voted:
				voted_count += 1
		_vote_title.text = I18n.t("horde.vote_title", {"wave": state.wave, "n": seconds})
		_vote_status.text = I18n.t("horde.vote_status", {"n": voted_count, "max": state.members.size()})
		if not state.my_vote.is_empty():
			_vote_status.text += "\n" + I18n.t("horde.vote_mine_" + state.my_vote)
