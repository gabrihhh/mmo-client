extends SceneTree
## Testes do cliente sem janela (headless). Ver mmo-docs [CLI-12].
##
## Rodar: comandos/run-tests/linux.sh (ou windows.bat), que faz:
##   godot --headless --path . --import
##   godot --headless --path . --script res://tests/test_runner.gd
## Sai com código 0 se tudo passou e 1 se algo falhou (cada falha aparece numa linha "FALHOU").
##
## O código de saída do Godot NÃO muda sozinho com erro de script: quem decide é o [method quit] no fim daqui.
## Por isso cada teste devolve [code]true[/code] na última linha: se morrer no meio (erro de execução), a chamada
## devolve null e o teste conta como falha em vez de passar calado.
##
## Esta pasta não entra no .pck (exclude_filter "tests/*" em export_presets.cfg).

## Casos de referência do movimento, gerados pelo servidor (mmo-server: npm run fixtures:client).
## ATENÇÃO: formato definido em mmo-server/test/fixtures/movementCases.ts.
const MOVEMENT_CASES_PATH: String = "res://tests/fixtures/movement_cases.json"
## Versão do formato de [constant MOVEMENT_CASES_PATH] que este runner entende.
const MOVEMENT_CASES_VERSION: int = 1
## Folga aceita na rotação (rad). O atan2 do Node (V8) e o do Godot (libm do C) podem diferir no último bit do
## double; a rotação é só visual (a posição não depende dela e vem do servidor a cada correção). Posição: idêntica.
const ROTATION_TOLERANCE_RAD: float = 1e-12
## Pastas que não são varridas por [method _test_scripts_compile] / [method _test_scenes_load] (geradas ou fora do jogo).
const SKIPPED_DIRS: PackedStringArray = ["res://build", "res://.godot"]

## Testes rodados, na ordem. Cada um é um método que devolve true quando termina.
const TESTS: PackedStringArray = [
	"_test_scripts_compile",
	"_test_scenes_load",
	"_test_movement_parity",
	"_test_combat_feel",
	"_test_effect_bar",
	"_test_key_bindings",
	"_test_audio",
	"_test_protocol_version",
	"_test_castle_state",
	"_test_horde_client",
	"_test_castle_controller",
	"_test_tutorial_guide",
	"_test_tickets_panel",
	"_test_premium_showcase",
	"_test_wardrobe_view",
	"_test_player_cosmetics",
	"_test_rename_panel",
	"_test_trade_panel",
	"_test_i18n_keys",
	"_test_i18n_t",
	"_test_i18n_format",
	"_test_locale_currency",
	"_test_server_text",
	"_test_no_hardcoded_pt",
]

## Conferências que deram certo / errado (um teste faz várias).
var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	# Os testes conferem textos em português ([CLI-16]): idioma fixo, sem gravar no aparelho.
	I18n.setup()
	I18n.set_language("pt", false)
	for test_name: String in TESTS:
		var before: int = _failed
		var finished: Variant = call(test_name)
		if not (finished is bool and finished == true):
			_fail("%s não terminou (erro de execução? veja acima)" % test_name)
		print("%s %s" % ["ok    " if _failed == before else "FALHOU", test_name])
	# Testes que precisam de quadros (layout dos Containers só assenta depois de 1–2 quadros).
	_run_async_tests()


