class_name RankingPanel
extends PixelMenuPanel
## Menu → "Ranking" ([SOC-07]). Abas de cima (pasta, [PixelTabBar]): **Monstros** (XP ganha matando monstros), **PvP** (jogadores mortos) e
## **Guilda** (com as sub-abas Monstros / PvP: soma dos membros atuais) e **Coliseu** ([JOGO-28], sub-abas 1x1 / 2x2 /
## 3x3: global = pontos de ranking atuais, diário/semanal = pontos ganhos no período). Embaixo, o período: **Diário**, **Semanal** e
## **Global** (escolha do período: cartas acesas, não abas). A lista mostra o top 100 ("1. Nome ...... valor", os três primeiros em ouro/prata/bronze) e embaixo a
## minha posição (ou a da minha guilda). Ao abrir ou trocar de aba pede a tabela ([signal ranking_requested]); a
## [Hud] devolve a resposta por [method show_ranking]. O servidor recalcula no máximo a cada minuto.

## Pediu a tabela [param category] / [param period] ([RankingData] CATEGORY_* / PERIOD_*).
signal ranking_requested(category: String, period: String)

## Altura do painel (px).
const HEIGHT_PX: float = 1100.0
## Cores das três primeiras posições.
const PODIUM_COLORS: Array[Color] = [Color(1.0, 0.84, 0.3), Color(0.85, 0.88, 0.95), Color(0.9, 0.6, 0.35)]
const KEY_COLOR: Color = Color(1, 1, 1, 0.7)
const VALUE_COLOR: Color = Color(1, 0.85, 0.6)
## Abas de cima: id → chave do texto ([I18n]; "guild" abre as sub-abas).
const _TOP_TABS: Dictionary[String, String] = {"monsters": "ranking.monsters", "pvp": "ranking.pvp", "guild": "hud.guild", "colosseum": "hud.colosseum", "horde": "hud.horde"}
const _GUILD_TABS: Dictionary[String, String] = {"monsters": "ranking.monsters", "pvp": "ranking.pvp"}
## Sub-abas do Coliseu ([JOGO-28]): um ranking por modo.
const _COLOSSEUM_TABS: Dictionary[String, String] = {
	RankingData.CATEGORY_COLOSSEUM_1X1: "1x1", RankingData.CATEGORY_COLOSSEUM_2X2: "2x2", RankingData.CATEGORY_COLOSSEUM_3X3: "3x3",
}
const _PERIOD_TABS: Dictionary[String, String] = {
	RankingData.PERIOD_DAILY: "ranking.daily", RankingData.PERIOD_WEEKLY: "ranking.weekly", RankingData.PERIOD_GLOBAL: "ranking.global",
}

## Aba de cima escolhida ("monsters", "pvp" ou "guild"), sub-aba da guilda e período.
var _top: String = "monsters"
var _guild_kind: String = "monsters"
## Sub-aba do Coliseu (categoria colosseum_*).
var _colosseum_kind: String = RankingData.CATEGORY_COLOSSEUM_1X1
var _period: String = RankingData.PERIOD_DAILY

## Abas de cima (pasta), sub-abas da Guilda e do Coliseu (sublinhadas, [PixelTabBar]) e os botões de período
## (escolha de valor, cartas acesas de [method PixelMenuPanel.mark_tab]).
var _top_bar: PixelTabBar = null
var _guild_bar: PixelTabBar = null
var _colosseum_bar: PixelTabBar = null
var _period_buttons: Dictionary[String, Button] = {}
var _info: Label = null
var _list: VBoxContainer = null
var _me_label: Label = null

## Quanto tempo (ms) uma tabela recebida vale sem pedir de novo ([method _request]).
const CACHE_MSEC: int = 30000


## Uma tabela recebida e quando chegou.
class CacheEntry:
	extends RefCounted
	var ranking: RankingData = null
	var has_guild: bool = false
	var received_msec: int = 0


## Últimas tabelas por "categoria|período".
var _cache: Dictionary[String, CacheEntry] = {}


func _init() -> void:
	super(HEIGHT_PX)
	set_title_key("hud.ranking")
	I18n.changed().connect(func() -> void:
		if visible:
			_request())
	_top_bar = _make_bar(_TOP_TABS, PixelTabBar.Level.MAIN, _on_top_tab)
	body.add_child(_top_bar)
	_guild_bar = _make_bar(_GUILD_TABS, PixelTabBar.Level.SUB, _on_guild_tab)
	body.add_child(_guild_bar)
	_colosseum_bar = _make_bar(_COLOSSEUM_TABS, PixelTabBar.Level.SUB, _on_colosseum_tab)
	body.add_child(_colosseum_bar)
	body.add_child(_make_period_row())
	_info = PixelMenuPanel.make_label("", KEY_COLOR)
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(_info)
	var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
	body.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	_me_label = PixelMenuPanel.make_label("", VALUE_COLOR)
	_me_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_me_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Sua posição numa faixa fixa embaixo da lista (não rola junto): carta pixel art com o texto dourado.
	var me_box: PanelContainer = PanelContainer.new()
	me_box.theme_type_variation = &"PixelCard"
	me_box.add_child(_me_label)
	body.add_child(me_box)
	_refresh_tabs()
	visibility_changed.connect(func() -> void:
		if visible:
			_request())


