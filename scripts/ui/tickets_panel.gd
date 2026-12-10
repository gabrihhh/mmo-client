class_name TicketsPanel
extends PixelMenuPanel
## Menu → "Tickets" ([SOC-10]; só no celular: no PC/Mac o suporte é o da Steam). O jogador relata um **bug** ou dá
## uma **ideia** (tipo + título curto + descrição); no máximo 3 abertos/em andamento ao mesmo tempo. A equipe
## (moderador/admin, [member Network.is_staff]) responde uma vez só e o ticket fecha; fechado continua na lista por 7
## dias e depois some.
##
## Telas: **lista** (os meus, com "Novo ticket" e "Abertos: N de 3"), **novo** (formulário), **ficha** (texto e, se
## fechado, a resposta) e, só para a equipe, a aba **Todos** (lista de todos; a ficha mostra quem abriu, aparelho,
## versão, mapa e posição, e tem "Marcar em andamento" e "Responder e fechar"). "Voltar" sobe uma tela; na primeira, a
## [Hud] volta ao Menu ([method go_back]).

## Pediu a lista dos meus tickets.
signal list_requested
## Pediu a lista de todos (equipe).
signal staff_list_requested
## Enviou um ticket novo ([param kind] = [constant TicketInfo.KIND_BUG] / [constant TicketInfo.KIND_IDEA]).
signal create_requested(kind: String, title: String, text: String)
## Equipe: marcar em andamento / fechar com a resposta final.
signal progress_requested(ticket_id: String)
signal close_requested(ticket_id: String, reply: String)

## Altura do painel (px).
const HEIGHT_PX: float = 1100.0
## Altura dos campos de várias linhas (descrição e resposta), px.
const TEXT_BOX_PX: float = 240.0
## Cores do estado na lista.
const STATUS_COLORS: Dictionary[String, Color] = {
	TicketInfo.STATUS_OPEN: Color(1, 0.85, 0.6),
	TicketInfo.STATUS_IN_PROGRESS: Color(0.55, 0.8, 1.0),
	TicketInfo.STATUS_CLOSED: Color(0.55, 0.9, 0.55),
}

enum Screen { LIST, FORM, DETAIL, STAFF, STAFF_DETAIL }

var _screen: Screen = Screen.LIST
## Da equipe (moderador/admin): mostra a aba "Todos".
var _staff: bool = false
var _tabs: PixelTabBar = null
## Uma caixa por tela (só a da tela atual aparece).
var _list_box: VBoxContainer = null
var _form_box: VBoxContainer = null
var _detail_box: VBoxContainer = null
var _staff_box: VBoxContainer = null
## Lista: "Abertos: N de 3", "Novo ticket" e os itens.
var _slots_label: Label = null
var _new_button: Button = null
var _list: VBoxContainer = null
var _staff_list: VBoxContainer = null
## Formulário.
var _kind: String = TicketInfo.KIND_BUG
var _kind_buttons: Dictionary[String, Button] = {}
var _title_field: LineEdit = null
var _text_field: TextEdit = null
var _count_label: Label = null
var _send_button: Button = null
## Últimas listas recebidas e o ticket aberto na ficha.
var _mine: Array[TicketInfo] = []
var _all: Array[TicketInfo] = []
var _open_count: int = 0
var _max_open: int = 3
var _current: TicketInfo = null
## Esqueletos enquanto a lista não chega.
var _list_loader: SkeletonLoader = null
var _staff_loader: SkeletonLoader = null


func _init() -> void:
	super(HEIGHT_PX)
	set_title(I18n.t("tickets.title"))
	I18n.changed().connect(_on_language_changed)
	_tabs = PixelTabBar.new(PixelTabBar.Level.MAIN)
	I18n.bind(_tabs.add_tab("mine", I18n.t("tickets.mine")), "tickets.mine")
	I18n.bind(_tabs.add_tab("staff", I18n.t("tickets.all")), "tickets.all")
	_tabs.tab_selected.connect(_on_tab)
	body.add_child(_tabs)
	_build_list()
	_build_form()
	_detail_box = _add_screen_box()
	_build_staff()
	set_staff(false)
	visibility_changed.connect(func() -> void:
		if visible:
			_show(Screen.STAFF if _screen in [Screen.STAFF, Screen.STAFF_DETAIL] else Screen.LIST))