func _run_async_tests() -> void:
	var before: int = _failed
	var finished: bool = await _test_ui_layout()
	if not finished:
		_fail("_test_ui_layout não terminou (erro de execução? veja acima)")
	print("%s %s" % ["ok    " if _failed == before else "FALHOU", "_test_ui_layout"])
	before = _failed
	var players: bool = await _test_player_text_nodes()
	if not players:
		_fail("_test_player_text_nodes não terminou (erro de execução? veja acima)")
	print("%s %s" % ["ok    " if _failed == before else "FALHOU", "_test_player_text_nodes"])
	before = _failed
	var switched: bool = await _test_language_switch()
	if not switched:
		_fail("_test_language_switch não terminou (erro de execução? veja acima)")
	print("%s %s" % ["ok    " if _failed == before else "FALHOU", "_test_language_switch"])
	print("Resultado: %d conferências ok, %d falharam" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


## Registra uma conferência: conta ok ou imprime a falha com [param label].
func _check(ok: bool, label: String) -> void:
	if ok:
		_passed += 1
	else:
		_fail(label)


func _fail(label: String) -> void:
	_failed += 1
	printerr("FALHOU: ", label)


## Todos os arquivos com extensão [param extension] abaixo de [param dir], pulando pastas ocultas,
## [constant SKIPPED_DIRS] e pastas com .gdignore.
func _files_with_extension(dir: String, extension: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if dir in SKIPPED_DIRS or FileAccess.file_exists(dir.path_join(".gdignore")):
		return out
	for file: String in DirAccess.get_files_at(dir):
		if file.get_extension() == extension:
			out.append(dir.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			out.append_array(_files_with_extension(dir.path_join(sub), extension))
	return out


## Todo .gd do projeto compila (com as classes globais registradas, ao contrário do --check-only). Carregar um
## script não roda _ready/_init. Script quebrado: o Godot imprime o erro e a linha logo acima do "FALHOU".
func _test_scripts_compile() -> bool:
	var own_path: String = (get_script() as Script).resource_path
	for path: String in _files_with_extension("res://", "gd"):
		if path == own_path:
			continue
		var script: Script = load(path) as Script
		_check(script != null and script.can_instantiate(), "script não compila: " + path)
	return true


## Toda cena .tscn carrega e pode ser instanciada (pega recurso faltando, ExtResource quebrado, script inválido).
## Só carrega; não põe na árvore, então nada de rede ou _ready roda.
func _test_scenes_load() -> bool:
	for path: String in _files_with_extension("res://", "tscn"):
		var scene: PackedScene = load(path) as PackedScene
		_check(scene != null and scene.can_instantiate(), "cena não carrega: " + path)
	return true


## [code]scripts/sim/movement.gd[/code] dá EXATAMENTE os mesmos doubles que o [code]movement.ts[/code] do servidor
## (mmo-docs [INFRA-09]): cada caso do JSON tem a entrada e o resultado calculados lá. Se divergir, a predição do
## cliente erra e o boneco leva puxão para trás. Posição: compara os 8 bytes de cada número (pega até 0 vs -0).
## Rotação (4º valor do estado): até [constant ROTATION_TOLERANCE_RAD] de diferença.
func _test_movement_parity() -> bool:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MOVEMENT_CASES_PATH))
	if not parsed is Dictionary:
		_fail("não leu %s (rode no mmo-server: npm run fixtures:client)" % MOVEMENT_CASES_PATH)
		return true
	var file: Dictionary = parsed
	var version: Variant = file.get("version")
	if not ((version is float or version is int) and int(version) == MOVEMENT_CASES_VERSION):
		_fail("versão do movement_cases.json desconhecida: %s" % str(version))
		return true
	var cases: Variant = file.get("cases")
	if not cases is Array or (cases as Array).is_empty():
		_fail("movement_cases.json sem casos")
		return true
	for entry: Variant in cases as Array:
		if not entry is Dictionary:
			_fail("caso inválido no movement_cases.json")
			continue
		_check_movement_case(entry as Dictionary)
	return true


## Refaz um caso com o movement.gd e compara com o "out" gravado pelo servidor.
func _check_movement_case(entry: Dictionary) -> void:
	var op: String = str(entry.get("op", ""))
	var note: String = str(entry.get("note", ""))
	var args: PackedFloat64Array = _decode_doubles(entry.get("args"))
	var expected: PackedStringArray = _string_list(entry.get("out"))
	var actual: PackedFloat64Array = PackedFloat64Array()
	match op:
		"quantize":
			if args.size() == 1:
				actual.append(Movement.quantize(args[0]))
		"step":
			if args.size() == 9:
				actual = _state_values(Movement.step(_state_from(args), args[4], args[5], args[6], args[7], args[8]))
		"dash":
			if args.size() == 8:
				actual = _state_values(Movement.dash(_state_from(args), args[4], args[5], args[6], args[7]))
		"arena":
			if args.size() == 7:
				actual = _state_values(Movement.constrain_arena(_state_from(args), args[4], int(args[5]), args[6]))
		"walls":
			if args.size() == 13:
				var walls: CampWalls = CampWalls.new()
				walls.rings.append(CampWalls.Ring.new(args[4], args[5], args[6], args[7], args[8], args[9]))
				walls.posts.append(CampWalls.Post.new(args[10], args[11], args[12]))
				actual = _state_values(Movement.constrain_walls(_state_from(args), walls))
		"boxes":
			if args.size() >= 8 and (args.size() - 4) % 4 == 0:
				var box_walls: CampWalls = CampWalls.new()
				for b: int in range(4, args.size(), 4):
					box_walls.boxes.append(CampWalls.Box.new(args[b], args[b + 1], args[b + 2], args[b + 3]))
				actual = _state_values(Movement.constrain_walls(_state_from(args), box_walls))
		"walk":
			if args.size() == 10:
				var state: Movement.State = _state_from(args)
				for i: int in int(args[9]):
					state = Movement.step(state, args[4], args[5], args[6], args[7], args[8])
				actual = _state_values(state)
		_:
			_fail("operação desconhecida no movement_cases.json: " + op)
			return
	if actual.size() != expected.size() or actual.is_empty():
		_fail("caso '%s' (%s) mal formado" % [note, op])
		return
	for i: int in actual.size():
		var got: String = _encode_double(actual[i])
		var is_rotation: bool = op != "quantize" and i == 3
		if is_rotation and absf(actual[i] - _decode_double(expected[i])) <= ROTATION_TOLERANCE_RAD:
			continue
		if got != expected[i]:
			_fail("movimento diverge do servidor: %s '%s', valor %d: cliente %s (%s) ≠ servidor %s (%s)" % [
				op, note, i, str(actual[i]), got, str(_decode_double(expected[i])), expected[i]])
			return
	_passed += 1


func _state_from(args: PackedFloat64Array) -> Movement.State:
	return Movement.State.new(args[0], args[1], args[2], args[3])


func _state_values(state: Movement.State) -> PackedFloat64Array:
	return PackedFloat64Array([state.x, state.y, state.z, state.rot_y])


## Lista de textos de um valor do JSON (vazia se não for lista).
func _string_list(value: Variant) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	if value is Array:
		for item: Variant in value as Array:
			out.append(str(item))
	return out


func _decode_doubles(value: Variant) -> PackedFloat64Array:
	var out: PackedFloat64Array = PackedFloat64Array()
	for hex: String in _string_list(value):
		out.append(_decode_double(hex))
	return out


## 16 dígitos hexadecimais (8 bytes little-endian, como o servidor grava) → double.
func _decode_double(hex: String) -> float:
	var bytes: PackedByteArray = hex.hex_decode()
	return bytes.decode_double(0) if bytes.size() == 8 else NAN


## Double → 16 dígitos hexadecimais (8 bytes little-endian), para comparar bit a bit com o servidor.
func _encode_double(value: float) -> String:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(8)
	bytes.encode_double(0, value)
	return bytes.hex_encode()


## Barra de efeitos ([EffectBar], [CLI-08]): quem chega entra no fim, quem acaba sai e os outros mantêm a ordem, o número
## é o dos segundos, passou da largura sobe uma fileira, "Em combate" tem as espadas e o tamanho vem da Configuração.
func _test_effect_bar() -> bool:
	var bar: EffectBar = EffectBar.new()
	bar.set_square_size(32)
	bar.size = Vector2(150.0, 120.0)
	var a: Dictionary = {"key": "shield:leather_guard:0", "ability": "leather_guard", "seconds": 4}
	var b: Dictionary = {"key": "shield:holy_shield:0", "ability": "holy_shield", "seconds": 5}
	var fight: Dictionary = {"key": EffectBar.COMBAT_KEY, "ability": "", "seconds": 7}
	bar.set_effects([a, b, fight] as Array[Dictionary])
	_check(bar.keys() == ["shield:leather_guard:0", "shield:holy_shield:0", EffectBar.COMBAT_KEY], "efeitos na ordem de chegada")
	_check(bar.text_of(EffectBar.COMBAT_KEY) == "7", "número = segundos que faltam")
	var squares: Array[Control] = []
	for key: String in bar.keys():
		squares.append(bar._squares[key])
	_check(squares[0].position.x < squares[1].position.x and is_equal_approx(squares[0].position.y, squares[1].position.y), "da esquerda para a direita, na mesma fileira")
	_check(is_equal_approx(squares[0].size.x, 32.0), "quadrado do tamanho escolhido")
	# Sai o primeiro: os outros mantêm a ordem; chega um novo: vai para o fim.
	var c: Dictionary = {"key": "guard:iron_stance:0", "ability": "iron_stance", "seconds": 60}
	bar.set_effects([b, fight, c] as Array[Dictionary])
	_check(bar.keys() == ["shield:holy_shield:0", EffectBar.COMBAT_KEY, "guard:iron_stance:0"], "quem acaba sai; novo entra no fim")
	_check(bar.text_of("guard:iron_stance:0") == "1m", "60 s ou mais vira minutos")
	# 150 px de largura com quadrado de 32 + 1 = 4 por fileira: o 5º sobe (2 fileiras).
	var many: Array[Dictionary] = []
	for i: int in 5:
		many.append({"key": "k%d" % i, "ability": "", "seconds": i})
	bar.set_effects(many)
	_check(bar._squares["k4"].position.y < bar._squares["k0"].position.y and is_equal_approx(bar._squares["k4"].position.x, 0.0), "cheia a fileira, sobe a seguinte")
	_check(bar.rows() == 2, "5 quadrados em 4 por fileira = 2 fileiras")
	_check(EffectBar.GAP == 1, "1 px entre os quadrados")
	_check(EffectBar.seconds_text(0) == "0" and EffectBar.seconds_text(59) == "59", "segundos curtos como estão")
	_check(LocalSettings.EFFECT_SIZES.has(LocalSettings.effect_size()), "tamanho da Configuração é um dos oferecidos")
	bar.free()
	return true


## Sensação do combate ([JOGO-30]): todo efeito volta exatamente ao repouso. Tremor some em até 1/DECAY s mesmo com
## dois golpes seguidos (30 ms) e termina com deslocamento zero; recuo começa e termina em zero; número de dano
## termina no tamanho final; tremor/pausa só quando a luta é minha.
func _test_combat_feel() -> bool:
	var shake: ScreenShake = ScreenShake.new()
	shake.add_trauma(0.6)
	shake.step(0.03)
	shake.add_trauma(0.6)
	_check(is_equal_approx(shake.trauma, 1.0), "tremor: golpes somam e param em 1")
	var dt: float = 1.0 / 60.0
	var elapsed: float = 0.0
	while not shake.is_resting() and elapsed < 5.0:
		shake.step(dt)
		elapsed += dt
	_check(elapsed <= 1.0 / ScreenShake.DECAY + dt, "tremor some em até 1/DECAY s (levou %.2f s)" % elapsed)
	_check(shake.offset == Vector2.ZERO and shake.roll == 0.0, "tremor termina sem deslocamento")
	_check(HitFeedback.knock_curve(0.0) == 0.0, "recuo começa em zero")
	_check(is_equal_approx(HitFeedback.knock_curve(HitFeedback.KNOCKBACK_OUT_SECONDS), 1.0), "recuo chega ao máximo")
	_check(HitFeedback.knock_curve(HitFeedback.KNOCKBACK_OUT_SECONDS + HitFeedback.KNOCKBACK_BACK_SECONDS) == 0.0,
		"recuo termina em zero")
	var feedback: HitFeedback = HitFeedback.new()
	feedback.hit(null, Vector3(1.0, 0.0, 0.0), true)
	var steps: int = 0
	while not feedback.is_resting() and steps < 600:
		feedback.update(null, dt)
		steps += 1
	_check(feedback.is_resting() and feedback.offset == Vector3.ZERO, "reação ao golpe volta ao repouso")
	_check(is_equal_approx(FloatingText.pop_scale(0.0, FloatingText.POP_SCALE_BIG), FloatingText.POP_SCALE_BIG),
		"número nasce grande")
	_check(FloatingText.pop_scale(FloatingText.POP_SECONDS, FloatingText.POP_SCALE) == 1.0, "número assenta em 1")
	_check(CombatFeedback.damage_trauma(false, false, true, true, 1.0) == 0.0, "luta dos outros não treme")
	_check(CombatFeedback.freeze_seconds(false, false, true, true) == 0.0, "luta dos outros não pausa")
	_check(CombatFeedback.damage_trauma(true, false, true, false, 0.0) == CombatFeedback.TRAUMA_MY_CRIT, "meu crítico treme médio")
	_check(CombatFeedback.damage_trauma(false, true, false, true, 0.0) == CombatFeedback.TRAUMA_BOSS_HIT_ME, "chefe treme grande")
	_check(CombatFeedback.freeze_seconds(false, true, false, false) == 0.0, "apanhar normal não pausa meu boneco")
	return true



## Telas onde a HUD é conferida ([CLI-08]): tamanho do espaço de UI que cada aparelho recebe (referência 720 de
## largura, aspect "expand"): celular comprido 9:20, celular 9:16, tablet 10:16 com a escala do [UiScale] (0,7) e PC
## 16:9 ([CLI-15]: a HUD numa coluna 9:16 no meio).
const UI_SIZES: Array[Vector2i] = [Vector2i(720, 1600), Vector2i(720, 1280), Vector2i(1143, 1829), Vector2i(2276, 1280)]


## Barra de efeitos na HUD ([CLI-08]): rente à moldura de baixo (1 px acima), começando no mesmo x dela; o botão de contexto
## (Ferreiro...) e a barra de lançamento ficam acima da fileira reservada, com a barra vazia ou cheia.
## Botão de ação e barra do castelo das guildas ([JOGO-29]): aparecem, cabem na tela, têm tamanho de toque e somem.
func _check_castle_hud(hud: Hud, ui_size: Vector2i) -> void:
	for action: String in ["capture", "take_bag", "pickup", "cancel_capture", "cancel_pickup"]:
		hud.set_castle_action(action)
		var button: Button = hud._castle_button
		_check(button != null and button.visible and button.text == I18n.t("hud.castle_" + action), "castelo: botão %s (%s)" % [action, ui_size])
		var rect: Rect2 = button.get_global_rect()
		_check(Rect2(Vector2.ZERO, Vector2(ui_size)).encloses(rect), "castelo: botão %s dentro da tela (%s): %s" % [action, ui_size, rect])
		_check(minf(button.size.x, button.size.y) >= PixelMenuPanel.TOUCH_MIN_PX, "castelo: botão %s com tamanho de toque (%s)" % [action, ui_size])
	hud.set_castle_action("")
	_check(not hud._castle_button.visible, "castelo: botão some sem ação (%s)" % ui_size)
	hud.show_castle_bar("capture", 30.0)
	_check(hud.cast_bar.visible, "castelo: barra de captura aparece (%s)" % ui_size)
	hud.hide_castle_bar()
	_check(not hud.cast_bar.visible, "castelo: barra some (%s)" % ui_size)


func _check_effect_bar_layout(hud: Hud, ui_size: Vector2i) -> void:
	var frame: Rect2 = hud._controls_frame.get_global_rect()
	var bar: Rect2 = hud._effect_bar.get_global_rect()
	_check(is_equal_approx(bar.end.y, frame.position.y - Hud.EFFECT_FRAME_GAP), "efeitos: base 1 px acima da moldura (%s)" % ui_size)
	_check(absf(bar.position.x - frame.position.x) < 1.0 and absf(bar.end.x - frame.end.x) < 1.0, "efeitos: começa no x da moldura e tem a largura dela (%s) barra %s moldura %s" % [ui_size, bar, frame])
	var row_px: float = float(hud._effect_bar.square_size() + EffectBar.GAP)
	hud._blacksmith_button.visible = true
	hud._place_blacksmith_button()
	_check(hud._blacksmith_button.position.y + hud._blacksmith_button.size.y <= frame.position.y - row_px, "efeitos: botão de contexto acima da fileira reservada (%s)" % ui_size)
	var many: Array[Dictionary] = []
	for i: int in 40:
		many.append({"key": "k%d" % i, "ability": "", "seconds": 1})
	hud._effect_bar.set_effects(many)
	_check(hud._effect_bar.rows() >= 2 and hud._effect_reserve() >= row_px * 2.0, "efeitos: 2+ fileiras aumentam a reserva (%s)" % ui_size)
	hud._place_blacksmith_button()
	_check(hud._blacksmith_button.position.y + hud._blacksmith_button.size.y <= frame.position.y - row_px * 2.0, "efeitos: botão sobe junto com as fileiras (%s)" % ui_size)
	hud._effect_bar.set_effects([] as Array[Dictionary])
	hud._blacksmith_button.visible = false


## Interface no celular ([CLI-08]): a HUD e cada janela do menu, nos tamanhos de [constant UI_SIZES]. Todo botão e
## campo de texto à vista tem pelo menos [constant PixelMenuPanel.TOUCH_MIN_PX] no menor lado e fica dentro da tela
## (o que está dentro de lista rolável pode passar da lista, não da tela). O "voltar" do Android fecha a janela
## aberta e, sem nada aberto, abre o "Sair do jogo?".
func _test_ui_layout() -> bool:
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn") as PackedScene
	for ui_size: Vector2i in UI_SIZES:
		var viewport: SubViewport = SubViewport.new()
		viewport.size = ui_size
		root.add_child(viewport)
		var hud: Hud = hud_scene.instantiate() as Hud
		viewport.add_child(hud)
		await process_frame
		await process_frame
		_check_ui_controls(hud, ui_size, "HUD")
		_check_effect_bar_layout(hud, ui_size)
		_check_castle_hud(hud, ui_size)
		# Toda tela da HUD precisa estar em _all_panels: fora dela, _open_panel esconde a tela e só escurece o fundo
		# (aconteceu com a Bancada de alquimia, [JOGO-34]).
		for child: Node in hud.get_node("Root").get_children():
			if child is PanelContainer and (child as PanelContainer).theme_type_variation == &"FullScreenPanel":
				_check(hud._all_panels().has(child), "tela %s está em Hud._all_panels (%s)" % [child.name, ui_size])
		for panel: PanelContainer in hud._all_panels():
			hud._open_panel(panel)
			# Espera a entrada da janela (cresce até o tamanho final, [UiFx.pop_in]).
			await create_timer(UiFx.OPEN_SECONDS + 0.1).timeout
			_check_ui_controls(hud, ui_size, _panel_label(panel))
			if panel == hud._blacksmith_panel:
				_check_smith_wide(hud, ui_size)
				await _check_smith_dagger(hud, ui_size)
			if InputActions.is_desktop() and is_equal_approx(panel.anchor_top, 0.5):
				# PC: janela centrada na escala certa já na 1ª abertura (antes media a altura de escondida e abria
				# minúscula: Amigos e Jogadores Próximos, 2026-12-08).
				var room: float = ui_size.y - Hud.DESKTOP_PANEL_MARGIN * 2.0
				var expected: float = minf(1.0, room / panel.size.y)
				_check(absf(panel.scale.y - expected) < 0.01, "PC: %s na escala certa (%s; %.2f, veio %.2f)" % [_panel_label(panel), ui_size, expected, panel.scale.y])
		hud._open_panel(null)
		await process_frame
		hud.handle_back()
		_check(hud._quit_panel.visible, "voltar sem nada aberto abre \"Sair do jogo?\" (%s)" % ui_size)
		hud.handle_back()
		_check(not hud.is_any_panel_open(), "voltar fecha a janela aberta (%s)" % ui_size)
		await _check_toast_and_settings(hud, ui_size)
		if InputActions.is_desktop():
			_check_desktop_hud(hud, ui_size)
		viewport.free()
	return true


## O Ferreiro nunca abre o Inventário junto. PC com espaço: janela larga, dentro da tela, com a lista de itens na
## coluna da direita, sem sobrepor a da esquerda ([JOGO-16], 2026-12-09). Sem espaço (celular, tela estreita): a lista
## embaixo, como sempre.
func _check_smith_wide(hud: Hud, ui_size: Vector2i) -> void:
	var smith_panel: BlacksmithPanel = hud._blacksmith_panel
	_check(not hud._inventory_panel.visible, "Ferreiro abre sem o Inventário junto (%s)" % ui_size)
	var wide: bool = hud._smith_wide_fits()
	_check(smith_panel.is_side_list() == wide, "lista do Ferreiro ao lado só no PC com espaço (%s)" % ui_size)
	if not wide:
		return
	var smith: Rect2 = smith_panel.get_global_rect()
	_check(smith.position.x >= -0.5 and smith.end.x <= ui_size.x + 0.5, "Ferreiro largo dentro da tela (%s; %s)" % [ui_size, smith])
	var main: Rect2 = smith_panel._main.get_global_rect()
	var side: Rect2 = smith_panel._side.get_global_rect()
	_check(smith_panel._side.visible and main.end.x <= side.position.x + 0.5, "lista à direita sem sobrepor (%s; %s / %s)" % [ui_size, main, side])
	_check(smith_panel._pick_grid.columns >= 3, "lista ao lado com 3+ colunas (%s; veio %d)" % [ui_size, smith_panel._pick_grid.columns])


## Ferreiro com uma adaga (10 atributos) escolhida: a janela continua dentro da tela, o quadro do item e o encaixe da
## pedra seguem quadrados, rubi no inventário vai para o encaixe e poção avisa que não serve (2026-12-10).
func _check_smith_dagger(hud: Hud, ui_size: Vector2i) -> void:
	var smith_panel: BlacksmithPanel = hud._blacksmith_panel
	var attrs: Array = ["damage", "crit", "speed", "lifesteal", "defense", "health", "pierce", "cooldown", "mana", "regen"]
	var data: Dictionary = {"equipped": {"hand": {"uid": "d1", "itemId": "assassin_daggers", "name": "Adagas", "slot": "hand", "level": 7,
			"upgradeAttributes": attrs, "upgradeCost": 100, "upgradeChance": 0.5}},
		"bagCapacity": 30,
		"bag": [{"uid": "r1", "itemId": "ruby_red", "name": "Rubi vermelho", "kind": "material", "count": 3, "maxStack": 99, "pos": 5},
			{"uid": "p1", "itemId": "health_potion", "name": "Poção de vida", "kind": "potion", "count": 2, "maxStack": 99, "pos": 9}]}
	smith_panel.show_inventory(InventoryState.from_dict(data))
	smith_panel._select("d1")
	await process_frame
	await process_frame
	var rect: Rect2 = smith_panel.get_global_rect()
	_check(rect.position.y >= -0.5 and rect.end.y <= ui_size.y + 0.5, "Ferreiro com adaga cabe na altura da tela (%s; %s)" % [ui_size, rect])
	var item_box: Vector2 = smith_panel._selected_slot.size
	var stone_box: Vector2 = smith_panel._stone_slot.size
	_check(is_equal_approx(item_box.x, item_box.y) and is_equal_approx(stone_box.x, stone_box.y), "quadro do item e encaixe da pedra quadrados (%s; %s / %s)" % [ui_size, item_box, stone_box])
	# Lista idêntica ao Inventário: 4 vestidos, a mochila na fileira seguinte e cada item na vaga que o jogador deixou.
	var state: InventoryState = InventoryState.from_dict(data)
	_check(state.bag_cell(5) != null and state.bag_cell(5).uid == "r1" and state.bag_cell(9).uid == "p1" and state.bag_cell(0) == null,
		"InventoryState.cells respeita a vaga (pos) de cada item")
	var columns: int = smith_panel._pick_grid.columns
	var first_bag: int = InventoryState.SLOTS.size() + (columns - InventoryState.SLOTS.size() % columns) % columns
	_check(smith_panel._pick_grid.get_child_count() == first_bag + 30, "lista do Ferreiro tem as 30 vagas da mochila (%s)" % ui_size)
	var cell_five: ItemSlot = smith_panel._pick_grid.get_child(first_bag + 5) as ItemSlot
	_check(cell_five.item != null and cell_five.item.uid == "r1", "rubi aparece na vaga 5, como no Inventário (%s)" % ui_size)
	_check(smith_panel._upgrade_info.text.contains("50%"), "chance e falha aparecem acima do botão (%s)" % ui_size)
	_check(smith_panel._upgrade_button.text == I18n.t("smith.upgrade"), "botão só diz Melhorar (%s)" % ui_size)
	smith_panel._on_pick_pressed("r1")
	await process_frame
	_check(smith_panel._stone_id == "ruby_red" and is_equal_approx(smith_panel._stone_slot.size.x, smith_panel._stone_slot.size.y)
		and smith_panel._stone_slot.size == stone_box, "rubi tocado vai para o encaixe sem mudar o tamanho (%s)" % ui_size)
	smith_panel._on_pick_pressed("p1")
	_check(smith_panel._result_label.text.contains("Poção de vida") and smith_panel._stone_id == "ruby_red", "poção no Ferreiro só avisa (%s)" % ui_size)
	smith_panel._stone_id = ""
	smith_panel.show_inventory(InventoryState.new())


## Aviso longo (2 linhas, ex.: "PvP liberado") fica uma pílula baixa no topo: antes virava um arco da tela inteira
## (2026-12-08). Configuração em abas: Vídeo abre primeiro e só a lista da aba escolhida aparece. Consumível com poção
## mostra só a figura e a quantidade (sem o nome).
func _check_toast_and_settings(hud: Hud, ui_size: Vector2i) -> void:
	hud.show_toast("Entrando em Campina (nv 1-10) · PvP liberado (até 10 níveis de diferença) — texto bem comprido")
	await process_frame
	await process_frame
	var toast: Label = hud._toast
	_check(toast.size.y < 160.0 and toast.size.x <= ui_size.x,
		"aviso longo cabe numa pílula baixa (%s; veio %s)" % [ui_size, toast.size])
	_check(hud._settings_boxes[Hud.SETTINGS_TAB_VIDEO].visible and not hud._settings_boxes[Hud.SETTINGS_TAB_GAME].visible,
		"Configuração abre na aba Vídeo (%s)" % ui_size)
	hud._select_settings_tab(Hud.SETTINGS_TAB_GAME)
	_check(hud._settings_boxes[Hud.SETTINGS_TAB_GAME].visible and not hud._settings_boxes[Hud.SETTINGS_TAB_VIDEO].visible,
		"aba Jogo mostra só as opções dela (%s)" % ui_size)
	_check(hud._settings_tab_buttons[Hud.SETTINGS_TAB_CONTROLS].visible == InputActions.is_desktop(),
		"aba Controles só no PC (%s)" % ui_size)
	hud._select_settings_tab(Hud.SETTINGS_TAB_VIDEO)
	_check_tab_bar()
	await _check_center_column()
	var card: TouchActionButton = hud._consumable_cards[0]
	card.picture_only = true
	card.text = ""
	card.badge = "7"
	card.picture = ItemIcons.item("health_potion")
	_check(not card._label.visible and card._badge_label.visible and card._badge_label.text == "7",
		"consumível com poção: só figura e quantidade (%s)" % ui_size)


## PC ([CLI-15]): HUD numa coluna 9:16 centrada, Esc abre o Menu e fecha a janela, atalho abre e fecha a janela.
func _check_desktop_hud(hud: Hud, ui_size: Vector2i) -> void:
	var column: Rect2 = (hud.get_node("Root") as Control).get_global_rect()
	var expected: float = minf(float(ui_size.x), float(ui_size.y) * Hud.DESKTOP_COLUMN_ASPECT)
	_check(absf(column.size.x - expected) < 1.0 and absf(column.get_center().x - ui_size.x / 2.0) < 1.0,
		"PC: HUD numa coluna de %.0f px no meio (%s; veio %s)" % [expected, ui_size, column])
	hud.desktop_back()
	_check(hud._menu_panel.visible, "PC: Esc sem nada aberto abre o Menu (%s)" % ui_size)
	hud.desktop_back()
	_check(not hud.is_any_panel_open(), "PC: Esc fecha a janela aberta (%s)" % ui_size)
	hud.toggle_shortcut(KeyBindings.OPEN_INVENTORY)
	_check(hud._inventory_panel.visible, "PC: atalho abre o Inventário (%s)" % ui_size)
	hud.toggle_shortcut(KeyBindings.OPEN_INVENTORY)
	_check(not hud.is_any_panel_open(), "PC: o mesmo atalho fecha (%s)" % ui_size)
	var card: TouchActionButton = hud.get_card(0)
	card.text = "Teste"
	card.picture = ItemIcons.ability("fireball")
	_check(card.picture == null or not card._label.visible, "PC: carta com figura não mostra o nome (%s)" % ui_size)
	_check(card._picture_rect().size.x >= Hud.DESKTOP_CARD_SIZE.x - 40.0, "PC: figura ocupa a carta (%s)" % ui_size)


## Teclas do PC ([KeyBindings], [CLI-15]): troca de tecla, troca de lugar quando a tecla já era de outra ação e
## "Restaurar padrão". Guarda e devolve as teclas que já estavam escolhidas neste perfil.
func _test_key_bindings() -> bool:
	var saved: Dictionary[StringName, Key] = {}
	for binding: KeyBindings.Binding in KeyBindings.all():
		saved[binding.action] = KeyBindings.key_for(binding.action)
	KeyBindings.reset_all()
	_check(KeyBindings.key_for(KeyBindings.CARDS[3]) == KEY_Q, "carta 4 começa no Q")
	_check(_action_has_key(KeyBindings.CARDS[0], KEY_1), "carta 1 no InputMap com o 1")
	KeyBindings.rebind(KeyBindings.CARDS[0], KEY_Z)
	_check(KeyBindings.key_for(KeyBindings.CARDS[0]) == KEY_Z and _action_has_key(KeyBindings.CARDS[0], KEY_Z)
		and not _action_has_key(KeyBindings.CARDS[0], KEY_1), "trocar a carta 1 para Z vale no InputMap")
	KeyBindings.rebind(KeyBindings.CARDS[0], KEY_Q)
	_check(KeyBindings.key_for(KeyBindings.CARDS[3]) == KEY_Z, "tecla de outra ação: as duas trocam de lugar")
	_check(_action_has_key(InputActions.MOVE_FORWARD, KEY_UP), "setas continuam andando")
	KeyBindings.reset_all()
	_check(KeyBindings.key_for(KeyBindings.CARDS[0]) == KEY_1, "restaurar padrão")
	for action: StringName in saved:
		if saved[action] != KeyBindings.key_for(action):
			LocalSettings.set_bound_key(action, saved[action])
	KeyBindings.apply()
	return true


## O número do protocolo do cliente é o mesmo do servidor (`PROTOCOL_VERSION` em mmo-server/src/net/protocol.ts): senão o
## servidor recusa com "versão diferente". Lê o arquivo do servidor irmão, se existir (no CI sem ele, não confere).
func _test_protocol_version() -> bool:
	var path: String = ProjectSettings.globalize_path("res://").path_join("../mmo-server/src/net/protocol.ts")
	if not FileAccess.file_exists(path):
		return true
	var text: String = FileAccess.get_file_as_string(path)
	var regex: RegEx = RegEx.create_from_string("export const PROTOCOL_VERSION = (\\d+);")
	var found: RegExMatch = regex.search(text)
	_check(found != null and int(found.get_string(1)) == Protocol.VERSION, "protocolo do cliente (%d) = o do servidor" % Protocol.VERSION)
	return true


## Castelo das guildas ([JOGO-29]): leitura do [code]castle_state[/code], do [code]bag_state[/code] e das paredes retas
## ([code]boxes[/code]) do [code]sim.walls[/code] do welcome.
func _test_castle_state() -> bool:
	var castle: CastleState = CastleState.from_dict({
		"mapId": "campina", "ownerGuildId": "g1", "ownerTag": "UMA", "ownerName": "Guilda Um", "knightsAlive": 3, "knightsTotal": 12,
		"flagActive": false, "capturers": ["a", "b"], "captureEndsIn": null, "chestBags": 2, "treasury": 40,
	})
	_check(castle.map_id == "campina" and castle.has_owner() and castle.owner_tag == "UMA", "castle_state: dono e tag")
	_check(castle.knights_alive == 3 and castle.knights_total == 12 and not castle.flag_active, "castle_state: cavaleiros")
	_check(castle.capturers.size() == 2 and not castle.is_capturing(), "castle_state: capturando os outros, não eu")
	_check(castle.chest_bags == 2 and castle.treasury == 40, "castle_state: baú e cofre")
	var clock: CastleState = CastleState.from_dict({"mapId": "campina", "nextPayoutIn": 600})
	_check(is_equal_approx(clock.payout_seconds_left(clock.received_msec), 600.0), "castle_state: relógio da bolsa na chegada")
	_check(is_equal_approx(clock.payout_seconds_left(clock.received_msec + 90000), 510.0), "castle_state: relógio conta no aparelho")
	_check(clock.payout_seconds_left(clock.received_msec + 700000) == 0.0, "castle_state: relógio não passa de zero")
	_check(CastleState.from_dict({"mapId": "campina", "nextPayoutIn": null}).payout_seconds_left() == -1.0, "castle_state: relógio parado")
	var mine: CastleState = CastleState.from_dict({"mapId": "bosque", "flagActive": true, "captureEndsIn": 12.5, "treasury": null})
	_check(mine.is_capturing() and is_equal_approx(mine.capture_ends_in, 12.5) and mine.flag_active, "castle_state: minha captura")
	_check(not mine.has_owner() and mine.treasury == -1, "castle_state: sem dono e sem cofre para quem não é dono")
	var bags: CastleState.BagState = CastleState.BagState.from_dict({
		"carriers": ["a"], "drops": [{"id": "bag_2", "x": 3.5, "z": -4.0}], "radius": 40, "myGold": 700, "pickupEndsIn": null,
	})
	_check(bags.carrying() and bags.my_gold == 700 and not bags.is_picking_up(), "bag_state: eu carrego")
	_check(bags.carriers == ["a"] and bags.drops.size() == 1 and is_equal_approx(bags.drops[0].x, 3.5), "bag_state: carregadores e chão")
	_check(is_equal_approx(bags.radius, 40.0), "bag_state: raio do círculo")
	var picking: CastleState.BagState = CastleState.BagState.from_dict({"carriers": [], "drops": [], "myGold": null, "pickupEndsIn": 7.5})
	_check(picking.is_picking_up() and not picking.carrying(), "bag_state: pegando do chão")
	var walls: CampWalls = CampWalls.from_dict({"rings": [], "posts": [], "boxes": [{"x0": 1.0, "z0": 2.0, "x1": 3.0, "z1": 4.0}]})
	_check(walls != null and walls.boxes.size() == 1 and is_equal_approx(walls.boxes[0].z1, 4.0), "welcome: paredes retas do castelo")
	for message: String in [Protocol.MSG_CASTLE_CAPTURE, Protocol.MSG_CASTLE_CAPTURE_CANCEL, Protocol.MSG_CASTLE_TAKE_BAG, Protocol.MSG_BAG_PICKUP, Protocol.MSG_BAG_PICKUP_CANCEL]:
		_check(not message.is_empty(), "mensagem do cliente definida: " + message)
	return true


## Castelo e bolsa no mapa ([JOGO-29]): círculo de PvP no chão, bolsa, cor do pano e textos de chegada.
func _test_castle_controller() -> bool:
	var controller: CastleController = CastleController.new()
	controller._ring_material = ShaderMaterial.new()
	var ring: MeshInstance3D = controller._make_ring(Vector2(10.0, -5.0), 40.0)
	_check(ring.mesh != null and ring.mesh.get_surface_count() == 1, "círculo: uma malha")
	var vertices: int = (ring.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	_check(vertices >= 24 * 6, "círculo: faixa em volta inteira (%d vértices)" % vertices)
	# Todos os pontos do anel a ~40 m do centro (a faixa tem 0,7 m de largura).
	var arrays: Array = ring.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var worst: float = 0.0
	for point: Vector3 in points:
		worst = maxf(worst, absf(Vector2(point.x - 10.0, point.z + 5.0).length() - 40.0))
	_check(worst <= CastleController.RING_WIDTH / 2.0 + 0.01, "círculo: raio de 40 m (desvio %.2f)" % worst)
	var bag: Node3D = controller._make_bag(CastleController.BAG_BACK_SCALE)
	_check(is_equal_approx(bag.scale.x, 0.6) and bag.get_child_count() == 1, "bolsa: modelo na escala das costas")
	var none: CastleState = CastleState.new()
	var owned: CastleState = CastleState.from_dict({"ownerGuildId": "g1", "ownerTag": "UMA", "ownerName": "Guilda Um"})
	var other: CastleState = CastleState.from_dict({"ownerGuildId": "g2", "ownerTag": "DOIS", "ownerName": "Guilda Dois"})
	_check(CastleController._owner_color(none) == CastleController.NEUTRAL_CLOTH, "pano: sem dono é neutro")
	_check(CastleController._owner_color(owned) != CastleController._owner_color(other), "pano: cor por guilda")
	_check(CastleController._owner_color(owned) == CastleController._owner_color(owned), "pano: a cor da guilda é estável")
	_check(CastleController._arrival_text(owned) == "Castelo da guilda [UMA] Guilda Um", "chegada: castelo com dono: " + CastleController._arrival_text(owned))
	_check(CastleController._arrival_text(none).begins_with("Castelo sem dono"), "chegada: castelo sem dono")
	_check(CastleController.CHEST_POS == Vector2(3.9, -3.9) and CastleController.FLAG_POS == Vector2.ZERO, "bandeira e baú nos lugares do servidor")
	controller.free()
	return true


## Tutorial da primeira entrada ([JOGO-40]): zona de cada passo, alvo da linha-guia e textos dos passos nos dois idiomas.
func _test_tutorial_guide() -> bool:
	var smith: PlayerState = PlayerState.new()
	smith.id = "blacksmith"
	smith.service = "blacksmith"
	smith.x = -10.0
	smith.z = 0.0
	var bench: PlayerState = PlayerState.new()
	bench.id = "alchemy"
	bench.service = "alchemy"
	bench.x = 10.0
	bench.z = 0.0
	var near_zombie: PlayerState = PlayerState.new()
	near_zombie.id = "z1"
	near_zombie.x = 5.0
	near_zombie.z = 5.0
	var far_zombie: PlayerState = PlayerState.new()
	far_zombie.id = "z2"
	far_zombie.x = 30.0
	far_zombie.z = 0.0
	var dead_zombie: PlayerState = PlayerState.new()
	dead_zombie.id = "z3"
	dead_zombie.x = 1.0
	dead_zombie.z = 1.0
	dead_zombie.dead = true
	var gate: ZoneExit = ZoneExit.new()
	gate.to = "campina"
	gate.x = 0.0
	gate.z = 20.0
	var back: ZoneExit = ZoneExit.new()
	back.to = "lobby"
	back.x = 0.0
	back.z = -70.0
	var npcs: Array[PlayerState] = [smith, bench, near_zombie, far_zombie, dead_zombie]
	var lobby_exits: Array[ZoneExit] = [gate]
	var field_exits: Array[ZoneExit] = [back]
	var own: Vector2 = Vector2.ZERO
	_check(TutorialGuide.is_active(0) and TutorialGuide.is_active(8) and not TutorialGuide.is_active(9), "passos ativos: 0 a 8")
	_check(TutorialGuide.zone_for(4) == "lobby" and TutorialGuide.zone_for(5) == "campina", "zona do passo")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_WALK, "lobby", own, npcs, lobby_exits) == Vector2(-10.0, 0.0), "andar: a linha já aponta o Ferreiro")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_SMITH, "lobby", own, npcs, lobby_exits) == Vector2(-10.0, 0.0), "Ferreiro: a linha vai nele")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_UPGRADE, "lobby", own, npcs, lobby_exits) == Vector2(-10.0, 0.0), "melhoria: volta ao Ferreiro")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_ALCHEMY, "lobby", own, npcs, lobby_exits) == Vector2(10.0, 0.0), "Alquimia: a linha vai nela")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_CRAFT, "lobby", Vector2(9.0, 0.0), npcs, lobby_exits) == null, "já na Bancada: sem linha")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_FIELD, "lobby", own, npcs, lobby_exits) == Vector2(0.0, 20.0), "Campina: o portão do lobby")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_FIELD, "bosque", own, npcs, field_exits) == Vector2(0.0, -70.0), "mapa errado: o portão de volta ao lobby")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_ATTACK, "campina", own, npcs, field_exits) == Vector2(5.0, 5.0), "ataque: o monstro vivo mais perto")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_HUNT, "lobby", own, npcs, lobby_exits) == Vector2(0.0, 20.0), "caçar no lobby: o portão da Campina")
	var camp_chest: ChestInfo = ChestInfo.new()
	camp_chest.x = 5.0
	camp_chest.z = 5.0
	var chest_list: Array[ChestInfo] = [camp_chest]
	TutorialGuide.locked_monster_id = ""
	_check(TutorialGuide.target_of(TutorialGuide.STEP_ATTACK, "campina", own, npcs, field_exits, chest_list) != Vector2(5.0, 5.0), "caçar: monstro dentro do acampamento não vira alvo")
	_check(TutorialGuide.is_solo(Vector2(40.0, 5.0), chest_list) and not TutorialGuide.is_solo(Vector2(10.0, 5.0), chest_list), "monstro solto = longe do baú")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_DONE, "lobby", own, npcs, lobby_exits) == null, "concluído: sem linha")
	# Foco da missão: segue o mesmo monstro até ele morrer, mesmo que outro fique mais perto.
	TutorialGuide.locked_monster_id = ""
	var lock_first: PlayerState = PlayerState.new()
	lock_first.id = "m1"
	lock_first.targetable = true
	lock_first.x = 30.0
	var lock_second: PlayerState = PlayerState.new()
	lock_second.id = "m2"
	lock_second.targetable = true
	lock_second.x = 40.0
	var lock_npcs: Array[PlayerState] = [lock_first, lock_second]
	_check(TutorialGuide.target_of(TutorialGuide.STEP_HUNT, "campina", Vector2.ZERO, lock_npcs, field_exits) == Vector2(30.0, 0.0), "foco: o mais perto no começo")
	_check(TutorialGuide.target_of(TutorialGuide.STEP_HUNT, "campina", Vector2(45.0, 0.0), lock_npcs, field_exits) == Vector2(30.0, 0.0), "foco: não troca por outro mais perto")
	# Perseguindo o jogador ele pode ficar perto de um acampamento: continua sendo o foco.
	var lock_chest: ChestInfo = ChestInfo.new()
	lock_chest.x = 30.0
	var lock_chests: Array[ChestInfo] = [lock_chest]
	_check(TutorialGuide.target_of(TutorialGuide.STEP_HUNT, "campina", Vector2(45.0, 0.0), lock_npcs, field_exits, lock_chests) == Vector2(30.0, 0.0), "foco: perto de acampamento continua o foco")
	lock_first.dead = true
	_check(TutorialGuide.target_of(TutorialGuide.STEP_HUNT, "campina", Vector2(45.0, 0.0), lock_npcs, field_exits) == Vector2(40.0, 0.0), "foco: morreu, vai para o próximo")
	TutorialGuide.locked_monster_id = ""
	var no_monsters: Array[PlayerState] = [smith]
	_check(TutorialGuide.target_of(TutorialGuide.STEP_SKILL, "campina", own, no_monsters, field_exits) == null, "sem monstro à vista: sem linha")
	for language: String in ["pt", "en"]:
		I18n.set_language(language, false)
		for step: int in range(TutorialGuide.STEP_SMITH, TutorialGuide.STEP_DONE):
			var key: String = TutorialOverlay.text_key(step)
			_check(I18n.t(key) != key, "texto do passo %d (%s)" % [step, language])
		for key: String in TutorialGuide.SMITH_HINTS:
			_check(I18n.t(key) != key, "dica do Ferreiro %s (%s)" % [key, language])
		_check(I18n.t("tutorial.hint_title") != "tutorial.hint_title" and I18n.t("tutorial.next") != "tutorial.next" and I18n.t("tutorial.got_it") != "tutorial.got_it", "botões do quadrado (%s)" % language)
		_check(I18n.t("tutorial.step_1_pc") != "tutorial.step_1_pc" and I18n.t("tutorial.done") != "tutorial.done", "textos do PC e do fim (%s)" % language)
	I18n.set_language("pt", false)
	return true