## Categoria escolhida agora ([RankingData] CATEGORY_*).
func current_category() -> String:
	if _top == "colosseum":
		return _colosseum_kind
	if _top == "horde":
		return RankingData.CATEGORY_HORDE
	if _top != "guild":
		return _top
	return RankingData.CATEGORY_GUILD_MONSTERS if _guild_kind == "monsters" else RankingData.CATEGORY_GUILD_PVP


## Mostra a tabela que chegou (ignora resposta atrasada de outra aba). [param has_guild] = estou numa guilda.
func show_ranking(ranking: RankingData, has_guild: bool) -> void:
	if ranking.category != current_category() or ranking.period != _period:
		return
	var key: String = "%s|%s" % [ranking.category, ranking.period]
	if not _cache.has(key) or _cache[key].ranking != ranking:
		var entry: CacheEntry = CacheEntry.new()
		entry.ranking = ranking
		entry.has_guild = has_guild
		entry.received_msec = Time.get_ticks_msec()
		_cache[key] = entry
	_clear_list()
	var guild: bool = RankingData.is_guild(ranking.category)
	var xp: bool = ranking.category == RankingData.CATEGORY_MONSTERS or ranking.category == RankingData.CATEGORY_GUILD_MONSTERS
	var measure: String = I18n.t("guild.monster_xp") if xp else I18n.t("guild.kills")
	if RankingData.is_colosseum(ranking.category):
		# Global = pontos atuais do modo; diário/semanal = pontos ganhos no período ([JOGO-28]).
		measure = I18n.t("ranking.points") if ranking.period == RankingData.PERIOD_GLOBAL else I18n.t("ranking.points_gained")
	if ranking.category == RankingData.CATEGORY_HORDE:
		# Uma linha por grupo: nomes dos membros e a maior horda (a melhor partida do grupo no período, [JOGO-42]).
		measure = I18n.t("ranking.horde_measure")
	_info.text = "%s · %s" % [measure, _reset_text(ranking.resets_in)]
	if ranking.rows.is_empty():
		_list.add_child(PixelMenuPanel.make_empty_state(I18n.t("ranking.empty"), "icon_list"))
	# Minha linha (ou a da minha guilda) fica destacada na lista quando está no top.
	var my_rank: int = ranking.me.rank if ranking.me != null and not (guild and not has_guild) else -1
	for row: RankingData.Row in ranking.rows:
		_add_row(row, row.rank == my_rank)
	if guild and not has_guild:
		_me_label.text = I18n.t("guild.not_in_guild")
	elif ranking.me == null:
		_me_label.text = I18n.t("ranking.guild_no_score") if guild else I18n.t("ranking.no_score")
	else:
		_me_label.text = I18n.t("ranking.me_guild" if guild else "ranking.me", {"rank": ranking.me.rank, "value": _value_text(ranking.me.value)})


## Pede a tabela da aba atual; até chegar, o esqueleto das linhas (sem resposta em 8 s: "Tentar de novo").
## Tabela recebida há menos de [constant CACHE_MSEC] aparece na hora, sem pedir de novo (o servidor só recalcula a
## cada minuto: ir e voltar entre abas não precisa de rede).
func _request() -> void:
	var key: String = "%s|%s" % [current_category(), _period]
	if _cache.has(key) and Time.get_ticks_msec() - _cache[key].received_msec < CACHE_MSEC:
		show_ranking(_cache[key].ranking, _cache[key].has_guild)
		return
	_clear_list()
	_info.text = " "
	_me_label.text = "—"
	var loader: SkeletonLoader = SkeletonLoader.new(SkeletonLoader.Layout.KEY_VALUE, 12)
	loader.retry_pressed.connect(func() -> void: ranking_requested.emit(current_category(), _period))
	_list.add_child(loader)
	ranking_requested.emit(current_category(), _period)


func _on_top_tab(id: String) -> void:
	_top = id
	_refresh_tabs()
	_request()


func _on_guild_tab(id: String) -> void:
	_guild_kind = id
	_refresh_tabs()
	_request()


func _on_colosseum_tab(id: String) -> void:
	_colosseum_kind = id
	_refresh_tabs()
	_request()


