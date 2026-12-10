class_name ColosseumPanel
extends PixelMenuPanel
## Menu → "Coliseu" ([JOGO-28]): escolher o **modo** (1x1 / 2x2 / 3x3) e a **build** (um conjunto por slot: mão,
## cabeça, peito, pés; tocar troca o conjunto) e entrar/sair da fila. Mostra o papel que a mão dá (Curandeiro =
## healer, o resto = DPS; o 1x1 não aceita healer), o ranking em cada modo, os Pontos de Coliseu, quantos esperam
## em cada fila, as partidas premiadas hoje e o bloqueio (abandono/recusas). A fila só se entra nas pedras da praça
## (o servidor confere e recusa com aviso). Tudo vem do servidor ([ColosseumData.Info]).

## Abriu o painel: pede o estado ([method Network.send_colosseum_open]).
signal open_requested
## Entrar na fila do [param mode] com a [param build] (slot → conjunto).
signal queue_requested(mode: String, build: Dictionary[String, String])
## Sair da fila.
signal leave_requested

## Altura do painel (px).
const HEIGHT_PX: float = 1120.0
const DIM_COLOR: Color = Color(1, 1, 1, 0.7)
const GOLD_COLOR: Color = Color(1.0, 0.84, 0.3)
const WARN_COLOR: Color = Color(1.0, 0.55, 0.45)
const OK_COLOR: Color = Color(0.5, 1.0, 0.5)
## Papéis na tela.
const _ROLE_TEXT: Dictionary[String, String] = {"dps": "colosseum.role_dps", "healer": "colosseum.role_healer"}

var _info: ColosseumData.Info = null
var _mode: String = "1x1"
## Build escolhida (slot → conjunto); começa toda Mago.
var _build: Dictionary[String, String] = {"hand": "Mago", "head": "Mago", "chest": "Mago", "feet": "Mago"}
var _mode_buttons: Dictionary[String, Button] = {}
var _slot_buttons: Dictionary[String, Button] = {}
var _role: Label = null
var _status: Label = null
var _queue_button: Button = null
var _message: Label = null
var _loader: SkeletonLoader = null


func _init() -> void:
	super(HEIGHT_PX)
	set_title_key("hud.colosseum")
	# Conteúdo numa lista rolável: com os botões no tamanho mínimo de toque (88 px, [CLI-08]) não cabia na tela 9:16.
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	body.add_child(scroll)
	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)
	_status = PixelMenuPanel.make_label("", DIM_COLOR)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_status)
	# Até o estado chegar: esqueleto no lugar das linhas de ranking/fila (sem resposta: "Tentar de novo").
	_loader = SkeletonLoader.new(SkeletonLoader.Layout.KEY_VALUE, 2)
	_loader.retry_pressed.connect(open_requested.emit)
	content.add_child(_loader)
	var modes: HBoxContainer = HBoxContainer.new()
	modes.add_theme_constant_override("separation", 12)
	for mode: String in ColosseumData.MODES:
		var button: Button = PixelMenuPanel.make_tab(mode)
		button.pressed.connect(_set_mode.bind(mode))
		modes.add_child(button)
		_mode_buttons[mode] = button
	content.add_child(modes)
	var build_hint: Label = PixelMenuPanel.make_label("", DIM_COLOR)
	I18n.bind(build_hint, "colosseum.build_hint")
	content.add_child(build_hint)
	for slot: String in ColosseumData.SLOTS:
		var button: Button = PixelMenuPanel.make_button("", true)
		button.pressed.connect(_next_set.bind(slot))
		content.add_child(button)
		_slot_buttons[slot] = button
	_role = PixelMenuPanel.make_label("", GOLD_COLOR)
	_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_role)
	_queue_button = PixelMenuPanel.make_button(I18n.t("colosseum.join"))
	# Entrar/sair da fila vai ao servidor: toque duplo entraria e sairia na hora.
	UiFx.guard(_queue_button)
	_queue_button.pressed.connect(_on_queue_pressed)
	content.add_child(_queue_button)
	_message = PixelMenuPanel.make_label("", OK_COLOR)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_message)
	var rules: Label = PixelMenuPanel.make_label("", DIM_COLOR)
	I18n.bind(rules, "colosseum.rules")
	content.add_child(rules)
	I18n.changed().connect(_refresh)
	_refresh()
	visibility_changed.connect(func() -> void:
		if visible:
			_message.text = ""
			open_requested.emit())