## Áudio ([CLI-17]): os 4 barramentos existem com o Master limitado; o volume de cada um é guardado à parte; música e
## som sem arquivo não fazem nada (silêncio, sem erro).
func _test_audio() -> bool:
	AudioBuses.ensure()
	AudioBuses.ensure()
	for bus_name: String in AudioBuses.CHILDREN:
		_check(AudioServer.get_bus_index(bus_name) != -1, "barramento %s existe" % bus_name)
		_check(AudioServer.get_bus_send(AudioServer.get_bus_index(bus_name)) == AudioBuses.MASTER, "%s sai no Master" % bus_name)
	_check(AudioServer.get_bus_count() == 1 + AudioBuses.CHILDREN.size(), "ensure() duas vezes não duplica barramento")
	_check(AudioServer.get_bus_effect_count(0) == 1, "Master tem o limitador")
	var saved: float = LocalSettings.bus_volume(AudioBuses.MUSIC)
	LocalSettings.set_bus_volume(AudioBuses.MUSIC, 0.3)
	_check(is_equal_approx(LocalSettings.bus_volume(AudioBuses.MUSIC), 0.3), "volume da música guardado")
	_check(is_equal_approx(LocalSettings.bus_volume(AudioBuses.SFX), 1.0), "sons não mudam com a música")
	_check(is_equal_approx(AudioServer.get_bus_volume_db(AudioServer.get_bus_index(AudioBuses.MUSIC)), linear_to_db(0.3)), "música aplicada no barramento")
	LocalSettings.set_bus_volume(AudioBuses.NOTIFICATION, 0.0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.NOTIFICATION)), "0 = barramento mudo")
	LocalSettings.set_bus_volume(AudioBuses.NOTIFICATION, 1.0)
	LocalSettings.set_bus_volume(AudioBuses.MUSIC, saved)
	_check(MusicPlayer.find_path("mapa_que_nao_existe").is_empty(), "música sem arquivo = silêncio")
	_check(MusicPlayer.find_path("").is_empty(), "sem id = silêncio")
	_check(AbilityVisuals.sound("knight_attack") == "swing_heavy", "espada: golpe pesado")
	_check(AbilityVisuals.sound("arcane_nova") == "cast_big", "magia grande: som de magia")
	_check(AbilityVisuals.sound("habilidade_que_nao_existe").is_empty(), "habilidade sem animação = sem som")
	_check(Footsteps.surface_at(0.0, 0.0) == Footsteps.STONE, "passos: o meio da praça do lobby é pedra")
	_check(Footsteps.surface_at(20.0, 0.0) == Footsteps.GRASS, "passos: o gramado do lobby é grama")
	_check(Footsteps.surface_at(9999.0, 0.0) == Footsteps.GRASS, "passos: fora do mapa = grama")
	for surface: String in Footsteps.SOUND_OF:
		_check(ResourceLoader.exists("res://assets/sounds/passos/%s.wav" % Footsteps.SOUND_OF[surface]), "passos: existe o som do chão " + surface)
	var steps: Footsteps = Footsteps.new()
	for i: int in 40:
		steps.update(0.1, 0.0, Vector3.ZERO, true)
	SoundPlayer.play("som_que_nao_existe")
	SoundPlayer.play_notification("som_que_nao_existe")
	return true


