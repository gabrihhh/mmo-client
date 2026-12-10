class_name LocaleInfo
extends RefCounted
## Leitura do locale do aparelho (`OS.get_locale()`) para o idioma inicial e a moeda dos preços ([CLI-16]).
##
## O Godot só sabe a região CONFIGURADA no aparelho (não o chip nem a conta da loja): um brasileiro com o aparelho em
## "English (United States)" vê US$, e Portugal (pt_PT) vê US$ com a tela em português — aceito pelo dono em
## 2026-12-10; a loja real corrige isso depois ([INFRA-14]). Tudo aqui é puro (recebe o texto do locale) para testar.

## Idiomas do jogo. O primeiro é a reserva (texto que falta em outro idioma cai nele).
const LANGUAGES: PackedStringArray = ["pt", "en"]
## Moedas em que o preço dos pacotes é mostrado. ATENÇÃO: = PriceCurrency em mmo-server/src/premium/premium.ts.
const CURRENCY_BRL: String = "BRL"
const CURRENCY_USD: String = "USD"


## Separa [param raw] em idioma e região, minúsculo/maiúsculo: aceita `pt_BR`, `pt-BR`, `pt_BR.UTF-8`, `pt_BR@x`,
## `en_BR` (Windows), `pt`. `C`, `POSIX` e vazio = sem idioma e sem região.
static func parse(raw: String) -> Dictionary[String, String]:
	var text: String = raw.strip_edges()
	for cut: String in [".", "@"]:
		var at: int = text.find(cut)
		if at >= 0:
			text = text.substr(0, at)
	text = text.replace("-", "_")
	if text == "" or text.to_upper() == "C" or text.to_upper() == "POSIX":
		return {"language": "", "region": ""}
	var parts: PackedStringArray = text.split("_", false)
	var language: String = parts[0].to_lower() if parts.size() > 0 else ""
	var region: String = ""
	# Região = a última parte de 2 letras (pula script como `Latn` em `sr_Latn_RS`).
	for i: int in range(parts.size() - 1, 0, -1):
		if parts[i].length() == 2:
			region = parts[i].to_upper()
			break
	return {"language": language, "region": region}


## Idioma da primeira abertura: aparelho em português → `pt`; qualquer outro → `en`.
static func initial_language(raw: String) -> String:
	return "pt" if parse(raw)["language"] == "pt" else "en"


## Moeda dos preços pela região do aparelho: `BR` → BRL; outra região → USD; sem região → idioma do aparelho `pt` →
## BRL, senão USD. O idioma escolhido no jogo NÃO muda a moeda.
static func currency_for_locale(raw: String) -> String:
	var info: Dictionary[String, String] = parse(raw)
	if info["region"] != "":
		return CURRENCY_BRL if info["region"] == "BR" else CURRENCY_USD
	return CURRENCY_BRL if info["language"] == "pt" else CURRENCY_USD


## Moeda deste aparelho ([method currency_for_locale] de `OS.get_locale()`).
static func device_currency() -> String:
	return currency_for_locale(OS.get_locale())
