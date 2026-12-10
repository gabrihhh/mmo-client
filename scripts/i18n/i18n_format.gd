class_name I18nFormat
extends RefCounted
## Números, dinheiro, tempo e data no formato do idioma atual ([CLI-16]): português `1.300` / `1,5` / `R$ 4,90` /
## `2 d 4 h` / `10/12/2026`; inglês `1,300` / `1.5` / `$4.99` / `2d 4h` / `Dec 10, 2026`. Os textos (unidades,
## meses) vêm dos arquivos de idioma ([I18n]); o [param language] explícito é para os testes.


## [param value] com [param decimals] casas e separador de milhar do idioma (casas zeradas no fim somem: `1,5`, não
## `1,50`; inteiro sem vírgula).
static func number(value: float, decimals: int = 0, language: String = "") -> String:
	var lang: String = language if language != "" else I18n.language()
	var thousands: String = "." if lang == "pt" else ","
	var decimal: String = "," if lang == "pt" else "."
	var negative: bool = value < 0.0
	var scaled: float = absf(value)
	var integer_part: int = int(floor(scaled + 0.5)) if decimals <= 0 else int(floor(scaled))
	var fraction: String = ""
	if decimals > 0:
		var factor: int = int(pow(10.0, decimals))
		var total: int = int(round(scaled * factor))
		integer_part = total / factor
		fraction = str(total % factor).pad_zeros(decimals)
		while fraction.ends_with("0"):
			fraction = fraction.left(fraction.length() - 1)
	var digits: String = str(integer_part)
	var grouped: String = ""
	while digits.length() > 3:
		grouped = thousands + digits.right(3) + grouped
		digits = digits.left(digits.length() - 3)
	var text: String = digits + grouped
	if fraction != "":
		text += decimal + fraction
	return ("-" if negative and text != "0" else "") + text


## Preço em [param cents] centavos da moeda [param currency] (`BRL`, `USD`), sempre com 2 casas: português
## `R$ 4,90` / `US$ 4,99`; inglês `R$4.90` / `$4.99`.
static func money(cents: int, currency: String, language: String = "") -> String:
	var lang: String = language if language != "" else I18n.language()
	var whole: String = number(absi(cents) / 100, 0, lang)
	var rest: String = str(absi(cents) % 100).pad_zeros(2)
	var amount: String = ("-" if cents < 0 else "") + whole + ("," if lang == "pt" else ".") + rest
	if lang == "pt":
		return ("R$ " if currency == LocaleInfo.CURRENCY_BRL else "US$ ") + amount
	return ("R$" if currency == LocaleInfo.CURRENCY_BRL else "$") + amount


## Tempo que falta, curto: `2 d 4 h`, `3 h 12 min`, `5 min` (mínimo 1 min). Unidades em `time.*` do idioma.
static func duration(seconds: int) -> String:
	var hours: int = seconds / 3600
	var minutes: int = (seconds % 3600) / 60
	if hours >= 24:
		return I18n.t("time.days_hours", {"d": hours / 24, "h": hours % 24})
	if hours > 0:
		return I18n.t("time.hours_minutes", {"h": hours, "m": minutes})
	return I18n.t("time.minutes", {"m": maxi(1, minutes)})


## Data (no fuso do aparelho) de [param ms] (ms desde 1970, UTC): português `DD/MM/AAAA`; inglês `Dec 10, 2026`.
static func date(ms: float, language: String = "") -> String:
	var lang: String = language if language != "" else I18n.language()
	var bias_minutes: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var local: Dictionary = Time.get_datetime_dict_from_unix_time(int(ms / 1000.0) + bias_minutes * 60)
	var day: int = int(local.get("day", 1))
	var month: int = int(local.get("month", 1))
	var year: int = int(local.get("year", 1970))
	if lang == "pt":
		return "%02d/%02d/%d" % [day, month, year]
	return "%s %d, %d" % [I18n.t("date.month.%d" % month), day, year]
