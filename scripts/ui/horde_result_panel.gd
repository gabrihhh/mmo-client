class_name HordeResultPanel
extends PixelMenuPanel
## Fim da partida da Horda ([JOGO-42]), mostrado já de volta no lobby: "Finalizado" (todos mortos: ninguém ganha nada) ou
## "Você saiu" com a horda alcançada e o prêmio que entrou na conta — XP, moedas e a Sacola de horda +N. Só exibição: o
## servidor calculou e aplicou tudo ([HordeData.Result]).

## Altura do painel (px).
const HEIGHT_PX: float = 760.0
const GOLD_COLOR: Color = Color(1.0, 0.84, 0.3)
const WIN_COLOR: Color = Color(0.5, 1.0, 0.5)
const LOSS_COLOR: Color = Color(1.0, 0.55, 0.45)
const DIM_COLOR: Color = Color(1, 1, 1, 0.7)

var _headline: Label = null
var _wave: Label = null
var _lines: Label = null
var _note: Label = null


func _init() -> void:
	super(HEIGHT_PX)
	set_title_key("hud.horde")
	back_button.text = "OK"
	_headline = PixelMenuPanel.make_label("", GOLD_COLOR)
	_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_headline.add_theme_font_size_override("font_size", 48)
	body.add_child(_headline)
	_wave = PixelMenuPanel.make_label("", DIM_COLOR)
	_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_wave)
	_lines = PixelMenuPanel.make_label("")
	_lines.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lines.add_theme_font_size_override("font_size", 32)
	body.add_child(_lines)
	_note = PixelMenuPanel.make_label("", DIM_COLOR)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_note)


## Mostra o fim da partida [param result].
func show_result(result: HordeData.Result) -> void:
	var left: bool = result.outcome == HordeData.OUTCOME_LEFT
	var cancelled: bool = result.outcome == HordeData.OUTCOME_CANCELLED
	_headline.text = I18n.t("horde.result_left") if left else (I18n.t("horde.result_cancelled") if cancelled else I18n.t("horde.result_wiped"))
	_headline.add_theme_color_override("font_color", WIN_COLOR if left else (DIM_COLOR if cancelled else LOSS_COLOR))
	_wave.text = "" if cancelled else I18n.t("horde.result_wave", {"n": result.wave})
	var lines: Array[String] = []
	if left:
		lines.append(I18n.t("combat.gold_gain", {"n": InventoryView.format_gold(result.gold)}))
		lines.append(I18n.t("combat.xp_gain", {"n": I18nFormat.number(result.xp, 1)}))
		if result.bags > 0:
			lines.append(I18n.t("horde.bag_gain", {"n": result.wave}))
		lines.append(I18n.t("colosseum.level", {"n": result.level}))
	_lines.text = "\n".join(lines)
	_note.text = I18n.t("horde.note_wiped") if result.outcome == HordeData.OUTCOME_WIPED else (I18n.t("horde.note_cancelled") if cancelled else "")
