class_name GroupPanel
extends PixelMenuPanel
## Menu → "Grupo" ([SOC-03]; o botão só aparece no Menu quando estou num grupo): lista os membros com
## "[nível] nome", o líder marcado com "(líder)" e eu com "(você)", na ordem em que entraram. Tocar num membro (não em
## mim) = [signal member_chosen] (a [Hud] abre as opções: Atributos, Solicitar amizade e, se sou o líder, Expulsar).
## Embaixo, o botão **Sair do grupo** (pede um segundo toque para confirmar). O líder aparece em dourado. A [Hud]
## chama [method show_group] a cada mudança do grupo.

## Tocou no membro [param player_id] ([param title] = "[nível] nome", para o título das opções).
signal member_chosen(player_id: String, title: String)
## Tocou em "Sair do grupo".
signal leave_pressed

## Altura do painel (px): cabem os 5 membros + "Sair do grupo".
const HEIGHT_PX: float = 980.0

## Texto do botão de sair e o do segundo toque (confirmação).
const LEAVE_TEXT: String = "Sair do grupo"
const LEAVE_CONFIRM_TEXT: String = "Toque de novo para sair"

var _list: VBoxContainer = null
var _count_label: Label = null
var _leave: Button = null
## Primeiro toque em "Sair do grupo" feito: o próximo sai.
var _leave_armed: bool = false


func _init() -> void:
	super(HEIGHT_PX)
	set_title("Grupo")
	_count_label = PixelMenuPanel.make_label("", Color(1, 1, 1, 0.7))
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_count_label)
	_list = VBoxContainer.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	body.add_child(_list)
	_leave = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(LEAVE_TEXT), "icon_exit", 40)
	# Ação que não se desfaz sozinha (precisa de convite novo): texto avermelhado, trava contra toque duplo e
	# confirmação com um segundo toque (antes saía no primeiro, fácil de tocar sem querer).
	_leave.add_theme_color_override("font_color", Color(1, 0.6, 0.55))
	UiFx.guard(_leave)
	_leave.pressed.connect(_on_leave)
	body.add_child(PixelMenuPanel.make_divider())
	body.add_child(_leave)
	visibility_changed.connect(_disarm)


func _on_leave() -> void:
	if not _leave_armed:
		_leave_armed = true
		_leave.text = LEAVE_CONFIRM_TEXT
		return
	_disarm()
	leave_pressed.emit()


## Volta o "Sair do grupo" ao normal (fechou/abriu o painel ou já saiu).
func _disarm() -> void:
	_leave_armed = false
	_leave.text = LEAVE_TEXT


## Mostra [param group] ([param own_id] = meu id, para marcar "(você)" e não abrir opções sobre mim).
func show_group(group: GroupState, own_id: String) -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	if group == null:
		_count_label.text = "Você não está em um grupo."
		return
	_count_label.text = "%d de %d jogadores" % [group.members.size(), GroupState.MAX_MEMBERS]
	for member: GroupState.Member in group.members:
		var marks: PackedStringArray = PackedStringArray()
		if member.id == group.leader_id:
			marks.append("líder")
		if member.id == own_id:
			marks.append("você")
		var label: String = member.title() if marks.is_empty() else "%s (%s)" % [member.title(), ", ".join(marks)]
		var button: Button = PixelMenuPanel.make_button(label, true)
		if member.id == group.leader_id:
			# Líder em dourado (dá para achar sem ler a marca).
			button.add_theme_color_override("font_color", PixelMenuPanel.TITLE_COLOR)
			button.add_theme_color_override("font_disabled_color", Color(PixelMenuPanel.TITLE_COLOR, 0.6))
		if member.id == own_id:
			button.disabled = true
		else:
			button.pressed.connect(member_chosen.emit.bind(member.id, member.title()))
		_list.add_child(button)
