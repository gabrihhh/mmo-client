class_name CampWalls
extends RefCounted
## Paredes e torres dos acampamentos de um mapa ([JOGO-18]), como vêm no `welcome.sim.walls`: o cliente prende a
## predição do próprio movimento nelas ([method Movement.constrain_walls]) igual ao servidor.
## ATENÇÃO: espelha CampWalls em mmo-server/src/sim/movement.ts.

## Meia-espessura (m) da faixa da paliçada: meio tronco (0,2) + corpo do jogador (0,4).
const HALF_BAND: float = 0.6


## Paliçada: anel de [member radius] m com abertura virada para ([member gap_x], [member gap_z]) (unitário).
class Ring:
	extends RefCounted
	var x: float
	var z: float
	var radius: float
	var gap_x: float
	var gap_z: float
	## Meia-largura (m) da abertura, já sem o corpo do jogador.
	var gap_half: float

	func _init(px: float, pz: float, pradius: float, pgap_x: float, pgap_z: float, pgap_half: float) -> void:
		x = px
		z = pz
		radius = pradius
		gap_x = pgap_x
		gap_z = pgap_z
		gap_half = pgap_half


## Torre: círculo (centro e raio em m, já com o corpo do jogador).
class Post:
	extends RefCounted
	var x: float
	var z: float
	var radius: float

	func _init(px: float, pz: float, pradius: float) -> void:
		x = px
		z = pz
		radius = pradius


## Parede reta do castelo ([JOGO-29]): retângulo alinhado aos eixos (m), já com o corpo do jogador. Ninguém fica dentro.
## ATENÇÃO: espelha WallBox em mmo-server/src/sim/movement.ts.
class Box:
	extends RefCounted
	var x0: float
	var x1: float
	var z0: float
	var z1: float

	func _init(px0: float, pz0: float, px1: float, pz1: float) -> void:
		x0 = px0
		z0 = pz0
		x1 = px1
		z1 = pz1


var rings: Array[Ring] = []
var posts: Array[Post] = []
## Paredes retas do castelo; checadas depois dos anéis e das torres.
var boxes: Array[Box] = []


## Lê o `walls` do welcome; null se não há (zona sem paredes) ou está fora do formato.
static func from_dict(data: Dictionary) -> CampWalls:
	if data.is_empty():
		return null
	var result: CampWalls = CampWalls.new()
	for ring: Dictionary in Protocol.read_dict_array(data, "rings"):
		result.rings.append(Ring.new(
			Protocol.read_float(ring, "x"), Protocol.read_float(ring, "z"), Protocol.read_float(ring, "radius"),
			Protocol.read_float(ring, "gapX"), Protocol.read_float(ring, "gapZ"), Protocol.read_float(ring, "gapHalf")))
	for post: Dictionary in Protocol.read_dict_array(data, "posts"):
		result.posts.append(Post.new(Protocol.read_float(post, "x"), Protocol.read_float(post, "z"), Protocol.read_float(post, "radius")))
	for box: Dictionary in Protocol.read_dict_array(data, "boxes"):
		result.boxes.append(Box.new(
			Protocol.read_float(box, "x0"), Protocol.read_float(box, "z0"), Protocol.read_float(box, "x1"), Protocol.read_float(box, "z1")))
	return result