## Liga/desliga a aba "Todos" (só a equipe vê).
func set_staff(staff: bool) -> void:
	_staff = staff
	_tabs.set_tab_visible("staff", staff)
	_tabs.visible = staff and _screen in [Screen.LIST, Screen.STAFF]
	if not staff and _screen in [Screen.STAFF, Screen.STAFF_DETAIL]:
		_screen = Screen.LIST


## Chegou a lista dos meus tickets.
func show_mine(tickets: Array[TicketInfo], open: int, max_open: int) -> void:
	_mine = tickets
	_open_count = open
	_max_open = max_open
	_list_loader.visible = false
	_slots_label.text = I18n.t("tickets.open_count", {"n": open, "max": max_open})
	_new_button.disabled = open >= max_open
	_new_button.text = I18n.t("tickets.new") if open < max_open else I18n.t("tickets.limit", {"max": max_open})
	_fill(_list, tickets, false, I18n.t("tickets.empty"))
	_refresh_current(tickets)


## Chegou a lista de todos (equipe).
func show_all(tickets: Array[TicketInfo]) -> void:
	_all = tickets
	_staff_loader.visible = false
	_fill(_staff_list, tickets, true, I18n.t("tickets.queue_empty"))
	_refresh_current(tickets)


## O servidor confirmou: ticket enviado volta para a lista; atendimento da equipe redesenha a ficha (a lista nova vem
## logo depois).
func on_result(action: String) -> void:
	if action == "create" and _screen == Screen.FORM:
		_title_field.text = ""
		_text_field.text = ""
		_show(Screen.LIST)
	elif action == "close" and _screen == Screen.STAFF_DETAIL:
		_show(Screen.STAFF)


## Vai direto para a aba "Todos" (só equipe).
func open_staff() -> void:
	if _staff:
		_show(Screen.STAFF)


## Vai direto para o formulário de ticket novo (se ainda há vaga).
func open_form() -> void:
	if _open_count < _max_open:
		_show(Screen.FORM)


## "Voltar": uma tela para trás; `false` = já estava na primeira (a [Hud] volta ao Menu).
func go_back() -> bool:
	match _screen:
		Screen.FORM, Screen.DETAIL:
			_show(Screen.LIST)
			return true
		Screen.STAFF_DETAIL:
			_show(Screen.STAFF)
			return true
	return false


# --- Montagem ---

func _add_screen_box() -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(box)
	return box


func _build_list() -> void:
	_list_box = _add_screen_box()
	_slots_label = PixelMenuPanel.make_label("", PixelMenuPanel.MUTED_COLOR)
	_slots_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_list_box.add_child(_slots_label)
	_new_button = PixelMenuPanel.make_button(I18n.t("tickets.new"))
	_new_button.pressed.connect(func() -> void: _show(Screen.FORM))
	_list_box.add_child(_new_button)
	_list_loader = SkeletonLoader.new(SkeletonLoader.Layout.LIST, 4)
	_list_loader.retry_pressed.connect(list_requested.emit)
	_list_box.add_child(_list_loader)
	_list = _add_scroll_list(_list_box)


func _build_staff() -> void:
	_staff_box = _add_screen_box()
	var hint: Label = PixelMenuPanel.make_label(I18n.t("tickets.staff_hint"), PixelMenuPanel.MUTED_COLOR)
	I18n.bind(hint, "tickets.staff_hint")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_staff_box.add_child(hint)
	_staff_loader = SkeletonLoader.new(SkeletonLoader.Layout.LIST, 4)
	_staff_loader.retry_pressed.connect(staff_list_requested.emit)
	_staff_box.add_child(_staff_loader)
	_staff_list = _add_scroll_list(_staff_box)


func _add_scroll_list(parent: VBoxContainer) -> VBoxContainer:
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	parent.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	return list