## Menu → Tickets ([SOC-10]): monta o painel com tickets falsos e abre as fichas (equipe com ticket aberto → "Marcar em
## andamento" e "Responder e fechar"; jogador com ticket respondido → a resposta; limite de 3 → "Novo ticket" desligado).
## A ficha só aparece ao tocar num item: sem este teste, um erro nela só apareceria no aparelho.
func _test_tickets_panel() -> bool:
	var panel: TicketsPanel = TicketsPanel.new()
	var open: TicketInfo = TicketInfo.from_dict({"id": "a", "kind": "bug", "status": "open", "title": "Preso na pedra",
		"text": "Linha 1\nLinha 2", "createdAt": 1765300000000.0, "playerName": "Ana", "device": "Moto G (Android 14)",
		"platform": "android", "pack": 220, "zone": "campina", "x": 12.5, "z": -3.0})
	var answered: TicketInfo = TicketInfo.from_dict({"id": "b", "kind": "idea", "status": "closed", "title": "Montarias",
		"text": "Cavalos", "createdAt": 1765300000000.0, "closedAt": 1765390000000.0, "reply": "Anotado!", "staffName": "patara"})
	_check(answered.kind == TicketInfo.KIND_IDEA and answered.status_text() == "Respondido", "ticket lido do servidor")
	panel.set_staff(true)
	panel.show_all([open, answered] as Array[TicketInfo])
	panel._open_detail(open, true)
	var texts: PackedStringArray = _visible_texts(panel._detail_box)
	_check(texts.has("Marcar em andamento") and texts.has("Responder e fechar"), "ficha da equipe: botões de atender")
	_check(", ".join(texts).contains("Moto G (Android 14)"), "ficha da equipe: aparelho do jogador")
	panel.show_mine([open, open, answered] as Array[TicketInfo], 3, 3)
	_check(panel._new_button.disabled, "3 abertos: \"Novo ticket\" desligado")
	panel._open_detail(answered, false)
	texts = _visible_texts(panel._detail_box)
	_check(texts.has("Anotado!") and not texts.has("Responder e fechar"), "ficha do jogador: resposta, sem botões da equipe")
	panel.free()
	return true


