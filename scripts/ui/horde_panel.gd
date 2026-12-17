class_name HordePanel
extends PixelMenuPanel
## Menu → Eventos → "Horda" ([JOGO-42]): entrar na fila (sozinho ou com o grupo inteiro, só o líder) e sair dela. Explica as
## regras em poucas linhas e mostra quantos esperam e se alguém do grupo não pode entrar. A fila só se entra no lobby
## (o servidor confere e recusa com aviso). Tudo vem do servidor ([HordeData.Info]).

## Abriu o painel: pede o estado ([method HordeClient.send_open]).
signal open_requested
## Entrar na fila.
signal queue_requested
## Sair da fila.
signal leave_requested

## Altura do painel (px).
const HEIGHT_PX: float = 980.0
const DIM_COLOR: Color = Color(1, 1, 1, 0.7)
const WARN_COLOR: Color = Color(1.0, 0.55, 0.45)
const OK_COLOR: Color = Color(0.5, 1.0, 0.5)

var _info: HordeData.Info = null
var _status: Label = null
var _group_note: Label = null
var _queue_button: Button = null
var _message: Label = null
var _loader: SkeletonLoader = null
## Meu grupo (para o aviso de quem puxa a fila); null = solo.
var _group: GroupState = null
var _own_id: String = ""


func _init() -> void:
	super(HEIGHT_PX)
	set_title_key("hud.horde")
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	body.add_child(scroll)
	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)
	_status = PixelMenuPanel.make_label("", DIM_COLOR)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_status)
	_loader = SkeletonLoader.new(SkeletonLoader.Layout.KEY_VALUE, 2)
	_loader.retry_pressed.connect(open_requested.emit)
	content.add_child(_loader)
	_group_note = PixelMenuPanel.make_label("", DIM_COLOR)
	_group_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_group_note)
	_queue_button = PixelMenuPanel.make_button(I18n.t("horde.join"))
	# Entrar/sair da fila vai ao servidor: toque duplo entraria e sairia na hora.
	UiFx.guard(_queue_button)
	_queue_button.pressed.connect(_on_queue_pressed)
	content.add_child(_queue_button)
	_message = PixelMenuPanel.make_label("", OK_COLOR)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(_message)
	var rules: Label = PixelMenuPanel.make_label("", DIM_COLOR)
	I18n.bind(rules, "horde.rules")
	content.add_child(rules)
	I18n.changed().connect(_refresh)
	_refresh()
	visibility_changed.connect(func() -> void:
		if visible:
			_message.text = ""
			open_requested.emit())


## Estado novo vindo do servidor (fila e quantos esperam).
func show_info(info: HordeData.Info) -> void:
	_info = info
	_refresh()


## Meu grupo mudou (ou saí dele): o aviso de quem puxa a fila acompanha.
func set_group(group: GroupState, own_id: String) -> void:
	_group = group
	_own_id = own_id
	_refresh()


## Aviso curto embaixo do botão (recusa do servidor, partida que caiu...).
func show_message(text: String, warning: bool = true) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", WARN_COLOR if warning else OK_COLOR)


func _queued() -> bool:
	return _info != null and _info.queued


func _on_queue_pressed() -> void:
	if _queued():
		leave_requested.emit()
	else:
		queue_requested.emit()


func _refresh() -> void:
	_queue_button.text = I18n.t("horde.leave_queue") if _queued() else I18n.t("horde.join")
	var in_group: bool = _group != null and _group.members.size() > 1
	var leader: bool = in_group and _group.leader_id == _own_id
	if not in_group:
		_group_note.text = I18n.t("horde.solo")
	elif leader:
		_group_note.text = I18n.t("horde.group_leader", {"n": _group.members.size()})
	else:
		_group_note.text = I18n.t("horde.group_member")
	# Membro de grupo que não é o líder não puxa a fila (o servidor recusaria).
	_queue_button.disabled = in_group and not leader and not _queued()
	_loader.visible = _info == null
	_status.visible = _info != null
	if _info == null:
		_loader.restart()
		return
	var lines: Array[String] = [I18n.t("horde.queue_line", {"n": _info.waiting})]
	if _info.queued:
		lines.append(I18n.t("horde.searching"))
	_status.text = "\n".join(lines)
