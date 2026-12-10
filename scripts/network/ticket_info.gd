class_name TicketInfo
extends RefCounted
## Um ticket ([SOC-10]: bug ou ideia que o jogador relata), como chega em "ticket_list" (os meus) e
## "ticket_staff_list" (todos, para a equipe: moderador/admin). Os campos de equipe ([member player_name],
## [member device], [member platform], [member pack], [member zone], [member x], [member z]) vêm vazios/0 na lista
## do próprio jogador.
## ATENÇÃO: espelha TicketView em mmo-server/src/net/protocol.ts e TicketKind/TicketStatus em
## mmo-server/src/social/tickets.ts.

## Tipos.
const KIND_BUG: String = "bug"
const KIND_IDEA: String = "idea"
## Estados.
const STATUS_OPEN: String = "open"
const STATUS_IN_PROGRESS: String = "in_progress"
const STATUS_CLOSED: String = "closed"
## Limites (os mesmos do servidor: TICKET_TITLE_MAX / TICKET_TEXT_MAX em mmo-server/src/social/tickets.ts).
const TITLE_MAX: int = 60
const TEXT_MAX: int = 1000

var id: String = ""
## [constant KIND_BUG] ou [constant KIND_IDEA].
var kind: String = KIND_BUG
## STATUS_*.
var status: String = STATUS_OPEN
var title: String = ""
var text: String = ""
## Quando abriu e quando fechou (ms desde 1970, relógio do servidor; 0 = não fechou).
var created_at_ms: float = 0.0
var closed_at_ms: float = 0.0
## Resposta final e quem respondeu (vazios enquanto não fechou).
var reply: String = ""
var staff_name: String = ""
## Só para a equipe: quem abriu, aparelho, plataforma e versão do pacote, mapa e posição (m).
var player_name: String = ""
## Nomes antigos de quem abriu ([JOGO-38], troca de nome); só a equipe recebe. Vazio = nunca trocou.
var previous_names: Array[String] = []
var device: String = ""
var platform: String = ""
var pack: int = 0
var zone: String = ""
var x: float = 0.0
var z: float = 0.0


## Lê um ticket de [param data].
static func from_dict(data: Dictionary) -> TicketInfo:
	var ticket: TicketInfo = TicketInfo.new()
	ticket.id = Protocol.read_string(data, "id")
	ticket.kind = KIND_IDEA if Protocol.read_string(data, "kind") == KIND_IDEA else KIND_BUG
	var status_text: String = Protocol.read_string(data, "status")
	ticket.status = status_text if status_text in [STATUS_IN_PROGRESS, STATUS_CLOSED] else STATUS_OPEN
	ticket.title = Protocol.read_string(data, "title")
	ticket.text = Protocol.read_string(data, "text")
	ticket.created_at_ms = Protocol.read_float(data, "createdAt")
	ticket.closed_at_ms = Protocol.read_float(data, "closedAt")
	ticket.reply = Protocol.read_string(data, "reply")
	ticket.staff_name = Protocol.read_string(data, "staffName")
	ticket.player_name = Protocol.read_string(data, "playerName")
	var previous: Variant = data.get("previousNames")
	if previous is Array:
		for value: Variant in previous:
			if value is String:
				ticket.previous_names.append(value)
	ticket.device = Protocol.read_string(data, "device")
	ticket.platform = Protocol.read_string(data, "platform")
	ticket.pack = Protocol.read_int(data, "pack")
	ticket.zone = Protocol.read_string(data, "zone")
	ticket.x = Protocol.read_float(data, "x")
	ticket.z = Protocol.read_float(data, "z")
	return ticket


## Lê a lista "tickets" de [param data].
static func list_from(data: Dictionary) -> Array[TicketInfo]:
	var result: Array[TicketInfo] = []
	for entry: Dictionary in Protocol.read_dict_array(data, "tickets"):
		result.append(from_dict(entry))
	return result


## Nome do tipo para a tela ("Bug" / "Ideia").
func kind_text() -> String:
	return I18n.t("ticket.kind.idea") if kind == KIND_IDEA else I18n.t("ticket.kind.bug")


## Nome do estado para a tela.
func status_text() -> String:
	match status:
		STATUS_IN_PROGRESS:
			return I18n.t("ticket.status.in_progress")
		STATUS_CLOSED:
			return I18n.t("ticket.status.closed")
		_:
			return I18n.t("ticket.status.open")


## Data e hora (fuso do aparelho) de [param ms] como "09/12 14:30".
static func date_text(ms: float) -> String:
	var bias_min: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var local: Dictionary = Time.get_datetime_dict_from_unix_time(int(ms / 1000.0) + bias_min * 60)
	if I18n.language() == "pt":
		return "%02d/%02d %02d:%02d" % [int(local["day"]), int(local["month"]), int(local["hour"]), int(local["minute"])]
	return "%s %d %02d:%02d" % [I18n.t("date.month.%d" % int(local["month"])), int(local["day"]), int(local["hour"]), int(local["minute"])]