## Estado da Loja de teste ([JOGO-27]): vitrine com banner e 3 ofertas, uma aura possuída e uma não.
func _premium_fixture(extra: Dictionary = {}) -> PremiumState:
	var product := func(id: String, category: String, price: int, base: int, cosmetic: Dictionary = {}, owned: bool = false) -> Dictionary:
		var entry: Dictionary = {"id": id, "category": category, "name": "Nome %s" % id, "description": "Desc", "price": price,
			"basePrice": base, "discount": 0 if price == base else 100 - price * 100 / base, "once": not cosmetic.is_empty(), "owned": owned}
		if not cosmetic.is_empty():
			entry["cosmetic"] = cosmetic
		return entry
	var data: Dictionary = {
		"diamonds": 1000,
		"products": [
			product.call("aura_arcane", "visual", 600, 600, {"id": "aura_arcane", "kind": "aura", "set": null}, true),
			product.call("aura_ember", "visual", 480, 600, {"id": "aura_ember", "kind": "aura", "set": null}),
			product.call("vip_30d", "vip", 240, 300),
			product.call("bag_slots", "convenience", 250, 250),
			product.call("rename", "convenience", 300, 300),
		],
		"packs": [],
		"showcase": {
			"banner": {"productId": "vip_30d", "price": 240, "basePrice": 300, "discount": 20, "endsIn": 190000},
			"daily": [
				{"productId": "aura_ember", "price": 480, "basePrice": 600, "discount": 20, "endsIn": 3600},
				{"productId": "bag_slots", "price": 250, "basePrice": 250, "discount": 0, "endsIn": 3600},
				{"productId": "aura_arcane", "price": 600, "basePrice": 600, "discount": 0, "endsIn": 3600},
			],
		},
		"cosmetics": ["aura_arcane"],
		"wardrobe": {"sets": {}, "weapons": {}, "aura": "aura_arcane", "trail": null},
		"bagSlots": 0,
		"rename": {"price": 300, "availableIn": 0, "reserved": [{"username": "Antigo", "expiresIn": 86400}]},
		"guest": false,
	}
	data.merge(extra, true)
	return PremiumState.from_dict(data)


