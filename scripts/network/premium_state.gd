class_name PremiumState
extends RefCounted
## Loja premium do Menu ([JOGO-27]): o que a conta tem (Diamantes, VIP, poção de XP, pedras, proteções, cosméticos,
## Guarda-roupa, +10 mochila, situação da troca de nome) e o que a Loja vende (produtos com preço e desconto, a Vitrine
## e os pacotes de Diamantes). Chega pronto do servidor (mensagem `premium`); o cliente só mostra — o servidor decide
## toda compra e o preço.
## ATENÇÃO: PremiumData em mmo-server/src/net/protocol.ts (catálogo em mmo-server/src/premium/premium.ts).

## Abas da Loja (ids de [member Product.category]).
const CATEGORY_VISUAL: String = "visual"
const CATEGORY_VIP: String = "vip"
const CATEGORY_CONVENIENCE: String = "convenience"
const CATEGORY_POWER: String = "power"


## Um produto à venda por Diamantes.
class Product:
	extends RefCounted
	var id: String = ""
	## Aba: [constant CATEGORY_VIP], [constant CATEGORY_CONVENIENCE] ou [constant CATEGORY_POWER].
	var category: String = ""
	## Nome e descrição no idioma atual (`product.<id>.name|desc`, [I18n]); o texto do servidor é a reserva.
	var name: String:
		get:
			return I18n.product_name(id, _name)
		set(value):
			_name = value
	var description: String:
		get:
			return I18n.product_desc(id, _description)
		set(value):
			_description = value
	var _name: String = ""
	var _description: String = ""
	## Preço agora em Diamantes (com o desconto da Vitrine, se houver): é o que vai no expectedPrice.
	var price: int = 0
	## Preço cheio (sem desconto) e o desconto agora, em % (0 = sem).
	var base_price: int = 0
	var discount: int = 0
	## Só dá para comprar uma vez.
	var once: bool = false
	## Compra única que a conta já tem (selo "Adquirido").
	var owned: bool = false
	## Cosmético que o produto dá ([JOGO-37]); vazio nos outros. Tipo: "set", "weapon", "aura" ou "trail".
	var cosmetic_id: String = ""
	var cosmetic_kind: String = ""
	## Conjunto da skin (ItemDef.set, ex.: "Cavaleiro"); vazio em aura/rastro.
	var set_name: String = ""


## Uma oferta da Vitrine (banner semanal ou oferta do dia).
class Offer:
	extends RefCounted
	var product_id: String = ""
	## Preço com desconto e o cheio, em Diamantes; desconto em %.
	var price: int = 0
	var base_price: int = 0
	var discount: int = 0
	## Segundos até a oferta acabar quando chegou (ver [method PremiumState.offer_seconds_left]).
	var ends_in: int = 0

	## Lê uma oferta; null se vazia.
	static func from_variant(value: Variant) -> Offer:
		if not value is Dictionary:
			return null
		var raw: Dictionary = value
		var offer: Offer = Offer.new()
		offer.product_id = Protocol.read_string(raw, "productId")
		offer.price = Protocol.read_int(raw, "price")
		offer.base_price = Protocol.read_int(raw, "basePrice")
		offer.discount = Protocol.read_int(raw, "discount")
		offer.ends_in = Protocol.read_int(raw, "endsIn")
		return null if offer.product_id.is_empty() else offer


## Um nome antigo ainda reservado para a conta ([JOGO-38]): dá para voltar a ele sem a espera.
class ReservedName:
	extends RefCounted
	var username: String = ""
	## Segundos até a reserva acabar quando chegou.
	var expires_in: int = 0


## Um pacote de Diamantes (comprado com dinheiro real; hoje só a compra de teste do PC).
class Pack:
	extends RefCounted
	var id: String = ""
	var diamonds: int = 0
	## Preço em centavos por moeda (`BRL`, `USD`; [CLI-16]). ATENÇÃO: PremiumPackView.prices no mmo-server.
	var prices: Dictionary[String, int] = {}

	## Preço para mostrar na moeda deste aparelho ([LocaleInfo.device_currency]) e no formato do idioma.
	func price_text(currency: String = "") -> String:
		var chosen: String = currency if currency != "" else LocaleInfo.device_currency()
		if not prices.has(chosen):
			chosen = LocaleInfo.CURRENCY_USD if prices.has(LocaleInfo.CURRENCY_USD) else chosen
		return I18nFormat.money(prices.get(chosen, 0), chosen)
	## Nunca comprou este pacote: a 1ª compra vem em dobro.
	var doubled: bool = false