func _on_period_tab(id: String) -> void:
	_period = id
	_refresh_tabs()
	_request()


## Uma linha de abas [PixelTabBar] do nível [param level]: uma aba por item de [param tabs] (id → texto).
func _make_bar(tabs: Dictionary[String, String], level: PixelTabBar.Level, on_selected: Callable) -> PixelTabBar:
	var bar: PixelTabBar = PixelTabBar.new(level)
	for id: String in tabs.keys():
		var key: String = tabs[id]
		var tab: Button = bar.add_tab(id, I18n.t(key) if I18n.has(key) else key)
		if I18n.has(key):
			I18n.bind(tab, key)
	bar.tab_selected.connect(on_selected)
	return bar


## Diário / Semanal / Global: escolha do período (não é aba: cartas acesas, [method PixelMenuPanel.make_tab]).
func _make_period_row() -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for id: String in _PERIOD_TABS.keys():
		var button: Button = PixelMenuPanel.make_tab(I18n.t(_PERIOD_TABS[id]))
		I18n.bind(button, _PERIOD_TABS[id])
		button.pressed.connect(_on_period_tab.bind(id))
		row.add_child(button)
		_period_buttons[id] = button
	return row


## Acende a aba/sub-aba/período escolhidos e apaga os outros; sub-abas da Guilda só com "Guilda", do Coliseu só com "Coliseu".
func _refresh_tabs() -> void:
	_top_bar.select(_top)
	_guild_bar.select(_guild_kind)
	_colosseum_bar.select(_colosseum_kind)
	for id: String in _period_buttons.keys():
		PixelMenuPanel.mark_tab(_period_buttons[id], id == _period)
	_guild_bar.visible = _top == "guild"
	_colosseum_bar.visible = _top == "colosseum"


## Linha "posição  nome ........ valor": fundo alternado, pódio colorido (com faixa na cor da medalha) e a minha
## linha ([param mine]) com contorno dourado. Os fundos são compartilhados entre as 100 linhas ([method _row_style]).
func _add_row(row: RankingData.Row, mine: bool = false) -> void:
	var podium: bool = row.rank >= 1 and row.rank <= PODIUM_COLORS.size()
	var color: Color = PODIUM_COLORS[row.rank - 1] if podium else Color(1, 1, 1)
	var box: PanelContainer = PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	var style_key: String = "mine" if mine else ("podium%d" % row.rank if podium else ("odd" if row.rank % 2 == 1 else "even"))
	box.add_theme_stylebox_override("panel", _row_style(style_key, color))
	var line: HBoxContainer = HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	var rank_label: Label = PixelMenuPanel.make_label("%d" % row.rank, color)
	rank_label.custom_minimum_size = Vector2(64.0, 0.0)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rank_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(rank_label)
	var name_label: Label = PixelMenuPanel.make_label(row.name, color)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(name_label)
	var value_label: Label = PixelMenuPanel.make_label(_value_text(row.value), VALUE_COLOR)
	value_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(value_label)
	box.add_child(line)
	_list.add_child(box)


## Fundos das linhas, feitos uma vez ("odd"/"even" = listras, "podiumN" = faixa da medalha, "mine" = contorno dourado).
static var _row_styles: Dictionary[String, StyleBoxFlat] = {}


static func _row_style(key: String, accent: Color) -> StyleBoxFlat:
	if _row_styles.has(key):
		return _row_styles[key]
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.content_margin_left = 8.0
	style.content_margin_right = 14.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	match key:
		"odd":
			style.bg_color = Color(1, 1, 1, 0.05)
		"even":
			style.bg_color = Color(0, 0, 0, 0)
		"mine":
			style.bg_color = Color(1, 0.85, 0.6, 0.14)
			style.set_border_width_all(2)
			style.border_color = Color(1, 0.85, 0.6, 0.9)
		_:
			# Pódio: fundo leve na cor da medalha e uma faixa grossa à esquerda.
			style.bg_color = Color(accent, 0.12)
			style.border_width_left = 6
			style.border_color = accent
	_row_styles[key] = style
	return style


## Valor inteiro com ponto de milhar (XP vem com 1 casa; o ranking mostra sem).
static func _value_text(value: float) -> String:
	return InventoryView.format_gold(floori(value))


## "vira em 5 h 12 min" (diário/semanal) ou "desde 17/11/2026" (global).
static func _reset_text(seconds: int) -> String:
	if seconds <= 0:
		# Começo dos rankings: 17/11/2026 (meio-dia UTC, para o fuso não mudar o dia).
		return I18n.t("ranking.since", {"date": I18nFormat.date(1794916800000.0)})
	return I18n.t("ranking.resets_in", {"time": I18nFormat.duration(seconds)})


func _clear_list() -> void:
	for child: Node in _list.get_children():
		child.queue_free()