func _build_form() -> void:
	_form_box = _add_screen_box()
	_form_box.add_child(PixelMenuPanel.make_section_key("tickets.kind"))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	for kind: String in [TicketInfo.KIND_BUG, TicketInfo.KIND_IDEA]:
		var button: Button = PixelMenuPanel.make_tab("")
		I18n.bind(button, "ticket.kind.bug" if kind == TicketInfo.KIND_BUG else "ticket.kind.idea")
		button.pressed.connect(_set_kind.bind(kind))
		_kind_buttons[kind] = button
		row.add_child(button)
	_form_box.add_child(row)
	_form_box.add_child(PixelMenuPanel.make_section_key("tickets.field_title"))
	_title_field = LineEdit.new()
	_title_field.theme_type_variation = &"PixelLineEdit"
	_title_field.placeholder_text = "tickets.title_placeholder"
	_title_field.max_length = TicketInfo.TITLE_MAX
	_title_field.custom_minimum_size = Vector2(0.0, PixelMenuPanel.BUTTON_HEIGHT_PX)
	_title_field.text_changed.connect(func(_text: String) -> void: _refresh_form())
	_form_box.add_child(_title_field)
	_form_box.add_child(PixelMenuPanel.make_section_key("tickets.description"))
	_text_field = _make_text_box("tickets.text_placeholder")
	_text_field.text_changed.connect(_refresh_form)
	_form_box.add_child(_text_field)
	_count_label = PixelMenuPanel.make_label("", PixelMenuPanel.MUTED_COLOR)
	_count_label.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_form_box.add_child(_count_label)
	var info: Label = PixelMenuPanel.make_label(I18n.t("tickets.sent_info"), PixelMenuPanel.MUTED_COLOR)
	I18n.bind(info, "tickets.sent_info")
	info.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	_form_box.add_child(info)
	_send_button = PixelMenuPanel.make_button(I18n.t("tickets.send"))
	I18n.bind(_send_button, "tickets.send")
	UiFx.guard(_send_button)
	_send_button.pressed.connect(_on_send)
	_form_box.add_child(_send_button)
	_set_kind(TicketInfo.KIND_BUG)


## Campo de várias linhas no estilo pixel art (variação `PixelTextEdit` do tema, [CLI-07]).
func _make_text_box(placeholder: String) -> TextEdit:
	var field: TextEdit = TextEdit.new()
	field.theme_type_variation = &"PixelTextEdit"
	field.placeholder_text = placeholder
	field.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	field.custom_minimum_size = Vector2(0.0, TEXT_BOX_PX)
	return field


# --- Navegação ---

func _on_tab(id: String) -> void:
	_show(Screen.STAFF if id == "staff" else Screen.LIST)


func _show(screen: Screen) -> void:
	_screen = screen
	_list_box.visible = screen == Screen.LIST
	_form_box.visible = screen == Screen.FORM
	_detail_box.visible = screen in [Screen.DETAIL, Screen.STAFF_DETAIL]
	_staff_box.visible = screen == Screen.STAFF
	var staff_side: bool = screen in [Screen.STAFF, Screen.STAFF_DETAIL]
	_tabs.select("staff" if staff_side else "mine")
	# Abas só nas listas (equipe): no formulário e na ficha o espaço vai para o texto.
	_tabs.visible = _staff and screen in [Screen.LIST, Screen.STAFF]
	match screen:
		Screen.LIST:
			set_title(I18n.t("tickets.title"))
			if _mine.is_empty():
				_list_loader.visible = true
				_list_loader.restart()
			list_requested.emit()
		Screen.STAFF:
			set_title(I18n.t("tickets.title"))
			if _all.is_empty():
				_staff_loader.visible = true
				_staff_loader.restart()
			staff_list_requested.emit()
		Screen.FORM:
			set_title(I18n.t("tickets.new"))
			_refresh_form()
		_:
			set_title(_current.kind_text() if _current != null else I18n.t("tickets.ticket"))


# --- Lista ---