## Uma linha do histórico de compras (Menu → Loja → Histórico).
class HistoryEntry:
	extends RefCounted
	## Quando (segundos desde 1970, UTC).
	var at_unix: int = 0
	## "pack" (comprou Diamantes) ou "product" (gastou).
	var kind: String = ""
	## Id do produto ou do pacote (o nome é traduzido por ele, v54).
	var id: String = ""
	## Nome em português vindo do servidor (reserva).
	var name: String = ""
	## Diamantes que entraram (+) ou saíram (−).
	var diamonds: int = 0
	## Compra de teste (sem dinheiro).
	var test: bool = false

	## Nome no idioma atual (pacote: "100 Diamantes"; produto: pelo id), com o do servidor de reserva.
	func display_name() -> String:
		return I18n.pack_name(id, name) if kind == "pack" else I18n.product_name(id, name)

	## Lê a lista do `premium_history_list`.
	static func list_from(data: Dictionary) -> Array[HistoryEntry]:
		var entries: Array[HistoryEntry] = []
		for raw: Dictionary in Protocol.read_dict_array(data, "entries"):
			var entry: HistoryEntry = HistoryEntry.new()
			entry.at_unix = floori(Protocol.read_float(raw, "at") / 1000.0)
			entry.kind = Protocol.read_string(raw, "kind")
			entry.id = Protocol.read_string(raw, "id")
			entry.name = Protocol.read_string(raw, "name")
			entry.diamonds = Protocol.read_int(raw, "diamonds")
			var test_value: Variant = raw.get("test")
			entry.test = test_value is bool and test_value == true
			entries.append(entry)
		return entries


## Saldo de Diamantes.
var diamonds: int = 0
## Segundos que faltam de VIP / poção de XP quando chegou (0 = inativo). Ver [method vip_seconds_left].
var vip_seconds: int = 0
var xp_boost_seconds: int = 0
## Pedras de melhoria garantida e proteções da roleta guardadas.
var upgrade_stones: int = 0
var death_protections: int = 0
## Vagas de anúncio a mais no Mercado agora (permanentes + VIP).
var market_slots: int = 0
var products: Array[Product] = []
var packs: Array[Pack] = []
## Este servidor aceita a compra de teste dos pacotes (PC de desenvolvimento).
var test_purchases: bool = false
## Vitrine: banner da semana (null = nenhum) e as ofertas do dia.
var banner: Offer = null
var daily: Array[Offer] = []
## Cosméticos que a conta possui (ids, [JOGO-37]).
var cosmetics: Array[String] = []
## Guarda-roupa: conjunto (ex.: "Cavaleiro") → skin escolhida; aura e rastro ativos ("" = Nenhum).
var wardrobe_sets: Dictionary[String, String] = {}
var wardrobe_weapons: Dictionary[String, String] = {}
var wardrobe_aura: String = ""
var wardrobe_trail: String = ""
## Espaços a mais na mochila comprados (0 ou 10).
var bag_slots: int = 0
## Trocar o nome ([JOGO-38]): preço agora, segundos que faltam da espera quando chegou e os nomes reservados.
var rename_price: int = 0
var rename_available_in: int = 0
var rename_reserved: Array[ReservedName] = []
## Conta de convidado: a Loja pede para criar conta.
var guest: bool = false
## Quando chegou (ms de [method Time.get_ticks_msec]): os tempos que faltam descontam o que passou desde então.
var received_at_ms: int = 0


## Segundos de VIP que faltam agora (0 = sem VIP).
func vip_seconds_left() -> int:
	return maxi(0, vip_seconds - (Time.get_ticks_msec() - received_at_ms) / 1000)


## Segundos de poção de XP que faltam agora (0 = sem poção).
func xp_boost_seconds_left() -> int:
	return maxi(0, xp_boost_seconds - (Time.get_ticks_msec() - received_at_ms) / 1000)


## Segundos que faltam da oferta [param offer] agora.
func offer_seconds_left(offer: Offer) -> int:
	return maxi(0, offer.ends_in - (Time.get_ticks_msec() - received_at_ms) / 1000)


## Segundos que faltam para poder trocar o nome agora (0 = já pode).
func rename_seconds_left() -> int:
	return maxi(0, rename_available_in - (Time.get_ticks_msec() - received_at_ms) / 1000)


## A conta possui o cosmético [param cosmetic_id]?
func owns(cosmetic_id: String) -> bool:
	return cosmetic_id in cosmetics


## Produto pelo id; null se não está na Loja.
func product(product_id: String) -> Product:
	for candidate: Product in products:
		if candidate.id == product_id:
			return candidate
	return null


## Produtos da aba [param category], na ordem do servidor.
func products_in(category: String) -> Array[Product]:
	var found: Array[Product] = []
	for product: Product in products:
		if product.category == category:
			found.append(product)
	return found