## Loja premium nova ([JOGO-27]): vitrine com cartões, preço riscado, "Adquirido"/"Usar", preço que mudou.
func _test_premium_showcase() -> bool:
	var state: PremiumState = _premium_fixture()
	_check(state.banner != null and state.banner.discount == 20 and state.daily.size() == 3, "vitrine lida do servidor")
	_check(state.owns("aura_arcane") and not state.owns("aura_ember") and state.wardrobe_aura == "aura_arcane", "cosméticos e Guarda-roupa lidos")
	_check(state.rename_price == 300 and state.rename_reserved.size() == 1, "troca de nome lida")
	var shop: PremiumShopPanel = PremiumShopPanel.new()
	shop.show_state(state)
	var cards: int = 0
	for child: Node in shop._list.find_children("Card_*", "PanelContainer", true, false):
		if not child.is_queued_for_deletion():
			cards += 1
	_check(cards == 4, "vitrine: banner + 3 ofertas em cartões (%d)" % cards)
	# PC ([CLI-15]): janela larga põe os cartões em 2 colunas; estreita, em 1.
	shop.fit_width(1100.0)
	_check(shop._columns == 2 and shop.custom_minimum_size.x == 1100.0, "loja larga: cartões em 2 colunas")
	shop.fit_width(0.0)
	_check(shop._columns == 1 and shop.custom_minimum_size.x == PixelMenuPanel.PANEL_WIDTH_PX, "loja estreita: 1 coluna")
	var texts: String = ", ".join(_visible_texts(shop._list))
	_check(texts.contains("acaba em"), "oferta mostra o contador")
	_check(texts.contains("Adquirido") and texts.contains("Usar"), "cosmético que tem: Adquirido + Usar")
	shop.open_product("aura_ember")
	texts = ", ".join(_visible_texts(shop._list))
	_check(texts.contains("Voltar à lista") and texts.contains("Comprar · 480"), "detalhe com o preço com desconto")
	shop._arm("aura_ember")
	var bought: Array = []
	shop.buy_requested.connect(func(id: String, price: int) -> void: bought.append([id, price]))
	shop._buy("aura_ember")
	_check(bought == [["aura_ember", 480]], "comprar manda o preço mostrado")
	shop.show_price_changed("aura_ember", 600)
	_check(shop._confirm_id == "aura_ember" and not shop._busy, "preço mudou: pede confirmação de novo")
	var guest: PremiumShopPanel = PremiumShopPanel.new()
	guest.show_state(_premium_fixture({"guest": true}))
	_check(", ".join(_visible_texts(guest._list)).contains(I18n.t(PremiumShopPanel.GUEST_TEXT)), "convidado: pede para criar conta")
	shop.free()
	guest.free()
	return true


## Guarda-roupa ([JOGO-37]): "Nenhuma" + o que tem; o que não tem leva à Loja; escolher emite o pedido.
func _test_wardrobe_view() -> bool:
	var view: WardrobeView = WardrobeView.new()
	view.show_state(_premium_fixture(), null)
	var owned: Button = view.find_child("Choice_aura_arcane", true, false) as Button
	var locked: Button = view.find_child("Choice_aura_ember", true, false) as Button
	_check(owned != null and locked != null, "auras no Guarda-roupa")
	_check(locked != null and locked.text.contains("na Loja"), "a que não tem aparece com o selo da Loja")
	var asked: Array = []
	view.wardrobe_set_requested.connect(func(kind: String, set_name: String, id: String) -> void: asked.append([kind, set_name, id]))
	var shop_asked: Array[String] = []
	view.shop_requested.connect(func(id: String) -> void: shop_asked.append(id))
	if owned != null:
		owned.pressed.emit()
	if locked != null:
		locked.pressed.emit()
	_check(asked == [["aura", "", "aura_arcane"]], "escolher a aura que tem pede ao servidor")
	_check(shop_asked == ["aura_ember"], "a que não tem abre a Loja")
	view.free()
	return true


## Visual cosmético no personagem ([JOGO-37]): PlayerState lê cosmetics e avisa; skin sem malha cai na peça normal.
func _test_player_cosmetics() -> bool:
	var state: PlayerState = PlayerState.new()
	var changed: Array[int] = [0]
	state.look_changed.connect(func() -> void: changed[0] += 1)
	var look: Dictionary = {"head": "knight_helm", "chest": "knight_plate", "feet": "knight_greaves"}
	state.set_look(look, {}, {"set": "skin_set_knight", "aura": "aura_arcane", "lixo": "x"})
	_check(changed[0] == 1 and state.cosmetics == {"set": "skin_set_knight", "aura": "aura_arcane"}, "cosmetics lidos (só as chaves conhecidas)")
	state.set_look(look, {}, {"set": "skin_set_knight", "aura": "aura_arcane"})
	_check(changed[0] == 1, "igual: não avisa de novo")
	state.set_look(look, {}, {})
	_check(changed[0] == 2 and state.cosmetics.is_empty(), "sem cosmetics: volta ao normal")
	var cosmetics: Dictionary[String, String] = {"set": "skin_set_knight"}
	_check(ItemModels.shown_model_path("head", "knight_helm", cosmetics, Protocol.BODY_MALE) == ItemModels.model_path("knight_helm", Protocol.BODY_MALE),
		"skin ainda sem malha: aparece a peça normal")
	_check(ItemModels.skin_model_path("nao_existe", "head", Protocol.BODY_MALE).is_empty(), "skin desconhecida: sem malha")
	var effects: CosmeticEffects = CosmeticEffects.new()
	effects.bind(state)
	state.set_look(look, {}, {"aura": "aura_ember", "trail": "trail_stardust"})
	_check(effects.aura_id() == "aura_ember" and effects.trail_id() == "trail_stardust", "aura e rastro seguem o estado")
	effects.free()
	return true


## Trocar o nome ([JOGO-38]): proibido/inválido avisa sem enviar; espera mostra a data; reservado volta sem espera.
func _test_rename_panel() -> bool:
	var panel: RenamePanel = RenamePanel.new()
	panel.show_state(_premium_fixture(), "Atual")
	var sent: Array = []
	panel.rename_requested.connect(func(name: String, price: int) -> void: sent.append([name, price]))
	_check(not panel.name_problem("Adm1n").is_empty() and not panel.name_problem("ab").is_empty(), "proibido e curto avisam")
	_check(not panel.name_problem("Atual").is_empty(), "igual ao atual avisa")
	panel._field.text = "Admin_9"
	panel._on_confirm()
	_check(sent.is_empty() and not panel._message.text.is_empty(), "nome proibido não é enviado")
	_check(panel.find_child("Reserved_Antigo", true, false) != null and panel.is_reserved_mine("antigo"), "nome reservado: botão Voltar")
	panel._field.text = "NovoNome"
	panel._on_confirm()
	panel._on_confirm()
	_check(sent == [["NovoNome", 300]], "dois toques trocam pelo preço mostrado")
	var waiting: RenamePanel = RenamePanel.new()
	waiting.show_state(_premium_fixture({"rename": {"price": 300, "availableIn": 20 * 86400, "reserved": []}}), "Atual")
	_check(waiting._wait_label.text.contains("Você poderá trocar em"), "na espera mostra a data")
	panel.free()
	waiting.free()
	return true


## Tela de troca ([SOC-05]): moedas digitadas valem depois de aplicadas; "Aplicar valor" não confirma; "Tudo"/"Zerar".
func _test_trade_panel() -> bool:
	var panel: TradePanel = TradePanel.new()
	panel.set_gold(500)
	var state: TradeState = TradeState.from_dict({"partnerId": "b", "partnerName": "Fulano", "mine": {"items": [], "gold": 0}, "theirs": {"items": [], "gold": 30}, "myConfirmed": false, "theirConfirmed": true, "confirmIn": 0.0})
	panel.show_state(state)
	var offers: Array = []
	var confirms: Array = []
	panel.offer_changed.connect(func(uids: Array[String], gold: int) -> void: offers.append([uids.size(), gold]))
	panel.confirm_pressed.connect(func() -> void: confirms.append(1))
	panel._gold_field.text = "9x9"
	panel._on_gold_text_changed("9x9")
	_check(panel._gold_field.text == "99" and offers.is_empty(), "só dígitos e nada é enviado a cada tecla")
	_check(panel._confirm_button.text == "Aplicar valor" and not panel._confirm_button.disabled, "valor novo: botão vira Aplicar")
	panel._on_confirm_pressed()
	_check(offers == [[0, 99]] and confirms.is_empty(), "Aplicar manda a oferta e não confirma")
	panel._gold_field.text = "9999"
	panel._commit_gold()
	_check(offers.back() == [0, 500] and panel._gold_field.text == "500", "passou do que tem: limita às moedas")
	panel.free()
	return true


## Textos de [Label]/[Button] dentro de [param root] (ignora os que vão ser apagados).
func _visible_texts(root: Node) -> PackedStringArray:
	var texts: PackedStringArray = []
	for node: Node in root.find_children("*", "", true, false):
		if node.is_queued_for_deletion() or _queued_ancestor(node, root):
			continue
		if node is Label:
			texts.append((node as Label).text)
		elif node is Button:
			texts.append((node as Button).text)
	return texts


func _queued_ancestor(node: Node, root: Node) -> bool:
	var current: Node = node.get_parent()
	while current != null and current != root:
		if current.is_queued_for_deletion():
			return true
		current = current.get_parent()
	return false


func _action_has_key(action: StringName, key: Key) -> bool:
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == key:
			return true
	return false


func _check_ui_controls(hud: Hud, ui_size: Vector2i, where: String) -> void:
	var screen: Rect2 = Rect2(Vector2.ZERO, Vector2(ui_size)).grow(1.0)
	for node: Node in hud.find_children("*", "Control", true, false):
		var control: Control = node as Control
		if not control.is_visible_in_tree():
			continue
		if not (control is BaseButton or control is LineEdit):
			continue
		var rect: Rect2 = control.get_global_rect()
		var label: String = "%s em %s: %s" % [where, ui_size, hud.get_path_to(control)]
		# PC: janela alta encolhida para caber com folga ([method Hud._fit_desktop_panel]); no mouse o mínimo de toque
		# vale na escala da janela.
		var shrink: float = control.get_global_transform().get_scale().y if InputActions.is_desktop() else 1.0
		_check(minf(rect.size.x, rect.size.y) >= PixelMenuPanel.TOUCH_MIN_PX * shrink - 0.5,
			"botão pequeno demais (%.0f×%.0f px): %s" % [rect.size.x, rect.size.y, label])
		if not _inside_scroll(control):
			_check(screen.encloses(rect), "fora da tela (%s): %s" % [rect, label])
		if control.get_parent() != null and control.get_parent().get_parent() is PixelTabBar:
			_check_tab_text(control as Button, label)


## Login/cadastro e escolha de personagem no PC ([method PixelMenuPanel.keep_center_column]): numa tela 16:9 a coluna
## fica no meio com no máximo 720 px (antes o formulário esticava até as bordas) e acompanha a janela mudando.
func _check_center_column() -> void:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(2276, 1280)
	root.add_child(viewport)
	var column: Control = Control.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport.add_child(column)
	PixelMenuPanel.keep_center_column(column, 720.0, 40.0)
	await process_frame
	_check(is_equal_approx(column.size.x, 640.0) and is_equal_approx(column.get_rect().get_center().x, 1138.0),
		"coluna do login no meio com 720 px numa tela 16:9 (veio %s)" % column.get_rect())
	viewport.size = Vector2i(600, 1280)
	await process_frame
	_check(is_equal_approx(column.size.x, 520.0), "coluna acompanha a janela estreita (veio %s)" % column.get_rect())
	viewport.free()


