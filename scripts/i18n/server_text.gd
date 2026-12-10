class_name ServerText
extends RefCounted
## Monta no idioma escolhido a frase que o servidor mandou por chave ([INFRA-15], [CLI-16]): `error` e os avisos
## (`group_notice`, `friend_notice`, `guild_notice`, `trade_notice`, problema da troca) trazem `key` + `params`, e o
## `message` em português de reserva (servidor antigo ou chave que o cliente não conhece).
##
## O nome do param diz como mostrar o valor (ATENÇÃO: = PARAM_NAMES em mmo-server/src/i18n/text.ts):
## `name`/`guild`/`tag`/`zone` = texto do jogador, cru; `item`/`ability`/`map`/`product`/`npc` = id traduzido;
## `date` = ms → data; `seconds` = número com 1 casa; o resto = número inteiro.

## Params que são texto cru (nunca traduzidos).
const RAW_PARAMS: PackedStringArray = ["name", "guild", "tag", "zone"]


## Frase de [param data] (o payload com `key`/`params`/`message`) no idioma atual.
static func resolve(data: Dictionary) -> String:
	var key: String = Protocol.read_string(data, "key")
	var message: String = Protocol.read_string(data, "message")
	if key == "" or not I18n.has(key):
		return message
	var params: Variant = data.get("params", {})
	return I18n.t(key, shown_params(params if params is Dictionary else {}))


## Os params do servidor convertidos para mostrar (ver o comentário do arquivo).
static func shown_params(params: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for name_variant: Variant in params:
		var name: String = str(name_variant)
		var value: Variant = params[name_variant]
		out[name] = _shown(name, value)
	return out


static func _shown(name: String, value: Variant) -> String:
	if RAW_PARAMS.has(name) or not (value is float or value is int):
		match name:
			"item":
				return I18n.item_name(str(value), str(value))
			"ability":
				return I18n.ability_name(str(value), str(value))
			"map":
				return I18n.map_name(str(value), str(value))
			"product":
				return I18n.product_name(str(value), str(value))
			"npc":
				return I18n.npc_name(str(value), str(value))
		return str(value)
	var number: float = float(value)
	match name:
		"date":
			return I18nFormat.date(number)
		"seconds":
			return I18nFormat.number(number, 1)
		"client", "server":
			return str(int(number))
	return I18nFormat.number(number)
