class_name I18n
extends RefCounted
## Idiomas do jogo ([CLI-16]): todo texto que o jogador vê sai daqui por chave (`shop.buy`, `item.<id>.name`), nos
## arquivos `res://i18n/pt.json` e `en.json` (uma chave por texto, um arquivo por idioma).
##
## - [method setup] (chamado pelo [GameBoot] antes da primeira tela; sem autoload, [INFRA-08]) lê os arquivos, registra
##   um [Translation] por idioma no [TranslationServer] (as cenas `.tscn` têm a chave no `text` e o auto-translate do
##   Godot traduz) e escolhe o idioma salvo ou o do aparelho ([LocaleInfo]).
## - Em código: [method t] (com valores `{nome}` trocados em UMA passada: texto de jogador com `{x}` sai igual),
##   [method t_rich] (valores escapados para RichTextLabel), [method tn] (plural `.one`/`.other`) e os nomes por id
##   ([method item_name], [method ability_name], [method map_name], [method npc_name]...).
## - [method set_language] troca na hora: o [TranslationServer] avisa as cenas e o sinal [signal language_changed]
##   (pegue com [method changed]) faz cada tela reconstruir o que montou em código; [method bind] re-texta sozinho.
##
## Chave que falta no idioma → texto em português; falta também em português → a própria chave (o teste acusa).
## Texto de jogador (nome, chat, guilda, ticket) NUNCA passa por aqui e fica com auto-translate desligado
## ([method player_text]), para ninguém forjar um texto do sistema escolhendo um nome igual a uma chave.

## Emitido depois que o idioma muda (as telas montadas em código se reconstroem).
signal language_changed

## Pasta dos arquivos de idioma (`<idioma>.json`).
const DIR: String = "res://i18n"
## Grupo dos nós re-textados sozinhos na troca de idioma ([method bind]).
const BOUND_GROUP: StringName = &"i18n_bound"
## Metadados de [method bind] no nó.
const _META_KEY: StringName = &"i18n_key"
const _META_PARAMS: StringName = &"i18n_params"

## Textos por idioma (idioma → chave → texto). O inglês já vem completado com o português nas chaves que faltam.
static var _strings: Dictionary[String, Dictionary] = {}
static var _language: String = ""
static var _hub: I18n = null


## Carrega os idiomas e escolhe o salvo (ou o do aparelho). Pode ser chamado de novo (depois de uma atualização com
## o jogo aberto): limpa as traduções antigas do [TranslationServer].
static func setup() -> void:
	_strings.clear()
	var reserve: Dictionary = _read(LocaleInfo.LANGUAGES[0])
	for language: String in LocaleInfo.LANGUAGES:
		var own: Dictionary = reserve if language == LocaleInfo.LANGUAGES[0] else _read(language)
		var merged: Dictionary = reserve.duplicate()
		merged.merge(own, true)
		_strings[language] = merged
	TranslationServer.clear()
	for language: String in LocaleInfo.LANGUAGES:
		var translation: Translation = Translation.new()
		translation.locale = language
		var table: Dictionary = _strings[language]
		for key: Variant in table:
			translation.add_message(StringName(str(key)), StringName(str(table[key])))
		TranslationServer.add_translation(translation)
	var saved: String = LocalSettings.language()
	_apply(saved if LocaleInfo.LANGUAGES.has(saved) else LocaleInfo.initial_language(OS.get_locale()))


## Idioma atual (`pt`, `en`).
static func language() -> String:
	if _language == "":
		setup()
	return _language


## Troca o idioma na hora e grava a escolha neste aparelho ([param save] = false: só troca, sem gravar; testes).
static func set_language(language_code: String, save: bool = true) -> void:
	if not LocaleInfo.LANGUAGES.has(language_code):
		push_warning("I18n: idioma desconhecido '%s'" % language_code)
		return
	if save:
		LocalSettings.set_language(language_code)
	if language_code == _language:
		return
	_apply(language_code)
	_rebind_all()
	_events().language_changed.emit()


## Sinal emitido quando o idioma muda (conecte nas telas que montam texto em código).
static func changed() -> Signal:
	return _events().language_changed


## Texto da chave [param key] no idioma atual, com os valores de [param params] no lugar de `{nome}`.
static func t(key: String, params: Dictionary = {}) -> String:
	return fill(raw(key), params)


## Como [method t], mas os valores são escapados para BBCode (o texto vai para um [RichTextLabel]).
static func t_rich(key: String, params: Dictionary = {}) -> String:
	var safe: Dictionary = {}
	for name: Variant in params:
		safe[name] = escape_bbcode(str(params[name]))
	return fill(raw(key), safe)


## Plural simples: `<key>.one` quando [param count] = 1, senão `<key>.other`; `{count}` já vem nos valores.
static func tn(key: String, count: int, params: Dictionary = {}) -> String:
	var all: Dictionary = params.duplicate()
	all["count"] = I18nFormat.number(count)
	return t("%s.%s" % [key, "one" if count == 1 else "other"], all)


## `true` se a chave existe (em algum idioma).
static func has(key: String) -> bool:
	return _table(LocaleInfo.LANGUAGES[0]).has(key) or _table(language()).has(key)


## Texto cru da chave (sem trocar valores): idioma atual → português → a própria chave.
static func raw(key: String) -> String:
	var table: Dictionary = _table(language())
	if table.has(key):
		return str(table[key])
	push_warning("I18n: chave sem texto '%s'" % key)
	return key