## [PixelTabBar]: tocar acende a aba e avisa; [method PixelTabBar.select] acende sem avisar; a escolhida tem outro
## fundo (aba de pasta) e a sub-aba é outro desenho (só o traço embaixo). Loja: sub-abas só dentro de "Loja".
func _check_tab_bar() -> void:
	var bar: PixelTabBar = PixelTabBar.new()
	bar.add_tab("a", "A")
	bar.add_tab("b", "B")
	var picked: Array[String] = []
	bar.tab_selected.connect(func(id: String) -> void: picked.append(id))
	bar.select("a")
	_check(picked.is_empty() and bar.selected == "a", "PixelTabBar.select acende sem emitir")
	bar.get_tab("b").pressed.emit()
	_check(picked == ["b"] and bar.selected == "b", "tocar na aba acende e emite tab_selected")
	_check(bar.get_tab("a").get_theme_stylebox("normal") != bar.get_tab("b").get_theme_stylebox("normal"),
		"aba escolhida tem outro fundo")
	var sub: PixelTabBar = PixelTabBar.new(PixelTabBar.Level.SUB)
	sub.add_tab("x", "X")
	sub.select("x")
	_check(sub.get_tab("x").get_theme_stylebox("normal") is StyleBoxFlat
		and bar.get_tab("b").get_theme_stylebox("normal") is StyleBoxTexture, "sub-aba tem outro desenho que a aba de pasta")
	bar.free()
	sub.free()
	var shop: PremiumShopPanel = PremiumShopPanel.new()
	_check(not shop._product_bar.visible and shop._main_bar.selected == "showcase",
		"Loja abre na Vitrine, sem as sub-abas de produto")
	shop._main_bar.get_tab(PremiumShopPanel._MAIN_PRODUCTS).pressed.emit()
	_check(shop._product_bar.visible and shop._tab == PremiumState.CATEGORY_VISUAL, "Loja mostra as sub-abas, começando no Visual")
	shop._product_bar.get_tab(PremiumState.CATEGORY_VIP).pressed.emit()
	shop._main_bar.get_tab("history").pressed.emit()
	_check(not shop._product_bar.visible and shop._tab == "history", "Histórico esconde as sub-abas")
	shop._main_bar.get_tab(PremiumShopPanel._MAIN_PRODUCTS).pressed.emit()
	_check(shop._tab == PremiumState.CATEGORY_VIP, "voltar para Loja reabre a última sub-aba")
	shop.free()


## Aba de [PixelTabBar]: o texto cabe inteiro (sem "…": "Conveniência" na Loja, "Meus anúncios" no Mercado).
func _check_tab_text(button: Button, label: String) -> void:
	var font: Font = button.get_theme_font("font")
	var font_px: int = button.get_theme_font_size("font_size")
	var text_px: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x
	var style: StyleBox = button.get_theme_stylebox("normal")
	var icon_px: float = 0.0
	if button.icon != null:
		icon_px = button.icon.get_width() + button.get_theme_constant("h_separation")
	var room: float = button.size.x - style.get_content_margin(SIDE_LEFT) - style.get_content_margin(SIDE_RIGHT) - icon_px
	_check(text_px <= room + 0.5, "texto da aba não cabe (%.0f de %.0f px): %s" % [text_px, room, label])


## Nome legível da janela: a classe do script (RankingPanel...) ou o nome do nó.
func _panel_label(panel: PanelContainer) -> String:
	var script: Script = panel.get_script() as Script
	if script != null and script.get_global_name() != &"":
		return String(script.get_global_name())
	return String(panel.name)


func _inside_scroll(control: Control) -> bool:
	var parent: Node = control.get_parent()
	while parent != null:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false


# --- Idiomas e moeda ([CLI-16]) ---

## Acentos do português: texto com eles numa tela em inglês = algo ficou sem tradução.
const PT_ACCENTS: String = "ãõçáéíóúâêôàÃÕÇÁÉÍÓÚÂÊÔ"


## pt.json e en.json com as mesmas chaves; toda chave do servidor (server_keys.json) nos dois, com os mesmos marcadores
## e o português igual ao do servidor; marcadores iguais entre os idiomas em toda chave.
func _test_i18n_keys() -> bool:
	var pt: Dictionary = _json("res://i18n/pt.json")
	var en: Dictionary = _json("res://i18n/en.json")
	var server: Dictionary = _json("res://i18n/server_keys.json")
	_check(pt.size() > 0 and pt.size() == en.size(), "pt.json e en.json com o mesmo número de chaves (%d × %d)" % [pt.size(), en.size()])
	for key: Variant in pt:
		_check(en.has(key), "en.json tem a chave %s" % key)
		if en.has(key):
			_check(_markers(str(pt[key])) == _markers(str(en[key])), "marcadores iguais em pt/en: %s" % key)
	for key: Variant in en:
		_check(pt.has(key), "pt.json tem a chave %s (está só no en.json)" % key)
	var messages: Dictionary = server.get("messages", {})
	var catalog: Dictionary = server.get("catalog", {})
	_check(messages.size() > 100 and catalog.size() > 100, "server_keys.json com frases e catálogo")
	for key: Variant in messages:
		var entry: Dictionary = messages[key]
		_check(pt.get(key, "") == entry.get("pt", "?"), "pt.json = português do servidor: %s" % key)
		var params: PackedStringArray = []
		for name: Variant in entry.get("params", []):
			params.append(str(name))
		params.sort()
		_check(_markers(str(en.get(key, ""))) == params, "en.json com os marcadores do servidor: %s" % key)
	for key: Variant in catalog:
		_check(pt.get(key, "") == catalog[key] and en.has(key), "catálogo do servidor em pt/en: %s" % key)
	return true


## t(): troca em uma passada (nome "{name}" sai igual), reserva em português, chave faltando = a chave, BBCode escapado.
func _test_i18n_t() -> bool:
	I18n.set_language("pt", false)
	_check(I18n.t("srv.group.already_member", {"name": "{name}"}) == "{name} já está no seu grupo.", "uma passada: valor com {} sai igual")
	_check(I18n.fill("{a}{b}", {"a": "{b}", "b": "x"}) == "{b}x", "uma passada: o valor nunca vira marcador")
	_check(I18n.fill("{falta}", {}) == "{falta}", "marcador sem valor fica como está")
	_check(I18n.t("chave.que.nao.existe") == "chave.que.nao.existe", "chave faltando nos dois: a própria chave")
	_check(I18n.t_rich("chat.to", {"name": "[b]x"}) == "para [lb]b]x", "t_rich escapa BBCode nos valores")
	_check(I18n.tn("shop.stones", 1) == "1 pedra" and I18n.tn("shop.stones", 3) == "3 pedras", "plural .one/.other")
	I18n.set_language("en", false)
	_check(I18n.t("common.back") == "Back", "inglês: common.back")
	_check(I18n.item_name("knight_sword", "x") == "Longsword", "nome do item pelo id no inglês")
	_check(I18n.item_name("nao_existe", "Reserva") == "Reserva", "item sem chave: nome do servidor")
	I18n.set_language("pt", false)
	_check(I18n.item_name("knight_sword") == "Espada longa", "nome do item pelo id no português")
	return true


## Número, dinheiro, tempo e data nos dois idiomas.
func _test_i18n_format() -> bool:
	_check(I18nFormat.number(1300, 0, "pt") == "1.300" and I18nFormat.number(1300, 0, "en") == "1,300", "milhar pt/en")
	_check(I18nFormat.number(1.5, 1, "pt") == "1,5" and I18nFormat.number(1.5, 1, "en") == "1.5", "decimal pt/en")
	_check(I18nFormat.number(2.0, 2, "pt") == "2" and I18nFormat.number(0.25, 2, "en") == "0.25", "casas zeradas somem")
	_check(I18nFormat.number(-1234567, 0, "pt") == "-1.234.567", "negativo com milhar")
	_check(I18nFormat.money(490, "BRL", "pt") == "R$ 4,90" and I18nFormat.money(499, "USD", "pt") == "US$ 4,99", "moeda em português")
	_check(I18nFormat.money(499, "USD", "en") == "$4.99" and I18nFormat.money(490, "BRL", "en") == "R$4.90", "moeda em inglês")
	_check(I18nFormat.money(999900, "USD", "en") == "$9,999.00", "moeda com milhar")
	I18n.set_language("en", false)
	_check(I18nFormat.duration(2 * 86400 + 4 * 3600) == "2d 4h" and I18nFormat.duration(30) == "1 min", "tempo em inglês")
	var noon: float = 1794916800000.0
	_check(I18nFormat.date(noon).begins_with("Nov 17") or I18nFormat.date(noon).begins_with("Nov 16") or I18nFormat.date(noon).begins_with("Nov 18"), "data em inglês: " + I18nFormat.date(noon))
	I18n.set_language("pt", false)
	_check(I18nFormat.duration(2 * 86400 + 4 * 3600) == "2 d 4 h", "tempo em português")
	_check(I18nFormat.date(noon).ends_with("/11/2026"), "data em português: " + I18nFormat.date(noon))
	return true


## Moeda pela região do aparelho (nunca pelo idioma) e idioma inicial pelo aparelho.
func _test_locale_currency() -> bool:
	var cases: Dictionary[String, String] = {
		"pt_BR": "BRL", "en_US": "USD", "en_BR": "BRL", "pt": "BRL", "pt_PT": "USD", "fr": "USD", "fr_FR": "USD",
		"pt_BR.UTF-8": "BRL", "pt-BR": "BRL", "pt_BR@euro": "BRL", "C": "USD", "POSIX": "USD", "": "USD", "es_BR": "BRL",
	}
	for raw: String in cases:
		_check(LocaleInfo.currency_for_locale(raw) == cases[raw], "moeda de '%s' = %s (veio %s)" % [raw, cases[raw], LocaleInfo.currency_for_locale(raw)])
	_check(LocaleInfo.initial_language("pt_PT") == "pt" and LocaleInfo.initial_language("pt_BR") == "pt", "aparelho em português abre em português")
	_check(LocaleInfo.initial_language("en_US") == "en" and LocaleInfo.initial_language("es_ES") == "en" and LocaleInfo.initial_language("") == "en", "outro idioma abre em inglês")
	var pack: PremiumState.Pack = PremiumState.Pack.new()
	pack.prices = {"BRL": 490, "USD": 499}
	I18n.set_language("en", false)
	_check(pack.price_text("BRL") == "R$4.90" and pack.price_text("USD") == "$4.99", "pacote: preço na moeda pedida, formato do idioma")
	I18n.set_language("pt", false)
	_check(pack.price_text("USD") == "US$ 4,99", "trocar o idioma não muda a moeda, só o formato")
	return true