## Estado novo vindo do servidor (ranking, fila, bloqueio).
func show_info(info: ColosseumData.Info) -> void:
	_info = info
	if not info.queued.is_empty():
		_mode = info.queued
	_refresh()


## Aviso curto embaixo do botão (recusa do servidor, partida que caiu...).
func show_message(text: String, warning: bool = true) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", WARN_COLOR if warning else OK_COLOR)


## Papel da build atual: a mão decide.
func _role_id() -> String:
	return "healer" if _build["hand"] == ColosseumData.HEALER_SET else "dps"


func _set_mode(mode: String) -> void:
	if _info != null and not _info.queued.is_empty():
		return
	_mode = mode
	_message.text = ""
	_refresh()


## Troca o conjunto do [param slot] pelo próximo da lista.
func _next_set(slot: String) -> void:
	if _info != null and not _info.queued.is_empty():
		return
	var index: int = ColosseumData.SETS.find(_build[slot])
	_build[slot] = ColosseumData.SETS[(index + 1) % ColosseumData.SETS.size()]
	_message.text = ""
	_refresh()


func _on_queue_pressed() -> void:
	if _info != null and not _info.queued.is_empty():
		leave_requested.emit()
		return
	if _mode == "1x1" and _role_id() == "healer":
		show_message(I18n.t("colosseum.no_healer_1x1"))
		return
	var build: Dictionary[String, String] = _build.duplicate()
	queue_requested.emit(_mode, build)


func _refresh() -> void:
	var queued: bool = _info != null and not _info.queued.is_empty()
	for mode: String in _mode_buttons:
		var waiting: int = 0 if _info == null else _info.waiting.get(mode, 0)
		var rating: int = 0 if _info == null else _info.rating.get(mode, 0)
		PixelMenuPanel.mark_tab(_mode_buttons[mode], mode == _mode)
		_mode_buttons[mode].tooltip_text = I18n.t("colosseum.mode_tooltip", {"rating": rating, "n": waiting})
		_mode_buttons[mode].disabled = queued and mode != _mode
	for slot: String in _slot_buttons:
		_slot_buttons[slot].text = "%s: %s" % [ColosseumData.slot_name(slot), I18n.set_name(_build[slot])]
		_slot_buttons[slot].disabled = queued
	var role: String = _role_id()
	_role.text = I18n.t("colosseum.role", {"role": I18n.t(_ROLE_TEXT.get(role, "colosseum.role_dps"))})
	if _mode == "1x1" and role == "healer":
		_role.text += " " + I18n.t("colosseum.no_healer_tag")
	_queue_button.text = I18n.t("colosseum.leave_queue") if queued else I18n.t("colosseum.join")
	_loader.visible = _info == null
	_status.visible = _info != null
	if _info == null:
		_loader.restart()
		return
	var lines: Array[String] = []
	lines.append(I18n.t("colosseum.rating_line", {"mode": _mode, "rating": _info.rating.get(_mode, 0), "points": _info.points}))
	lines.append(I18n.t("colosseum.queue_line", {"mode": _mode, "n": _info.waiting.get(_mode, 0), "today": _info.rewards_today, "max": _info.rewards_limit}))
	if queued:
		lines.append(I18n.t("colosseum.searching", {"mode": _info.queued}))
	if _info.ban_seconds > 0:
		lines.append(I18n.t("colosseum.blocked", {"n": ceili(_info.ban_seconds / 60.0)}))
	_status.text = "\n".join(lines)