## Troca `{nome}` em [param template] pelos valores, em UMA passada (o valor nunca é lido de novo como marcador).
## Marcador sem valor fica como está.
static func fill(template: String, params: Dictionary) -> String:
	if params.is_empty() or template.find("{") < 0:
		return template
	var out: PackedStringArray = []
	var i: int = 0
	while i < template.length():
		var open: int = template.find("{", i)
		if open < 0:
			out.append(template.substr(i))
			break
		var close: int = template.find("}", open + 1)
		if close < 0:
			out.append(template.substr(i))
			break
		out.append(template.substr(i, open - i))
		var name: String = template.substr(open + 1, close - open - 1)
		out.append(_value_text(params[name]) if params.has(name) else template.substr(open, close - open + 1))
		i = close + 1
	return "".join(out)


## Texto de um valor: número inteiro vindo do JSON (float `5.0`) sai `5`, não `5.0`.
static func _value_text(value: Variant) -> String:
	if value is float and is_equal_approx(value, roundf(value)) and absf(value) < 1e15:
		return str(int(value))
	return str(value)


## Escapa `[` para o texto aparecer literal num [RichTextLabel] com BBCode.
static func escape_bbcode(text: String) -> String:
	return text.replace("[", "[lb]")


## Mostra [param text] (que já está pronto) no nó e o re-texta sozinho na troca de idioma pela chave
## [param key] e [param params]. Botão com largura medida pelo texto ([PixelMenuPanel.fit_text_width]) não remede:
## a tela dele se reconstrói no [signal language_changed].
static func bind(node: Node, key: String, params: Dictionary = {}) -> void:
	node.set_meta(_META_KEY, key)
	node.set_meta(_META_PARAMS, params)
	if node is Control:
		(node as Control).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	node.add_to_group(BOUND_GROUP)
	_retext(node)


## Desliga o auto-translate do nó: ele mostra texto de jogador (nome, chat, guilda, ticket), que nunca é traduzido.
static func player_text(node: Node) -> void:
	node.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


# --- Nomes que chegam por id (chaves exportadas pelo servidor: npm run i18n:export) ---

## Nome do item (vestível, material ou poção) pelo id; [param fallback] (o nome do servidor) se não houver.
static func item_name(item_id: String, fallback: String = "") -> String:
	return _catalog("item.%s.name" % item_id, fallback if fallback != "" else item_id)


## Descrição do item pelo id.
static func item_desc(item_id: String, fallback: String = "") -> String:
	return _catalog("item.%s.desc" % item_id, fallback)


## Nome da habilidade pelo id.
static func ability_name(ability_id: String, fallback: String = "") -> String:
	return _catalog("ability.%s.name" % ability_id, fallback if fallback != "" else ability_id)


## Descrição da habilidade pelo id.
static func ability_desc(ability_id: String, fallback: String = "") -> String:
	return _catalog("ability.%s.desc" % ability_id, fallback)


## Nome do conjunto ("Mago", "Cavaleiro"... é o id que vem do servidor).
static func set_name(set_id: String) -> String:
	return _catalog("set.%s" % set_id, set_id)


## Nome do mapa/zona pelo id.
static func map_name(map_id: String, fallback: String = "") -> String:
	return _catalog("map.%s.name" % map_id, fallback if fallback != "" else map_id)


## Nome do NPC pelo tipo (`npc.<kind>.name`).
static func npc_name(kind: String, fallback: String = "") -> String:
	return _catalog("npc.%s.name" % kind, fallback)


## Nome do produto da Loja premium pelo id.
static func product_name(product_id: String, fallback: String = "") -> String:
	return _catalog("product.%s.name" % product_id, fallback if fallback != "" else product_id)


## Descrição do produto da Loja premium pelo id.
static func product_desc(product_id: String, fallback: String = "") -> String:
	return _catalog("product.%s.desc" % product_id, fallback)


## Nome do pacote de Diamantes pelo id ("100 Diamantes").
static func pack_name(pack_id: String, fallback: String = "") -> String:
	return _catalog("pack.%s.name" % pack_id, fallback if fallback != "" else pack_id)


static func _catalog(key: String, fallback: String) -> String:
	var table: Dictionary = _table(language())
	return str(table[key]) if table.has(key) else fallback


static func _table(language_code: String) -> Dictionary:
	if _strings.is_empty():
		setup()
	return _strings.get(language_code, {})


static func _apply(language_code: String) -> void:
	_language = language_code
	TranslationServer.set_locale(language_code)


static func _events() -> I18n:
	if _hub == null:
		_hub = I18n.new()
	return _hub


static func _read(language_code: String) -> Dictionary:
	var path: String = "%s/%s.json" % [DIR, language_code]
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("I18n: sem arquivo %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_warning("I18n: %s não é um objeto JSON" % path)
		return {}
	var out: Dictionary = {}
	var source: Dictionary = parsed
	for key: Variant in source:
		if source[key] is String:
			out[str(key)] = source[key]
	return out


static func _rebind_all() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for node: Node in tree.get_nodes_in_group(BOUND_GROUP):
		_retext(node)


static func _retext(node: Node) -> void:
	var key: String = str(node.get_meta(_META_KEY, ""))
	if key == "":
		return
	var params: Variant = node.get_meta(_META_PARAMS, {})
	node.set("text", t(key, params if params is Dictionary else {}))