func _fill(list: VBoxContainer, tickets: Array[TicketInfo], for_staff: bool, empty_text: String) -> void:
	for child: Node in list.get_children():
		child.queue_free()
	if tickets.is_empty():
		list.add_child(PixelMenuPanel.make_empty_state(empty_text, "icon_list"))
		return
	for ticket: TicketInfo in tickets:
		list.add_child(_make_row(ticket, for_staff))


## Uma linha da lista: carta tocável com "[Bug] Título", o estado colorido e a data (e quem abriu, para a equipe).
func _make_row(ticket: TicketInfo, for_staff: bool) -> Button:
	var button: Button = PixelMenuPanel.make_button("", true)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.custom_minimum_size = Vector2(0.0, 128.0)
	var column: VBoxContainer = VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 24.0
	column.offset_right = -24.0
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title: Label = PixelMenuPanel.make_label("[%s] %s" % [ticket.kind_text(), ticket.title])
	I18n.player_text(title)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)
	var who: String = "%s · " % ticket.player_name if for_staff and not ticket.player_name.is_empty() else ""
	var line: Label = PixelMenuPanel.make_label("%s%s · %s" % [who, ticket.status_text(), TicketInfo.date_text(ticket.created_at_ms)], _status_color(ticket.status))
	line.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.clip_text = true
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(line)
	button.add_child(column)
	button.pressed.connect(_open_detail.bind(ticket, for_staff))
	return button


# --- Ficha ---

func _open_detail(ticket: TicketInfo, for_staff: bool) -> void:
	_current = ticket
	_render_detail(for_staff)
	_show(Screen.STAFF_DETAIL if for_staff else Screen.DETAIL)


## Lista nova chegou com a ficha aberta: troca pelo ticket atualizado (estado/resposta novos).
func _refresh_current(tickets: Array[TicketInfo]) -> void:
	if _current == null or not _detail_box.visible:
		return
	for ticket: TicketInfo in tickets:
		if ticket.id == _current.id:
			_current = ticket
			_render_detail(_screen == Screen.STAFF_DETAIL)
			return


func _render_detail(for_staff: bool) -> void:
	for child: Node in _detail_box.get_children():
		child.queue_free()
	var ticket: TicketInfo = _current
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	_detail_box.add_child(scroll)
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	scroll.add_child(column)
	var title: Label = PixelMenuPanel.make_label(ticket.title, PixelMenuPanel.TITLE_COLOR)
	I18n.player_text(title)
	title.add_theme_font_size_override("font_size", PixelMenuPanel.BUTTON_FONT_PX)
	column.add_child(title)
	var status: Label = PixelMenuPanel.make_label(I18n.t("tickets.opened_at", {"status": ticket.status_text(), "date": TicketInfo.date_text(ticket.created_at_ms)}), _status_color(ticket.status))
	status.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	column.add_child(status)
	if for_staff:
		column.add_child(PixelMenuPanel.make_section(I18n.t("tickets.who_where")))
		var where: String = "%s (x %.1f, z %.1f)" % [ticket.zone, ticket.x, ticket.z] if not ticket.zone.is_empty() else I18n.t("tickets.no_map")
		var version: String = I18n.t("tickets.version_value", {"platform": ticket.platform, "n": ticket.pack}) if not ticket.platform.is_empty() else I18n.t("tickets.not_given_f")
		var device: String = ticket.device if not ticket.device.is_empty() else I18n.t("tickets.not_given")
		var player: String = ticket.player_name
		if not ticket.previous_names.is_empty():
			# Troca de nome ([JOGO-38]): só a equipe vê os nomes antigos.
			player += " " + I18n.t("tickets.previous_names", {"names": ", ".join(ticket.previous_names)})
		var facts: Label = PixelMenuPanel.make_label(I18n.t("tickets.facts", {"player": player, "device": device, "version": version, "map": where}), PixelMenuPanel.MUTED_COLOR)
		facts.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
		column.add_child(facts)
	column.add_child(PixelMenuPanel.make_section(I18n.t("tickets.description")))
	var text_label: Label = PixelMenuPanel.make_label(ticket.text)
	I18n.player_text(text_label)
	column.add_child(text_label)
	if ticket.status == TicketInfo.STATUS_CLOSED:
		column.add_child(PixelMenuPanel.make_section(I18n.t("tickets.team_reply", {"date": TicketInfo.date_text(ticket.closed_at_ms)})))
		var reply_label: Label = PixelMenuPanel.make_label(ticket.reply, STATUS_COLORS[TicketInfo.STATUS_CLOSED])
		I18n.player_text(reply_label)
		column.add_child(reply_label)
		var signature: Label = PixelMenuPanel.make_label("— %s" % ticket.staff_name, PixelMenuPanel.MUTED_COLOR)
		signature.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
		signature.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		column.add_child(signature)
		if not for_staff:
			var gone: Label = PixelMenuPanel.make_label(I18n.t("tickets.disappears"), PixelMenuPanel.MUTED_COLOR)
			gone.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
			column.add_child(gone)
	elif for_staff:
		_add_staff_actions(column, ticket)
	else:
		var wait: Label = PixelMenuPanel.make_label(I18n.t("tickets.wait_reply"), PixelMenuPanel.MUTED_COLOR)
		wait.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
		column.add_child(wait)