## Frase do servidor por chave nos dois idiomas; sem chave (servidor antigo), o message.
## Horda ([JOGO-42]): o [HordeClient] lê as mensagens do servidor, guarda o estado e o fim da partida (que espera a cena
## do lobby), e o item "bag" (Sacola de horda) é lido como empilhável.
func _test_horde_client() -> bool:
	var sent: Array[String] = []
	var client: HordeClient = HordeClient.new(func(type: String, _data: Dictionary) -> void: sent.append(type))
	var states: Array[HordeData.State] = []
	client.state_changed.connect(func(state: HordeData.State) -> void: states.append(state))
	_check(client.handle(Protocol.MSG_HORDE_STATE, {"phase": "wave", "wave": 7, "secondsLeft": 0, "monstersAlive": 14, "monstersTotal": 20, "myVote": null,
			"members": [{"id": "a", "name": "A", "dead": false, "offline": false, "voted": false}, {"id": "b", "name": "B", "dead": true, "offline": true, "voted": true}]}), "horde_state é da Horda")
	_check(states.size() == 1 and client.state.wave == 7 and client.state.monsters_alive == 14, "estado lido")
	_check(client.state.is_dead("b") and not client.state.is_dead("a") and client.state.dead_count() == 1, "mortos do estado")
	_check(client.state.my_vote == "", "sem voto = vazio")
	_check(not client.handle("snapshot", {}), "mensagem de outro assunto não é da Horda")
	client.handle(Protocol.MSG_HORDE_RESULT, {"outcome": "left", "wave": 10, "gold": 500, "xp": 12.5, "bags": 1, "level": 3})
	var result: HordeData.Result = client.take_result()
	_check(result != null and result.outcome == HordeData.OUTCOME_LEFT and result.wave == 10 and result.bags == 1, "fim da partida guardado")
	_check(client.take_result() == null, "o fim só aparece uma vez")
	client.on_welcome(true, {"horde": {"radius": 20.0}})
	_check(is_equal_approx(client.radius, 20.0), "raio da arena do welcome")
	client.on_welcome(false, {})
	_check(client.state == null and client.radius == 0.0, "fora da Horda esquece a partida")
	client.send_queue()
	client.send_vote(HordeData.VOTE_LEAVE)
	client.send_bag_open("u1")
	_check(sent == ["horde_queue", "horde_vote", "horde_bag_open"], "pedidos enviados: " + str(sent))
	var bag: InventoryState.Item = InventoryState.Item.from_dict({"uid": "u1", "itemId": "horde_bag_5", "name": "Sacola de horda +5", "kind": "bag", "count": 3, "maxStack": 99})
	_check(bag.kind == "bag" and bag.is_stackable() and bag.count == 3 and bag.level == 5, "Sacola de horda é empilhável e mostra o +N (nível 5)")
	return true


func _test_server_text() -> bool:
	var data: Dictionary = {"key": "srv.exit.soon_levels", "params": {"map": "campina", "min": 0, "max": 5}, "message": "Em breve: x"}
	I18n.set_language("en", false)
	_check(ServerText.resolve(data) == "Coming soon: Novice Meadow (lv 0-5).", "frase do servidor em inglês: " + ServerText.resolve(data))
	var cooldown: Dictionary = {"key": "srv.cast.cooldown", "params": {"ability": "punch", "seconds": 1.5}, "message": ""}
	_check(ServerText.resolve(cooldown) == "Punch recharges in 1.5 s.", "habilidade pelo id e segundos com 1 casa: " + ServerText.resolve(cooldown))
	var named: Dictionary = {"key": "srv.friend.removed", "params": {"name": "common.back"}, "message": ""}
	_check(ServerText.resolve(named) == "common.back was removed from your friends.", "nome de jogador vai cru (nunca traduzido)")
	I18n.set_language("pt", false)
	_check(ServerText.resolve(data) == "Em breve: Campina dos Novatos (nv 0-5).", "frase do servidor em português: " + ServerText.resolve(data))
	_check(ServerText.resolve({"code": "x", "message": "Antigo"}) == "Antigo", "sem key: mostra o message")
	_check(ServerText.resolve({"key": "srv.nao.existe", "message": "Reserva"}) == "Reserva", "key desconhecida: mostra o message")
	return true


## Nós que mostram texto de jogador (chat, nome sobre a cabeça, ticket) com o auto-translate desligado.
func _test_player_text_nodes() -> bool:
	var chat: ChatPanel = ChatPanel.new()
	root.add_child(chat)
	await process_frame
	_check(chat._log.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED, "chat: log sem auto-translate")
	await _check_admin_hint(chat)
	var huge: InventoryState.Item = InventoryState.Item.new()
	var started: int = Time.get_ticks_msec()
	BlacksmithPanel.preview_fusion(huge, 1.0e43)
	_check(Time.get_ticks_msec() - started < 1000, "fusão: prévia com experiência astronômica (peça do /upgrade 1000) não trava")
	chat.queue_free()
	var holder: Node3D = Node3D.new()
	root.add_child(holder)
	ChatBubble.show_on(holder, "common.back")
	await process_frame
	var bubble: ChatBubble = holder.get_node_or_null("ChatBubble") as ChatBubble
	_check(bubble != null and bubble._label != null and bubble._label.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED, "balão do chat sem auto-translate")
	holder.queue_free()
	var tickets: TicketsPanel = TicketsPanel.new()
	root.add_child(tickets)
	await process_frame
	var ticket: TicketInfo = TicketInfo.from_dict({"id": "t1", "kind": "bug", "title": "common.back", "text": "common.close", "status": "open", "createdAt": 0.0})
	tickets._current = ticket
	tickets._render_detail(false)
	var player_labels: int = 0
	for node: Node in tickets._detail_box.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.text == "common.back" or label.text == "common.close":
			player_labels += 1
			_check(label.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED, "ticket: texto do jogador sem auto-translate")
	_check(player_labels == 2, "ticket: título e texto do jogador mostrados crus")
	tickets.queue_free()
	return true


## Ajuda dos comandos do admin no chat ([JOGO-43]): Tab completa só a parte atual, setas trocam a sugestão, Enter completa
## enquanto falta terminar a parte e envia quando já está completo.
func _check_admin_hint(chat: ChatPanel) -> void:
	chat.visible = true
	chat._text_field.size = Vector2(800.0, 88.0)
	chat._text_field.text = "/give An"
	chat._text_field.caret_column = chat._text_field.text.length()
	chat._on_admin_hint({"text": "/give An", "params": ["/give", "<jogador>", "<item>", "[quantidade]"], "active": 1, "example": "/give Ana knight_helm 1", "start": 6,
		"options": [{"value": "Ana", "label": "online"}, {"value": "Anselmo", "label": "online"}]})
	_check(chat._hint_popup.visible and chat._hint_rows.get_child_count() == 2, "admin hint: lista com 2 sugestões")
	_check(chat._ghost.visible and chat._ghost.text == "a", "admin hint: sugestão apagada mostra só o que falta")
	var down: InputEventKey = InputEventKey.new()
	down.keycode = KEY_DOWN
	down.pressed = true
	chat._on_field_input(down)
	_check(chat._hint_selected == 1 and chat._ghost.text == "selmo", "admin hint: seta para baixo troca a sugestão")
	var tab: InputEventKey = InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	chat._on_field_input(tab)
	_check(chat._text_field.text == "/give Anselmo ", "admin hint: Tab completa só a parte atual, nunca o comando todo")
	chat._on_admin_hint({"text": "/give Anselmo ", "params": ["/give", "<jogador>", "<item>", "[quantidade]"], "active": 2, "example": "", "start": 14, "options": []})
	_check(not chat._hint_options.is_empty() or chat._hint_rows.get_child_count() == 0, "admin hint: sem sugestões a lista fica só com o uso")
	chat._clear_hint()
	_check(not chat._hint_popup.visible, "admin hint: limpar esconde a lista")
	chat.visible = false
	chat._text_field.text = ""


## Nenhum texto com acento escrito direto em scripts/ (fora de comentário, print/push_warning e dos atualizadores, que
## têm tabela própria): todo texto da tela passa pelo [I18n].
func _test_no_hardcoded_pt() -> bool:
	var literal: RegEx = RegEx.create_from_string("\"([^\"\\\\]|\\\\.)*\"")
	# Português sem acento: palavras comuns que não aparecem em ids nem em inglês.
	var pt_words: RegEx = RegEx.create_from_string("\\b(para|com|voce|uma|Pronto|Aperte|Voltar|Fechar|Comprar|Vender|Sair|Entrar|Mochila|moedas|Aguarde|Toque|Escolha|Nenhum|Nada|Novo|Carregando)\\b")
	for path: String in _files_with_extension("res://scripts", "gd"):
		if path.ends_with("boot/updater.gd") or path.ends_with("boot/live_updater.gd"):
			continue
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in range(lines.size()):
			var line: String = lines[i].strip_edges()
			if line.begins_with("#") or line.contains("push_warning") or line.contains("push_error") or line.contains("print("):
				continue
			for found: RegExMatch in literal.search_all(line):
				var text: String = found.get_string()
				var accented: bool = false
				for character: String in PT_ACCENTS:
					if text.contains(character):
						accented = true
						break
				_check(not accented and pt_words.search(text) == null, "texto em português direto no código: %s:%d %s" % [path, i + 1, text])
	return true


## Troca de idioma com a HUD, a Configuração e a Loja abertas: em inglês nenhum texto visível com acento; volta ao
## português na hora.
func _test_language_switch() -> bool:
	var hud_scene: PackedScene = load("res://scenes/ui/hud.tscn") as PackedScene
	var viewport: SubViewport = SubViewport.new()
	viewport.size = Vector2i(720, 1280)
	root.add_child(viewport)
	var hud: Hud = hud_scene.instantiate() as Hud
	viewport.add_child(hud)
	await process_frame
	hud._open_panel(hud._settings_panel)
	await create_timer(UiFx.OPEN_SECONDS + 0.1).timeout
	I18n.set_language("en", false)
	await process_frame
	await process_frame
	var leftover: PackedStringArray = []
	for text: String in _visible_texts(hud):
		# O nome de cada idioma fica na própria língua (botão "Português").
		if text == I18n.t("settings.language.pt"):
			continue
		for character: String in PT_ACCENTS:
			if text.contains(character):
				leftover.append(text)
				break
	_check(leftover.is_empty(), "inglês: nenhum texto visível com acento na Configuração/HUD (%s)" % ", ".join(leftover))
	_check(hud._settings_tab_buttons[Hud.SETTINGS_TAB_VIDEO].text == "Video", "aba Vídeo virou Video na hora")
	hud._open_panel(hud._premium_panel)
	await create_timer(UiFx.OPEN_SECONDS + 0.1).timeout
	leftover.clear()
	for text: String in _visible_texts(hud._premium_panel):
		for character: String in PT_ACCENTS:
			if text.contains(character):
				leftover.append(text)
				break
	_check(leftover.is_empty(), "inglês: Loja sem texto com acento (%s)" % ", ".join(leftover))
	I18n.set_language("pt", false)
	await process_frame
	_check(hud._settings_tab_buttons[Hud.SETTINGS_TAB_VIDEO].text == "Vídeo", "volta ao português na hora")
	viewport.queue_free()
	await process_frame
	return true


func _json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## Marcadores `{nome}` de um texto, ordenados.
func _markers(text: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for found: RegExMatch in RegEx.create_from_string("\\{([a-z_]+)\\}").search_all(text):
		if not out.has(found.get_string(1)):
			out.append(found.get_string(1))
	out.sort()
	return out
