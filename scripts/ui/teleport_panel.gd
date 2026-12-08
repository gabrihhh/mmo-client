class_name TeleportPanel
extends PixelMenuPanel
## Janela de **teleporte** do portal ([MUN-06]): abre pelo botão "Teleporte" que aparece perto do portal ([Hud]). Uma
## linha por destino do portal desta zona ([member Network.teleports]): o nome e a faixa de nível recomendada. Tocar =
## ir ([signal teleport_requested]): a tela de carregamento cobre na hora ([Zone]); o servidor confere (perto do portal, vivo) e manda o welcome da zona nova, e a cena
## troca sozinha.
##
## ```
## ┌──────── Portal ──────── [X]┐
## │ [mapa] Mapa 0-40 · nv 0-40  │
## │ Para onde você quer ir?     │
## └─────────────────────────────┘
## ```

## Tocou num destino: ir para a zona [param zone].
signal teleport_requested(zone: String)

## Altura do painel (px): cabe ~4 destinos sem rolar.
const HEIGHT_PX: float = 620.0
const LEVEL_COLOR: Color = Color(1.0, 0.84, 0.3)

var _list: VBoxContainer = null
var _hint: Label = null


func _init() -> void:
	super(HEIGHT_PX)
	set_title("Portal")
	# Sem botão de baixo: o X do cabeçalho fecha (o "Fechar" não fazia nada, pedido do dono 2026-12-08).
	back_button.visible = false
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.scroll_deadzone = PixelMenuPanel.SCROLL_DEADZONE_PX
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	scroll.add_child(_list)
	_hint = PixelMenuPanel.make_label("", Color(1, 1, 1, 0.7))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_hint)


## Mostra os destinos [param destinations] (os do portal da zona atual).
func show_destinations(destinations: Array[TeleportDestination]) -> void:
	for child: Node in _list.get_children():
		child.queue_free()
	for destination: TeleportDestination in destinations:
		var level: String = destination.level_text()
		var text: String = destination.name if level.is_empty() else "%s  ·  %s" % [destination.name, level]
		var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(text, true), "icon_map")
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		if not level.is_empty():
			button.add_theme_color_override("font_color", LEVEL_COLOR)
		# Vai ao servidor: toque duplo não manda o pedido duas vezes.
		UiFx.guard(button)
		button.pressed.connect(teleport_requested.emit.bind(destination.zone))
		_list.add_child(button)
	_hint.text = "Este portal não leva a lugar nenhum." if destinations.is_empty() else "Para onde você quer ir?"
