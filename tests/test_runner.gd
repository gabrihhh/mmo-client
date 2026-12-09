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
	"_test_key_bindings",
	"_test_tickets_panel",
]

## Conferências que deram certo / errado (um teste faz várias).
var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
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
	_check(shop._product_bar.visible and shop._main_bar.selected == PremiumShopPanel._MAIN_PRODUCTS,
		"Loja abre em Loja com as sub-abas de produto")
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