## Equipe, ticket não fechado: "Marcar em andamento" (só aberto) e a resposta final com "Responder e fechar".
func _add_staff_actions(column: VBoxContainer, ticket: TicketInfo) -> void:
	if ticket.status == TicketInfo.STATUS_OPEN:
		var progress: Button = PixelMenuPanel.make_button(I18n.t("tickets.mark_progress"))
		progress.mouse_filter = Control.MOUSE_FILTER_PASS
		UiFx.guard(progress)
		progress.pressed.connect(func() -> void: progress_requested.emit(ticket.id))
		column.add_child(progress)
	column.add_child(PixelMenuPanel.make_section(I18n.t("tickets.final_reply")))
	var reply: TextEdit = _make_text_box("tickets.reply_placeholder")
	column.add_child(reply)
	var close: Button = PixelMenuPanel.make_button(I18n.t("tickets.reply_close"))
	close.mouse_filter = Control.MOUSE_FILTER_PASS
	close.disabled = true
	reply.text_changed.connect(func() -> void:
		close.disabled = reply.text.strip_edges().is_empty() or reply.text.length() > TicketInfo.TEXT_MAX)
	UiFx.guard(close)
	close.pressed.connect(func() -> void: close_requested.emit(ticket.id, reply.text.strip_edges()))
	column.add_child(close)


## Cor do estado [param status] (STATUS_* de [TicketInfo]).
## Idioma trocado: a tela aberta se refaz (listas pedem de novo ao servidor; ficha e formulário na hora).
func _on_language_changed() -> void:
	# Escondido ou no formulário (não perde o que já foi digitado): nada a refazer agora.
	if not visible or _screen == Screen.FORM:
		return
	if _screen in [Screen.DETAIL, Screen.STAFF_DETAIL] and _current != null:
		_render_detail(_screen == Screen.STAFF_DETAIL)
	_show(_screen)


func _status_color(status: String) -> Color:
	return STATUS_COLORS[status] if STATUS_COLORS.has(status) else PixelMenuPanel.MUTED_COLOR


# --- Formulário ---

func _set_kind(kind: String) -> void:
	_kind = kind
	for key: String in _kind_buttons:
		PixelMenuPanel.mark_tab(_kind_buttons[key], key == kind)


func _refresh_form() -> void:
	var length: int = _text_field.text.length()
	_count_label.text = "%d / %d" % [length, TicketInfo.TEXT_MAX]
	_count_label.add_theme_color_override("font_color", Color(1, 0.5, 0.45) if length > TicketInfo.TEXT_MAX else PixelMenuPanel.MUTED_COLOR)
	_send_button.disabled = _title_field.text.strip_edges().is_empty() or _text_field.text.strip_edges().is_empty() or length > TicketInfo.TEXT_MAX


func _on_send() -> void:
	create_requested.emit(_kind, _title_field.text.strip_edges(), _text_field.text.strip_edges())
