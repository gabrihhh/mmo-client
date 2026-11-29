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
