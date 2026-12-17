class_name EventsPanel
extends PixelMenuPanel
## Menu → "Eventos" ([JOGO-42], antes o botão era só "Coliseu"): lista os eventos do jogo — **Coliseu** (PvP em
## times, [JOGO-28]) e **Horda** (hordas de monstros em grupo, [JOGO-42]) — e abre o painel do escolhido. Só navegação:
## cada evento tem o seu painel e as suas regras (o Coliseu continua igual).

## Escolheu o Coliseu.
signal colosseum_chosen
## Escolheu a Horda.
signal horde_chosen

## Altura do painel (px).
const HEIGHT_PX: float = 520.0


func _init() -> void:
	super(HEIGHT_PX)
	set_title_key("hud.events")
	var colosseum: Button = PixelMenuPanel.make_button(I18n.t("hud.colosseum"))
	I18n.bind(colosseum, "hud.colosseum")
	PixelMenuPanel.set_icon(colosseum, "icon_colosseum")
	colosseum.pressed.connect(colosseum_chosen.emit)
	body.add_child(colosseum)
	var horde: Button = PixelMenuPanel.make_button(I18n.t("hud.horde"))
	I18n.bind(horde, "hud.horde")
	PixelMenuPanel.set_icon(horde, "icon_colosseum")
	horde.pressed.connect(horde_chosen.emit)
	body.add_child(horde)
	var hint: Label = PixelMenuPanel.make_label("", Color(1, 1, 1, 0.7))
	I18n.bind(hint, "events.hint")
	body.add_child(hint)