## Lê o dicionário do `premium`.
static func from_dict(data: Dictionary) -> PremiumState:
	var state: PremiumState = PremiumState.new()
	state.diamonds = Protocol.read_int(data, "diamonds")
	state.vip_seconds = Protocol.read_int(data, "vipSeconds")
	state.xp_boost_seconds = Protocol.read_int(data, "xpBoostSeconds")
	state.upgrade_stones = Protocol.read_int(data, "upgradeStones")
	state.death_protections = Protocol.read_int(data, "deathProtections")
	state.market_slots = Protocol.read_int(data, "marketSlots")
	var test_value: Variant = data.get("testPurchases")
	state.test_purchases = test_value is bool and test_value == true
	state.received_at_ms = Time.get_ticks_msec()
	for raw: Dictionary in Protocol.read_dict_array(data, "products"):
		var product: Product = Product.new()
		product.id = Protocol.read_string(raw, "id")
		product.category = Protocol.read_string(raw, "category")
		product.name = Protocol.read_string(raw, "name")
		product.description = Protocol.read_string(raw, "description")
		product.price = Protocol.read_int(raw, "price")
		product.base_price = Protocol.read_int(raw, "basePrice", product.price)
		product.discount = Protocol.read_int(raw, "discount")
		var once_value: Variant = raw.get("once")
		product.once = once_value is bool and once_value == true
		var owned_value: Variant = raw.get("owned")
		product.owned = owned_value is bool and owned_value == true
		var cosmetic: Dictionary = Protocol.read_dict(raw, "cosmetic")
		product.cosmetic_id = Protocol.read_string(cosmetic, "id")
		product.cosmetic_kind = Protocol.read_string(cosmetic, "kind")
		product.set_name = Protocol.read_string(cosmetic, "set")
		if not product.id.is_empty():
			state.products.append(product)
	for raw: Dictionary in Protocol.read_dict_array(data, "packs"):
		var pack: Pack = Pack.new()
		pack.id = Protocol.read_string(raw, "id")
		pack.diamonds = Protocol.read_int(raw, "diamonds")
		var raw_prices: Dictionary = Protocol.read_dict(raw, "prices")
		for currency: Variant in raw_prices:
			if raw_prices[currency] is float or raw_prices[currency] is int:
				pack.prices[str(currency)] = int(raw_prices[currency])
		var doubled_value: Variant = raw.get("doubled")
		pack.doubled = doubled_value is bool and doubled_value == true
		if not pack.id.is_empty():
			state.packs.append(pack)
	var showcase: Dictionary = Protocol.read_dict(data, "showcase")
	state.banner = Offer.from_variant(showcase.get("banner"))
	for raw: Dictionary in Protocol.read_dict_array(showcase, "daily"):
		var offer: Offer = Offer.from_variant(raw)
		if offer != null:
			state.daily.append(offer)
	var owned_list: Variant = data.get("cosmetics")
	if owned_list is Array:
		for value: Variant in owned_list:
			if value is String:
				state.cosmetics.append(value)
	var wardrobe: Dictionary = Protocol.read_dict(data, "wardrobe")
	state.wardrobe_sets = _read_string_map(Protocol.read_dict(wardrobe, "sets"))
	state.wardrobe_weapons = _read_string_map(Protocol.read_dict(wardrobe, "weapons"))
	state.wardrobe_aura = Protocol.read_string(wardrobe, "aura")
	state.wardrobe_trail = Protocol.read_string(wardrobe, "trail")
	state.bag_slots = Protocol.read_int(data, "bagSlots")
	var rename: Dictionary = Protocol.read_dict(data, "rename")
	state.rename_price = Protocol.read_int(rename, "price")
	state.rename_available_in = Protocol.read_int(rename, "availableIn")
	for raw: Dictionary in Protocol.read_dict_array(rename, "reserved"):
		var reserved: ReservedName = ReservedName.new()
		reserved.username = Protocol.read_string(raw, "username")
		reserved.expires_in = Protocol.read_int(raw, "expiresIn")
		if not reserved.username.is_empty():
			state.rename_reserved.append(reserved)
	var guest_value: Variant = data.get("guest")
	state.guest = guest_value is bool and guest_value == true
	return state


## Só as entradas texto → texto de [param raw].
static func _read_string_map(raw: Dictionary) -> Dictionary[String, String]:
	var result: Dictionary[String, String] = {}
	for key: Variant in raw:
		var value: Variant = raw[key]
		if key is String and value is String:
			result[key] = value
	return result


## "29 d 23 h", "5 h 12 min", "12 min" (mínimo 1 min) para [param seconds] que faltam, no idioma atual.
static func duration_text(seconds: int) -> String:
	return I18nFormat.duration(seconds)
