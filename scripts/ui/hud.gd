class_name Hud
extends CanvasLayer
## HUD do jogo em retrato ([CLI-08]): vida/mana numa moldura pixel art (variação de tema `PixelFrame`) no topo;
## logo abaixo dela, a linha de XP (cinza, enchendo de ciano) com o quadrado do nível na ponta direita ([JOGO-12]);
## embaixo, outra moldura igual junta as 6 cartas e a linha caixa do joystick (flutuante, [TouchJoystick]) | ataque simples | menu,
## com a caixa ocupando o que sobra à esquerda. O Menu (Inventário, Configuração, "Sair da conta", cada um com ícone
## à esquerda) fecha pelo X no canto ou tocando fora dele (no fundo escurecido). Mapa ([CLI-11], [ZoneMap]): a zona
## inteira em pixel art, girada como a câmera, com você, monstros, bonecos/NPCs e jogadores ao vivo (tela inteira). Inventário ([CLI-10]), em tela
## inteira ([InventoryView]): o personagem em 3D com o que está vestido ([PaperDoll]), as moedas e a mochila em grade
## que rola; segurar e arrastar um item veste/tira/organiza; tocar num item abre
## a ficha dele ([ItemDetailPanel], também em tela inteira). Jogadores Próximos ([SOC-02], [NearbyPlayersPanel]):
## quem está a até 45 m; tocar num nome abre as opções sobre ele ([PlayerActionsPanel]: Atributos, Solicitar amizade
## se ainda não é amigo, Convidar para o grupo) e Atributos abre a tela dele ([AttributesPanel]). Grupo ([SOC-03],
## [GroupPanel]): botão no Menu só quando estou num grupo; lista os membros (líder marcado), tocar num membro abre as
## opções (Atributos, Solicitar amizade, Expulsar se sou o líder) e "Sair do grupo". Amigos ([SOC-04],
## [FriendsPanel]): botão sempre no Menu; lista com online/offline, tocar num amigo abre as opções (Atributos e
## Convidar para o grupo se ele está na minha zona; Remover amigo). Convite de grupo e pedido de amizade recebidos:
## janela Aceitar/Recusar no alto ([RequestPanel]), sem pausar o jogo. Configuração: "Solicitações de amizade" e
## "Convites de grupo", cada um Sempre/Ocultar (salvo na conta pelo servidor). Esses painéis são feitos por código
## ([PixelMenuPanel]) e criados no [method _ready]. Troca ([SOC-05], [TradePanel]): "Trocar" nas opções de Jogadores
## Próximos (a até 10 m), pedido recebido na mesma janela Aceitar/Recusar e a janela da troca, que fechar = cancelar.
##
## Só mostra e repassa toques: quem decide o que fazer com ataque/cartas é o [CombatController].

## O jogador pediu para sair da conta (botão "Sair da conta" no Menu).
signal logout_requested
## Apertou "Vestir" na ficha de um item da mochila ([param uid]).
signal equip_requested(uid: String)
## O espaço livre entre as molduras mudou (tela girou/redimensionou): ver [method play_area_center_ratio].
signal play_area_changed
## Tirar para a mochila ([param slot] = "hand", "head", "chest", "feet"): "Tirar" na ficha ([param index] = −1, no
## fim) ou arrastou o item vestido até a vaga [param index] da mochila ([CLI-10]).
signal unequip_requested(slot: String, index: int)
## Arrastou um item da mochila da vaga [param from] para a [param to] ([CLI-10]).
signal bag_move_requested(from: int, to: int)
## "Organizar" a mochila ([CLI-10]).
signal bag_sort_requested
## Confirmou destruir o item [param uid] na ficha ([JOGO-24]).
signal item_destroy_requested(uid: String)
## "Dividir" na ficha de uma pilha ([JOGO-34]): [param amount] unidades de [param uid] vão para uma vaga nova.
signal bag_split_requested(uid: String, amount: int)
## Alquimia ([JOGO-34]): "Fazer" na Fornalha/Bancada; pôr a poção [param item_id] numa carta de consumível (pela ficha);
## beber a carta [param card]; "Coletar" o ponto [param node_id].
signal craft_requested(recipe: String, times: int)
signal consumable_set_requested(card: int, item_id: String)
signal consumable_use_requested(card: int)
signal gather_requested(node_id: String)
## Ferreiro ([JOGO-16]): apertou "Melhorar" no item [param uid] com o atributo [param attribute]; [param stone] = itemId do
## rubi no encaixe da pedra ([JOGO-39]; "" = sem pedra).
signal upgrade_requested(uid: String, attribute: String, stone: String)
## Voltar ao lobby ([MUN-08]): tecla B ou botão do Menu.
signal recall_requested
## Botão de ação do castelo ([JOGO-29]): "capture", "take_bag", "pickup", "cancel_capture" ou "cancel_pickup".
signal castle_action_requested(action: String)
## Loja premium ([JOGO-27]): abriu (pede saldo/catálogo), comprar produto, comprar pacote, pedir o histórico.
signal premium_open_requested
## [param expected_price] = o preço que a Loja mostrou (o servidor recusa com price_changed se mudou).
signal premium_buy_requested(product_id: String, expected_price: int)
## Guarda-roupa ([JOGO-37]): escolheu [param cosmetic_id] ("" = Padrão/Nenhum) para [param kind] no conjunto [param set_name].
signal wardrobe_set_requested(kind: String, set_name: String, cosmetic_id: String)
## Trocar o nome ([JOGO-38]) para [param new_username] pelo preço [param expected_price] mostrado.
signal premium_rename_requested(new_username: String, expected_price: int)
signal premium_pack_requested(pack_id: String)
signal premium_history_requested
## Baú de acampamento ([JOGO-19]): apertou "Abrir baú" perto do baú [param chest_id] / tocou num item dele.
signal chest_open_requested(chest_id: String)
## Tela de morte → "Renascer" ([JOGO-21]).
signal respawn_requested
## Ferreiro → Fundir ([JOGO-20]): sacrificar [param material_uid] em [param target_uid].
signal fuse_requested(target_uid: String, material_uids: Array[String])
## Loja do Ferreiro ([JOGO-23]): pedir a lista, comprar a peça [param item_id], vender o item [param uid].
signal shop_open_requested
signal shop_buy_requested(item_id: String)
signal shop_sell_requested(uid: String)
## Armazém ([JOGO-26]): guardar [param uid], tirar [param uid], comprar aba.
signal storage_put_requested(uid: String)
signal storage_take_requested(uid: String)
signal storage_buy_tab_requested
## Chat ([SOC-09]): mandar [param text] no [param channel] (para [param to], só no privado).
signal chat_send_requested(channel: String, text: String, to: String)
## Mercado ([JOGO-25]): buscar, meus anúncios, anunciar, comprar, cancelar/retirar.
signal market_list_requested(query: String, slot: String, sort: String, page: int)
signal market_mine_requested
signal market_sell_requested(uid: String, price: int)
signal market_buy_requested(listing_id: String)
signal market_cancel_requested(listing_id: String)
signal chest_take_requested(chest_id: String, loot_id: String)
## Tocou em "Pegar tudo" na janela do baú ([JOGO-19]).
signal chest_take_all_requested(chest_id: String)
## Pediu os Atributos do jogador [param player_id] ([SOC-02]); a resposta volta por [method show_attributes].
signal inspect_requested(player_id: String)
## Convidar [param player_id] para o grupo ([SOC-03]).
signal group_invite_requested(player_id: String)
## Respondeu ao convite de grupo de [param from_id] ([param accept] = Aceitar).
signal group_answered(from_id: String, accept: bool)
## Líder pediu para expulsar [param player_id] do grupo.
signal group_kick_requested(player_id: String)
## Tocou em "Sair do grupo".
signal group_leave_requested
## Pedir a amizade de [param player_id] ([SOC-04]).
signal friend_request_requested(player_id: String)
## Respondeu ao pedido de amizade de [param from_id] ([param accept] = Aceitar).
signal friend_answered(from_id: String, accept: bool)
## Remover [param player_id] dos amigos.
signal friend_remove_requested(player_id: String)
## Mudou a Configuração social ([constant Protocol.SOCIAL_ALWAYS] / [constant Protocol.SOCIAL_HIDE]; [param profile] =
## PROFILE_*, [SOC-08]); o servidor salva.
signal social_settings_requested(friend_requests: String, group_invites: String, guild_invites: String, profile: String, trade_requests: String)
## Criar a guilda [param guild_name] / [param tag] ([SOC-06]).
signal guild_create_requested(guild_name: String, tag: String, description: String)
## Procurar guilda ([SOC-06]): pedir a lista / a ficha / enviar solicitação.
signal guild_list_requested(query: String)
signal guild_info_requested(guild_id: String)
signal guild_join_requested(guild_id: String)
## Líder/oficial respondeu ao pedido de [param player_id]; líder salvou a descrição.
signal guild_request_answered(player_id: String, accept: bool)
signal guild_description_saved(description: String)
## Convidar [param player_id] para a minha guilda.
signal guild_invite_requested(player_id: String)
## Respondeu ao convite de guilda de [param from_id].
signal guild_answered(from_id: String, accept: bool)
## Tocou em "Sair da guilda" (confirmado).
signal guild_leave_requested
## Expulsar [param player_id] da guilda.
signal guild_kick_requested(player_id: String)
## Líder muda o cargo de [param player_id] para [param role] (GuildState.ROLE_*).
signal guild_role_requested(player_id: String, role: String)
## Pediu a tabela de ranking [param category] / [param period] ([SOC-07]); a resposta volta por [method show_ranking].
signal ranking_requested(category: String, period: String)
## Tickets ([SOC-10]): pedidos do Menu → Tickets (as respostas voltam por [method show_my_tickets] /
## [method show_staff_tickets] / [method on_ticket_result]).
signal ticket_list_requested
signal ticket_staff_list_requested
signal ticket_create_requested(kind: String, title: String, text: String)
signal ticket_progress_requested(ticket_id: String)
signal ticket_close_requested(ticket_id: String, reply: String)
## Troca ([SOC-05]): pedir para trocar com [param player_id] / responder ao pedido de [param from_id].
signal trade_request_requested(player_id: String)
signal trade_answered(from_id: String, accept: bool)
## Mudou a minha oferta (inteira): itens da mochila [param uids] e [param gold] moedas.
signal trade_offer_changed(uids: Array[String], gold: int)
## Apertou "Confirmar" / fechou a janela de troca (Cancelar, X ou tocando fora).
signal trade_confirm_requested
signal trade_cancel_requested
## Coliseu ([JOGO-28]): abriu a tela (pede o estado), entrar/sair da fila, responder à partida encontrada e o botão
## "Sair da partida" (abandono) dentro da arena.
signal colosseum_open_requested
signal colosseum_queue_requested(mode: String)
signal colosseum_leave_requested
signal colosseum_answered(accept: bool)
signal colosseum_leave_match_requested
## Horda ([JOGO-42]): pedidos da tela da Horda, resposta da janela "Partida encontrada", voto e abrir a sacola.
signal horde_open_requested
signal horde_queue_requested
signal horde_leave_requested
signal horde_answered(accept: bool)
signal horde_voted(choice: String)
signal horde_bag_open_requested(uid: String)

## Quantas cartas de habilidade a HUD mostra ([JOGO-01]: 3 da arma + cabeça + peito + pés).
const CARD_COUNT: int = 6
## Tempo (s) que um aviso fica na tela.
const _TOAST_SECONDS: float = 1.8
## Teto (s) do aviso: o tempo cresce com o tamanho do texto ([method show_toast]).
const _TOAST_MAX_SECONDS: float = 5.0
## Espaço mínimo (px) entre a pílula do aviso e cada lado da tela.
const _TOAST_SIDE_PX: float = 24.0
## Cores da linha de XP e do quadrado do nível ([CLI-08]): fundo cinza, preenchimento e número ciano, quadrado preto.
const XP_BACK_COLOR: Color = Color(0.35, 0.35, 0.38)
const XP_FILL_COLOR: Color = Color(0.0, 0.9, 1.0)
const LEVEL_BOX_COLOR: Color = Color(0.0, 0.0, 0.0)
## Linhas da Configuração social ([SOC-04]): campo do protocolo → chave do texto ([I18n]), na ordem da tela.
const _SOCIAL_ROWS: Dictionary[String, String] = {
	"friendRequests": "settings.friend_requests",
	"groupInvites": "settings.group_invites",
	"guildInvites": "settings.guild_invites",
	"profile": "settings.profile",
	"tradeRequests": "settings.trade_requests",
}
## Botões de cada linha da Configuração social: valor → chave do texto (Perfil tem três, [SOC-08]).
const _SOCIAL_OPTIONS: Dictionary[String, Dictionary] = {
	"friendRequests": {Protocol.SOCIAL_ALWAYS: "settings.always", Protocol.SOCIAL_HIDE: "settings.hide"},
	"groupInvites": {Protocol.SOCIAL_ALWAYS: "settings.always", Protocol.SOCIAL_HIDE: "settings.hide"},
	"guildInvites": {Protocol.SOCIAL_ALWAYS: "settings.always", Protocol.SOCIAL_HIDE: "settings.hide"},
	"profile": {Protocol.PROFILE_PUBLIC: "settings.public", Protocol.PROFILE_FRIENDS: "settings.friends", Protocol.PROFILE_NOBODY: "settings.nobody"},
	"tradeRequests": {Protocol.SOCIAL_ALWAYS: "settings.always", Protocol.SOCIAL_HIDE: "settings.hide"},
}

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _health_label: Label = %HealthLabel
@onready var _mana_bar: ProgressBar = %ManaBar
@onready var _mana_label: Label = %ManaLabel
@onready var _xp_row: Control = %XpRow
@onready var _xp_bar: ProgressBar = %XpBar
@onready var _level_box: PanelContainer = %LevelBox
@onready var _level_label: Label = %LevelLabel
@onready var _status_label: Label = %StatusLabel
@onready var _toast: Label = %Toast
@onready var _card_row: HBoxContainer = %CardRow
@onready var _vitals_frame: Control = $Root/VitalsFrame
@onready var _controls_frame: Control = $Root/ControlsFrame
@onready var _cast_bar_node: Control = %CastBar

## Distância (px no espaço de referência 720×1280) entre a HUD e a borda da ÁREA SEGURA da tela, em cima e embaixo
## (a mesma das laterais). Celular sem entalhe: a HUD fica quase na borda; com entalhe/câmera, desvia só o que o
## sistema reservar ([method _safe_insets], [CLI-08]).
const EDGE_MARGIN: float = 16.0
## Barra de efeitos ([EffectBar]): folga (px) entre a base dela e o topo da moldura de baixo, e altura da área dela
## (3 fileiras do tamanho grande; as fileiras sobem a partir da moldura).
const EFFECT_FRAME_GAP: float = 1.0
const EFFECT_BAR_HEIGHT: float = 140.0
## Margens com que a cena foi desenhada (a moldura de cima a 80 px do topo, a de baixo a 120 px da base): o que é
## movido parte delas.
const SCENE_TOP_MARGIN: float = 80.0
const SCENE_BOTTOM_MARGIN: float = 120.0
## Maior reserva (px de referência) que aceitamos do sistema em cada borda (valor estranho de algum aparelho não
## esconde a HUD).
const MAX_SAFE_INSET: float = 160.0
## Offsets originais (cena) de quem acompanha a borda de cima / de baixo: nó → (offset_top, offset_bottom).
var _top_base: Dictionary[Control, Vector2] = {}
## Medidor de desempenho ([PerfOverlay], [INFRA-12]) e os botões Mostrar/Ocultar dele na Configuração.
var _perf_overlay: PerfOverlay = null
var _perf_buttons: Dictionary[bool, Button] = {}
## Botões da linha "Idioma" da Configuração ([CLI-16]): código do idioma → botão.
var _language_buttons: Dictionary[String, Button] = {}
## Botões da Configuração de sensação do combate ([JOGO-30]): força do tremor → botão; reduzir clarões → botão.
var _shake_buttons: Dictionary[float, Button] = {}
## Configuração em abas ([method _settings_rows]): nome da aba → lista das opções dela / botão da aba.
var _settings_boxes: Dictionary[String, VBoxContainer] = {}
var _settings_tab_buttons: Dictionary[String, Button] = {}
## Linha das abas da Configuração (abas de pasta, [PixelTabBar]).
var _settings_tab_bar: PixelTabBar = null
## Botões de volume (Configuração → Áudio): barramento → (volume → botão).
var _volume_buttons: Dictionary[String, Dictionary] = {}
## Linhas da aba Áudio: barramento → chave do título (ordem na tela).
const _AUDIO_ROWS: Dictionary[String, String] = {
	AudioBuses.MASTER: "settings.volume",
	AudioBuses.MUSIC: "settings.volume_music",
	AudioBuses.SFX: "settings.volume_sfx",
	AudioBuses.NOTIFICATION: "settings.volume_notification",
}
## "Sair do jogo?" Sim/Não, aberto pelo botão voltar do Android com nada aberto ([method handle_back]).
var _quit_panel: PixelMenuPanel = null
## Último (vida, máxima, escudo) mostrado: [method set_health] ignora snapshot repetido.
var _last_health: Vector3 = Vector3(-1.0, -1.0, -1.0)
## Último (nível, XP, XP do próximo) mostrado: [method set_experience] ignora snapshot repetido.
var _last_experience: Vector3 = Vector3(-1.0, -1.0, -1.0)
## Altura (px da tela de referência) da lista de opções da Configuração; o resto rola.
const _SETTINGS_ROWS_HEIGHT: float = 500.0
## Abas da Configuração, nesta ordem (pedido do dono, 2026-12-08: antes era tudo numa lista só). Aba sem nenhuma opção
## (Controles no celular) não aparece. O id é o fim da chave do nome (`settings.tab.<id>`, [I18n]).
const SETTINGS_TAB_VIDEO: String = "video"
const SETTINGS_TAB_AUDIO: String = "audio"
const SETTINGS_TAB_GAME: String = "game"
const SETTINGS_TAB_CONTROLS: String = "controls"
const _SETTINGS_TABS: Array[String] = [SETTINGS_TAB_VIDEO, SETTINGS_TAB_AUDIO, SETTINGS_TAB_GAME, SETTINGS_TAB_CONTROLS]
var _flash_buttons: Dictionary[bool, Button] = {}
## Botões Sim/Não de "Animação do ferreiro" ([LocalSettings.smith_animation]).
var _smith_anim_buttons: Dictionary[bool, Button] = {}
## Botões Mostrar área / Repetir de "Segurar habilidade" ([LocalSettings.hold_repeat]; só no PC).
var _hold_buttons: Dictionary[bool, Button] = {}
var _bottom_base: Dictionary[Control, Vector2] = {}
## Margens laterais (offset_left, offset_right) da cena dos mesmos nós: a área segura dos lados soma a elas.
var _side_base: Dictionary[Control, Vector2] = {}
@onready var _menu_panel: PanelContainer = %MenuPanel
## Fundo escurecido atrás dos painéis do menu: bloqueia toques no jogo e, tocado, fecha o menu.
@onready var _menu_dimmer: Panel = %MenuDimmer
@onready var _inventory_panel: PanelContainer = %InventoryPanel
@onready var _settings_panel: PanelContainer = %SettingsPanel
## Mapa da zona em tela inteira (Menu → Mapa).
@onready var _map_panel: PanelContainer = %MapPanel
@onready var _logout_button: Button = %LogoutButton
@onready var _inventory_view: InventoryView = %InventoryView
## Ficha do item tocado (abre por cima do inventário; "Voltar" volta para ele).
@onready var _item_detail: ItemDetailPanel = %ItemDetailPanel

## Joystick de movimento (o [LocalPlayer] lê dele).
@onready var joystick: TouchJoystick = %TouchJoystick
## Botão do ataque simples.
@onready var attack_button: TouchActionButton = %AttackButton
@onready var _menu_button: TouchActionButton = %MenuButton
## Linha das 2 cartas de consumível ([JOGO-34]): lado a lado, embaixo do ataque e do Menu.
@onready var _consumable_row: HBoxContainer = %ConsumableRow
## Barra de carregamento do lançamento (acima dos controles, [CLI-08]): o [CombatController] liga e desliga.
@onready var cast_bar: CastBar = %CastBar

var _cards: Array[TouchActionButton] = []
## Último inventário recebido (para a ficha saber o que está vestido no mesmo slot).
var _inventory: InventoryState = null
var _toast_left: float = 0.0
## Sobrevida do escudo por cima da barra de vida (criada no primeiro [method set_health]).
var _shield_fill: ColorRect = null
## Painéis sociais ([SOC-02]), criados no [method _ready].
var _nearby_panel: NearbyPlayersPanel = null
var _actions_panel: PlayerActionsPanel = null
var _attributes_panel: AttributesPanel = null
## Grupo ([SOC-03]): painel do Menu → Grupo, janela do convite recebido e o botão "Grupo" do Menu (só com grupo).
var _group_panel: GroupPanel = null
## Janela dos pedidos recebidos (convite de grupo e pedido de amizade, [RequestPanel]).
var _invite_panel: RequestPanel = null
var _group_button: Button = null
## Meu grupo (null = sem grupo) e meu id, vindos da [Zone] por [method set_group].
var _group: GroupState = null
var _own_id: String = ""
## De onde as opções do jogador foram abertas (Jogadores Próximos ou Grupo): é para lá que o "Voltar" leva.
var _actions_origin: PanelContainer = null
## Altura do Menu com os botões da cena (px); os botões criados por código ("Amigos", "Guilda", "Ranking" e, com grupo, "Grupo") somam
## uma linha cada ([method _refresh_menu_height]).
var _menu_base_height: float = 0.0
## Amizade ([SOC-04]): painel do Menu → Amigos, o botão "Amigos" do Menu e a lista atual (vinda da [Zone]).
var _friends_panel: FriendsPanel = null
## Menu → Guilda ([SOC-06]) e a minha guilda (null = sem).
var _guild_panel: GuildPanel = null
var _guild_button: Button = null
var _guild: GuildState = null
## Menu → Ranking ([SOC-07]).
var _ranking_panel: RankingPanel = null
var _ranking_button: Button = null
## Menu → Loja premium ([JOGO-27]).
var _premium_panel: PremiumShopPanel = null
var _premium_button: Button = null
## Loja → "Trocar o nome" ([JOGO-38]).
var _rename_panel: RenamePanel = null
## Inventário: abas "Mochila" / "Visual" ([JOGO-37]) e o Guarda-roupa (aba Visual).
var _inventory_tabs: PixelTabBar = null
var _wardrobe_view: WardrobeView = null
## Menu → Tickets ([SOC-10]); só no celular (no PC o botão não existe: suporte pela Steam).
var _tickets_panel: TicketsPanel = null
var _tickets_button: Button = null
## Coliseu ([JOGO-28]): Menu → Coliseu, a janela "Partida encontrada", o botão "Sair da partida" (só na arena, no
## lugar do Coliseu), a faixa do placar no topo (só na arena) e se a HUD está no modo arena.
var _colosseum_panel: ColosseumPanel = null
var _colosseum_button: Button = null
var _colosseum_found: ColosseumFoundPanel = null
var _leave_match_button: Button = null
var _arena_bar: Label = null
## Número grande da contagem 3-2-1 antes do round 1 (centro da tela; só na fase `prep`).
var _countdown_label: Label = null
var _arena_mode: bool = false
## Toque em "Sair da partida" armado (o 2º toque confirma); volta a desarmar sozinho.
var _leave_match_armed: bool = false
## Tela de fim da partida (já na praça).
var _colosseum_result_panel: ColosseumResultPanel = null
## Menu → Eventos ([JOGO-42]): lista (Coliseu, Horda), painel da Horda, janela "Partida encontrada", fim da partida, aviso da
## fila e a camada de tela da partida (faixa, contagem, votação). [member _arena_mode] fica falso na Horda (a mochila e as
## poções continuam valendo); [member _horde_mode] liga o que muda.
var _events_panel: EventsPanel = null
var _horde_panel: HordePanel = null
var _horde_found: HordeFoundPanel = null
var _horde_result_panel: HordeResultPanel = null
var _horde_chip: Button = null
var _horde_hud: HordeHud = null
var _horde_mode: bool = false
## Fila da Horda: estou esperando e desde quando (relógio do aviso).
var _horde_queued: bool = false
var _horde_queued_since_ms: int = 0
## Fila do Coliseu ([JOGO-28]): aviso pequeno no topo enquanto espera ("Fila do Coliseu 1x1 · 0:42"); tocar reabre o
## painel (onde fica "Sair da fila"). Modo em que está na fila ("" = fora) e desde quando (relógio do aviso).
var _queue_chip: Button = null
## "Em combate" ([JOGO-33]): os segundos que faltam (0 = fora); aparece como um quadrado na [EffectBar].
var _combat_seconds: int = 0
## Barra de efeitos temporários acima dos controles ([EffectBar], [CLI-08]): escudos, redução de dano e "Em combate".
var _effect_bar: EffectBar = null
## Último pedido de efeitos do servidor (sem o "Em combate"): { kind, ability, seconds } (para refazer ao mudar o combate).
var _server_effects: Array[Dictionary] = []
var _effect_size_buttons: Dictionary[int, Button] = {}
var _queued_mode: String = ""
var _queued_since_ms: int = 0
## Ferreiro ([JOGO-16]): tela de melhoria e o botão que aparece perto dele.
var _blacksmith_panel: BlacksmithPanel = null
## Baú do acampamento ([JOGO-19]): botão "Abrir baú" (perto de um baú aberto), a janela e o baú de perto ("" = nenhum).
var _chest_panel: ChestPanel = null
var _chest_button: Button = null
## Botão de ação do castelo das guildas e a ação que ele faz agora ([JOGO-29]); "" = escondido.
var _castle_button: Button = null
var _castle_action: String = ""
var _near_chest: String = ""
## Tela de morte ([JOGO-21]), por cima de tudo.
var _death_screen: DeathScreen = null
## Janela da troca ([SOC-05]): abre com o primeiro estado da troca, fecha quando ela acaba.
var _trade_panel: TradePanel = null
var _blacksmith_button: Button = null
## Armazém ([JOGO-26]): tela e botão (mesmo lugar do botão do Ferreiro; os dois ficam a 12 m, nunca juntos).
var _storage_panel: StoragePanel = null
var _storage_button: Button = null
## Mercado ([JOGO-25]): tela e botão (mesmo lugar do botão do Ferreiro/Armazém; ficam a 12 m um do outro).
var _market_panel: MarketPanel = null
var _market_button: Button = null
## Botões das estações novas do lobby ([CRIA-09]): Alquimia ("Em breve" até as poções) e Loja premium.
var _alchemy_button: Button = null
var _premium_station_button: Button = null
## Estande do Coliseu no lobby ([MUN-06]): botão "Coliseu" (só perto dele).
var _colosseum_station_button: Button = null
## Alquimia ([JOGO-34]): tela da Bancada, as 2 cartas de consumível (embaixo do ataque e do Menu) e o "Coletar".
var _alchemy_panel: AlchemyPanel = null
var _consumable_cards: Array[TouchActionButton] = []
var _gather_button: Button = null
var _near_gather: String = ""
## Chat ([SOC-09]): painel, botão do chat (ícone de balões, com as não lidas) e o resumo das últimas mensagens em cima dos controles.
var _chat_panel: ChatPanel = null
var _chat_button: Button = null
## Bolinha vermelha com o número de não lidas, no canto de cima do balão do chat.
var _chat_badge: Label = null
var _chat_unread: int = 0
var _chat_feed: Label = null
var _chat_feed_lines: Array[String] = []
var _chat_feed_left: float = 0.0
## Quanto tempo (s) o resumo fica na tela depois da última mensagem.
const CHAT_FEED_SECONDS: float = 6.0
var _friends_button: Button = null
var _friends: FriendList = FriendList.new()
## Configuração social ([SOC-04]): opção atual de cada linha ("friendRequests"/"groupInvites" → SOCIAL_*) e os
## botões Sempre/Ocultar de cada uma (chave "linha|opção").
var _social: Dictionary[String, String] = {"friendRequests": Protocol.SOCIAL_ALWAYS, "groupInvites": Protocol.SOCIAL_ALWAYS, "guildInvites": Protocol.SOCIAL_ALWAYS, "profile": Protocol.PROFILE_PUBLIC, "tradeRequests": Protocol.SOCIAL_ALWAYS}
var _social_buttons: Dictionary[String, Button] = {}
## PC ([CLI-15]): Configuração → "Teclas" (sempre criado; o botão só aparece no PC) e os botões do modo da janela.
var _key_bindings_panel: KeyBindingsPanel = null
var _window_buttons: Dictionary[int, Button] = {}


func _ready() -> void:
	for child: Node in _card_row.get_children():
		if child is TouchActionButton:
			var card: TouchActionButton = child
			_cards.append(card)
	_set_bar_color(_health_bar, Color(0.8, 0.22, 0.22))
	# O escudo é desenhado pelo tamanho da barra: mudou o tamanho, redesenha no próximo snapshot.
	_health_bar.resized.connect(func() -> void: _last_health = Vector3(-1.0, -1.0, -1.0))
	_set_bar_color(_mana_bar, Color(0.25, 0.45, 0.9))
	_style_experience()

	_build_social_panels()
	_menu_button.tapped.connect(_open_panel.bind(_menu_panel))
	(%PlayersButton as Button).pressed.connect(_open_panel.bind(_nearby_panel))
	(%InventoryButton as Button).pressed.connect(_open_panel.bind(_inventory_panel))
	(%SettingsButton as Button).pressed.connect(_open_panel.bind(_settings_panel))
	(%MapButton as Button).pressed.connect(_open_panel.bind(_map_panel))
	(%CloseMapButton as Button).pressed.connect(_open_panel.bind(null))
	(%MapBackButton as Button).pressed.connect(_open_panel.bind(_menu_panel))
	(%CloseMenuButton as Button).pressed.connect(_open_panel.bind(null))
	(%CloseInventoryButton as Button).pressed.connect(_open_panel.bind(null))
	# X vermelho em pixel art nos botões de fechar das cenas (a fonte não tem "✕").
	for close_name: String in ["CloseMapButton", "CloseMenuButton", "CloseInventoryButton"]:
		PixelMenuPanel.style_close_button(get_node("%" + close_name) as Button)
	(%SettingsBackButton as Button).pressed.connect(_open_panel.bind(_menu_panel))
	_logout_button.pressed.connect(_on_logout_pressed)
	_inventory_view.item_pressed.connect(_show_item_detail)
	_inventory_view.empty_slot_pressed.connect(_on_empty_slot_pressed)
	_inventory_view.equip_requested.connect(equip_requested.emit)
	_inventory_view.unequip_requested.connect(unequip_requested.emit)
	_inventory_view.bag_move_requested.connect(bag_move_requested.emit)
	_inventory_view.bag_sort_requested.connect(bag_sort_requested.emit)
	_inventory_view.consumable_set_requested.connect(consumable_set_requested.emit)
	_item_detail.back_pressed.connect(func() -> void: _open_panel(_inventory_panel))
	_item_detail.action_pressed.connect(_on_item_action)
	_item_detail.destroy_confirmed.connect(_on_item_destroy)
	_item_detail.split_requested.connect(_on_item_split)
	_item_detail.consumable_card_requested.connect(_on_item_to_card)
	_item_detail.bag_open_requested.connect(func(item: InventoryState.Item) -> void:
		horde_bag_open_requested.emit(item.uid)
		_open_panel(_inventory_panel))
	_menu_dimmer.gui_input.connect(_on_dimmer_input)
	if InputActions.is_desktop():
		_setup_desktop_layout()
	_setup_safe_margins()
	_vitals_frame.resized.connect(play_area_changed.emit)
	_xp_row.resized.connect(play_area_changed.emit)
	_controls_frame.resized.connect(play_area_changed.emit)
	_toast.text = ""
	_toast.visible = false
	# Pílula dourada (variação `Toast` do tema), centrada no topo; a largura segue o texto ([method _fit_toast]).
	_toast.theme_type_variation = &"Toast"
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_fade_chat_feed(delta)
	_process_arena_bar()
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left < 0.4:
			_toast.modulate.a = clampf(_toast_left / 0.4, 0.0, 1.0)
		# Apagado = escondido (a faixa escura do fundo não fica desenhada transparente por cima do jogo).
		_toast.visible = _toast_left > 0.0


## Guarda as posições da cena e encosta a HUD nas bordas da área segura; refaz quando a tela muda de tamanho.
func _setup_safe_margins() -> void:
	for node: Control in [_vitals_frame, _xp_row, _status_label, _toast]:
		_top_base[node] = Vector2(node.offset_top, node.offset_bottom)
	for node: Control in [_controls_frame, _cast_bar_node]:
		_bottom_base[node] = Vector2(node.offset_top, node.offset_bottom)
	for node: Control in [_vitals_frame, _xp_row, _status_label, _controls_frame, _cast_bar_node]:
		_side_base[node] = Vector2(node.offset_left, node.offset_right)
	get_viewport().size_changed.connect(_apply_safe_margins)
	_apply_safe_margins()


## Parte de cima (vida/mana, XP, avisos) a [constant EDGE_MARGIN] px do topo da área segura e parte de baixo (cartas,
## joystick, ataque, menu e a barra de lançamento) a [constant EDGE_MARGIN] px da base dela. Mais espaço para o jogo
## no meio; a câmera recentraliza o boneco ([signal play_area_changed]).
func _apply_safe_margins() -> void:
	var insets: Vector2 = _safe_insets()
	var top_shift: float = insets.x + EDGE_MARGIN - SCENE_TOP_MARGIN
	var bottom_shift: float = SCENE_BOTTOM_MARGIN - (insets.y + EDGE_MARGIN)
	for node: Control in _top_base:
		node.offset_top = _top_base[node].x + top_shift
		node.offset_bottom = _top_base[node].y + top_shift
	for node: Control in _bottom_base:
		# A barra de lançamento sobe com a barra de efeitos (que fica rente à moldura, [method _effect_reserve]).
		var lift: float = _effect_reserve() if node == _cast_bar_node else 0.0
		node.offset_top = _bottom_base[node].x + bottom_shift - lift
		node.offset_bottom = _bottom_base[node].y + bottom_shift - lift
	# Lados (cantos muito arredondados, câmera na lateral): afasta só o que o sistema reservar.
	var sides: Vector2 = _safe_side_insets()
	for node: Control in _side_base:
		node.offset_left = _side_base[node].x + sides.x
		node.offset_right = _side_base[node].y - sides.y
	if _chat_button != null:
		_place_chat_ui()
	_place_effect_bar()
	_place_context_buttons()
	if _perf_overlay != null:
		_perf_overlay.offset_bottom = _controls_frame.offset_top - _effect_reserve() - 4.0
		_perf_overlay.offset_top = _controls_frame.offset_top - _effect_reserve() - 30.0
	play_area_changed.emit()


## Quanto o sistema reserva em cima e embaixo (x = topo, y = base), em px do espaço de referência: entalhe/câmera
## frontal, cantos, barra de gestos. Lido de [method DisplayServer.get_display_safe_area] (só no celular; no PC, 0).
func _safe_insets() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var window_size: Vector2i = DisplayServer.window_get_size()
	if window_size.y <= 0:
		return Vector2.ZERO
	var window_position: Vector2i = DisplayServer.window_get_position()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var top_px: float = maxf(0.0, float(safe.position.y - window_position.y))
	var bottom_px: float = maxf(0.0, float(window_position.y + window_size.y - safe.end.y))
	var scale_factor: float = get_viewport().get_visible_rect().size.y / float(window_size.y)
	return Vector2(minf(top_px * scale_factor, MAX_SAFE_INSET), minf(bottom_px * scale_factor, MAX_SAFE_INSET))


## Quanto o sistema reserva à esquerda (x) e à direita (y), em px do espaço de referência (só no celular; no PC, 0).
func _safe_side_insets() -> Vector2:
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var window_size: Vector2i = DisplayServer.window_get_size()
	if window_size.x <= 0:
		return Vector2.ZERO
	var window_position: Vector2i = DisplayServer.window_get_position()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var left_px: float = maxf(0.0, float(safe.position.x - window_position.x))
	var right_px: float = maxf(0.0, float(window_position.x + window_size.x - safe.end.x))
	var scale_factor: float = get_viewport().get_visible_rect().size.x / float(window_size.x)
	return Vector2(minf(left_px * scale_factor, MAX_SAFE_INSET), minf(right_px * scale_factor, MAX_SAFE_INSET))


## Altura (0 = topo, 1 = base da tela) do meio do espaço livre entre a moldura de vida/mana (com a linha de XP
## embaixo dela) e a dos controles. A câmera põe o boneco aí ([member IsometricCamera.screen_focus_y]), [CLI-08].
func play_area_center_ratio() -> float:
	var screen_height: float = _vitals_frame.get_viewport_rect().size.y
	if screen_height <= 0.0:
		return 0.5
	var top: float = maxf(_vitals_frame.get_global_rect().end.y, _xp_row.get_global_rect().end.y)
	var bottom: float = _controls_frame.get_global_rect().position.y
	return clampf((top + bottom) / 2.0 / screen_height, 0.0, 1.0)


## Carta [param index] (0..5).
func get_card(index: int) -> TouchActionButton:
	return _cards[index]


## Mostra as habilidades nas cartas, na ordem da HUD (até [constant CARD_COUNT]). null = slot vazio
## (carta apagada, sem texto).
func set_abilities(abilities: Array[AbilityView]) -> void:
	for i: int in range(_cards.size()):
		var ability: AbilityView = abilities[i] if i < abilities.size() else null
		_cards[i].text = ability.title if ability != null else ""
		_cards[i].caption = ability.slot_label if ability != null else ""
		_cards[i].picture = ItemIcons.ability(ability.id) if ability != null else null
		_cards[i].enabled = ability != null and not is_menu_open()
		_cards[i].queue_redraw()


## Monta a tela de Inventário ([CLI-10]): personagem 3D, os 4 slots vestidos e a mochila ([InventoryView]).
## Ver mmo-docs [JOGO-04].
func set_inventory(inventory: InventoryState) -> void:
	_inventory = inventory
	_colosseum_panel.show_inventory(inventory)
	_inventory_view.show_inventory(inventory)
	_blacksmith_panel.show_inventory(inventory)
	_storage_panel.show_inventory(inventory)
	_market_panel.show_inventory(inventory)
	_trade_panel.show_inventory(inventory)
	_alchemy_panel.show_inventory(inventory)
	_refresh_consumable_cards()
	# A ficha aberta mostrava o inventário antigo: volta para a tela do inventário.
	if _item_detail.visible:
		_open_panel(_inventory_panel)


## Barra de efeitos ([CLI-08], 2026-12-13): quadrados pequenos da esquerda para a direita, **rente à moldura de baixo**
## (1 px acima dela), começando no mesmo x da moldura, na largura dela (no PC, a da moldura centrada). Sem toque. O que fica acima dela (botões de contexto,
## barra de lançamento, medidor) sobe para além da barra: [method _effect_reserve]. O tamanho vem de [LocalSettings.effect_size].
func _build_effect_bar() -> void:
	var root: Control = $Root
	_effect_bar = EffectBar.new()
	_effect_bar.name = "EffectBar"
	_effect_bar.anchor_top = 1.0
	_effect_bar.anchor_bottom = 1.0
	_effect_bar.anchor_left = 0.0
	_effect_bar.anchor_right = 1.0
	_effect_bar.set_square_size(LocalSettings.effect_size())
	_effect_bar.rows_changed.connect(_apply_safe_margins)
	_controls_frame.resized.connect(_place_effect_bar)
	root.add_child(_effect_bar)
	root.move_child(_effect_bar, _menu_dimmer.get_index())
	_apply_safe_margins()


## Põe a barra de efeitos colada em cima da moldura de baixo, do mesmo x dela.
func _place_effect_bar() -> void:
	if _effect_bar == null:
		return
	# Mesmo x e mesma largura da moldura como ela está de fato na tela (no celular ocupa a largura; no PC é centrada, do
	# tamanho do conteúdo), em coordenadas do Root. Refeito quando a moldura muda de tamanho.
	var root: Control = $Root
	var to_local: Transform2D = root.get_global_transform().affine_inverse()
	var frame_rect: Rect2 = _controls_frame.get_global_rect()
	_effect_bar.offset_left = (to_local * frame_rect.position).x
	_effect_bar.offset_right = (to_local * frame_rect.end).x - root.size.x
	_effect_bar.offset_bottom = _controls_frame.offset_top - EFFECT_FRAME_GAP
	_effect_bar.offset_top = _effect_bar.offset_bottom - EFFECT_BAR_HEIGHT


## Altura (px) que a barra de efeitos ocupa em cima da moldura: sempre pelo menos **1 fileira** (mesmo vazia, para os
## botões não pularem), e mais quando há mais fileiras. Botões de contexto, barra de lançamento e medidor ficam acima.
func _effect_reserve() -> float:
	var size_px: int = _effect_bar.square_size() if _effect_bar != null else LocalSettings.effect_size()
	var rows: int = maxi(1, _effect_bar.rows() if _effect_bar != null else 1)
	return EFFECT_FRAME_GAP + float(rows * (size_px + EffectBar.GAP))


## Y (px) do topo da área livre logo acima da barra de efeitos: onde os botões de contexto se apoiam.
func _above_controls() -> float:
	return _controls_frame.position.y - _effect_reserve()


## Refaz a posição dos botões de contexto (Ferreiro, Mercado, Armazém, Baú, Coletar, estações do lobby).
func _place_context_buttons() -> void:
	if _blacksmith_button != null:
		_place_blacksmith_button()
	if _market_button != null:
		_place_market_button()
	if _alchemy_button != null:
		_place_lobby_station_buttons()
	if _gather_button != null:
		_place_gather_button()
	if _storage_button != null:
		_place_storage_button()
	if _chest_button != null:
		_place_chest_button()
	if _castle_button != null:
		_place_castle_button()


## Efeitos temporários do servidor (`me.effects`: { kind, ability, seconds } na ordem de chegada) mais o "Em combate":
## monta os quadrados da [EffectBar]. Escudos da mesma habilidade ganham chave própria pela ordem (o 1º, o 2º...).
func set_effects(effects: Array[Dictionary]) -> void:
	_server_effects = effects
	_refresh_effect_bar()


func _refresh_effect_bar() -> void:
	if _effect_bar == null:
		return
	var list: Array[Dictionary] = []
	var seen: Dictionary[String, int] = {}
	for effect: Dictionary in _server_effects:
		var base: String = "%s:%s" % [str(effect.get("kind", "")), str(effect.get("ability", ""))]
		var n: int = seen.get(base, 0)
		seen[base] = n + 1
		list.append({"key": "%s:%d" % [base, n], "ability": str(effect.get("ability", "")), "seconds": int(effect.get("seconds", 0))})
	# "Em combate" ([JOGO-33]): entra como um quadrado de espadas (não vale na arena do Coliseu).
	if _combat_seconds > 0 and not _arena_mode:
		list.append({"key": EffectBar.COMBAT_KEY, "ability": "", "seconds": _combat_seconds})
	_effect_bar.set_effects(list)


## "Em combate" ([JOGO-33]): segundos que faltam, do servidor (0 = fora). Vira um quadrado de espadas na [EffectBar]
## (não na arena do Coliseu, onde nada disso vale de qualquer jeito).
func set_combat(seconds: int) -> void:
	_combat_seconds = maxi(seconds, 0)
	_refresh_effect_bar()


## Telas que não abrem "Em combate" ([JOGO-33]): inventário (trocar de item) e serviços. A troca e o baú
## não estão aqui: o servidor já recusa o pedido (a tela só abre com a resposta dele).
func _combat_blocked_panels() -> Array[PanelContainer]:
	return [_inventory_panel, _item_detail, _blacksmith_panel, _storage_panel, _market_panel, _premium_panel, _alchemy_panel, _rename_panel]


## Moedas do personagem ([JOGO-15]), mostradas no Inventário.
func set_gold(amount: int) -> void:
	_inventory_view.set_gold(amount)
	_blacksmith_panel.set_gold(amount)
	_storage_panel.set_gold(amount)
	_market_panel.set_gold(amount)
	_trade_panel.set_gold(amount)


## Abre a ficha de [param item] ([param equipped] = está vestido).
func _show_item_detail(item: InventoryState.Item, equipped: bool) -> void:
	var replaces: InventoryState.Item = null
	if not equipped and _inventory != null:
		replaces = _inventory.item_in(item.slot)
	_item_detail.show_item(item, equipped, replaces)
	_open_panel(_item_detail)


func _on_empty_slot_pressed(slot: String) -> void:
	_inventory_view.show_notice(I18n.t("inventory.empty_slot", {"slot": AbilityView.slot_name(slot).to_lower()}))


## "Vestir"/"Tirar" na ficha: pede ao servidor (a tela atualiza quando o inventário novo chegar).
func _on_item_action(item: InventoryState.Item, equipped: bool) -> void:
	if equipped:
		unequip_requested.emit(item.slot, -1)
	else:
		equip_requested.emit(item.uid)
	_open_panel(_inventory_panel)


## "Dividir" numa pilha ([JOGO-34]): pede ao servidor e volta para o inventário (a vaga nova aparece com o inventário).
func _on_item_split(item: InventoryState.Item, amount: int) -> void:
	bag_split_requested.emit(item.uid, amount)
	_open_panel(_inventory_panel)


## "Consumível 1"/"Consumível 2" na ficha de uma poção ([JOGO-34]): põe na carta de consumível e volta para o inventário.
func _on_item_to_card(item: InventoryState.Item, card: int) -> void:
	consumable_set_requested.emit(card, item.item_id)
	_open_panel(_inventory_panel)
	show_toast(I18n.t("inventory.consumable_set", {"item": item.display_name(), "n": card + 1}))


## "Sim" em destruir: pede ao servidor e volta para o inventário (o item some quando o inventário novo chegar).
func _on_item_destroy(item: InventoryState.Item) -> void:
	item_destroy_requested.emit(item.uid)
	_open_panel(_inventory_panel)


## Atualiza a barra de vida (valores absolutos). [param shield] = escudo ativo: sobrevida azul-clara logo depois da
## vida, sem a barra crescer (com vida cheia cobre o fim dela), e "+N" no número ([JOGO-06]).
func set_health(current: float, maximum: float, shield: float = 0.0) -> void:
	# A cada snapshot (20/s): nada mudou, nada a fazer ([CLI-08]).
	var key: Vector3 = Vector3(current, maximum, shield)
	if key == _last_health:
		return
	_last_health = key
	_set_bar(_health_bar, _health_label, current, maximum)
	if _shield_fill == null:
		_shield_fill = ColorRect.new()
		_shield_fill.color = Color(0.55, 0.85, 1.0, 0.95)
		_shield_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_health_bar.add_child(_shield_fill)
		_health_bar.move_child(_shield_fill, 0)  # embaixo do número
	var total: float = maxf(1.0, maximum)
	var shield_ratio: float = clampf(shield / total, 0.0, 1.0)
	_shield_fill.visible = shield_ratio > 0.001
	if _shield_fill.visible:
		var start: float = clampf(minf(current / total, 1.0 - shield_ratio), 0.0, 1.0)
		_shield_fill.position = Vector2(start * _health_bar.size.x, 0.0)
		_shield_fill.size = Vector2(shield_ratio * _health_bar.size.x, _health_bar.size.y)
		_health_label.text += "  +%d" % roundi(shield)


## Atualiza a barra de mana (valores absolutos).
func set_mana(current: float, maximum: float) -> void:
	_set_bar(_mana_bar, _mana_label, current, maximum)


## Atualiza a linha de XP e o quadrado do nível ([JOGO-12]): [param xp] juntada dentro do [param level] de
## [param xp_next] que ele pede (0 = linha cheia; hoje não acontece: sem nível máximo). Valores prontos do servidor.
func set_experience(level: int, xp: float, xp_next: float) -> void:
	var key: Vector3 = Vector3(float(level), xp, xp_next)
	if key == _last_experience:
		return
	_last_experience = key
	_level_label.text = LevelText.short(level)
	if xp_next <= 0.0:
		_xp_bar.max_value = 1.0
		_xp_bar.value = 1.0
	else:
		_xp_bar.max_value = xp_next
		_xp_bar.value = clampf(xp, 0.0, xp_next)


## Texto pequeno do topo (ex.: "Username · Online: 3").
func set_status(text: String) -> void:
	_status_label.text = text


## Aviso curto no topo da tela, que some sozinho.
func show_toast(text: String) -> void:
	# Com o Inventário aberto o aviso do topo fica atrás dele: aparece na linha de aviso do inventário.
	if _inventory_panel.visible:
		_inventory_view.show_notice(text)
	if _blacksmith_panel.visible:
		_blacksmith_panel.show_notice(text)
	if _storage_panel.visible:
		_storage_panel.show_notice(text)
	if _market_panel.visible:
		_market_panel.show_notice(text)
	if _alchemy_panel.visible:
		_alchemy_panel.show_notice(text)
	var fresh: bool = _toast_left <= 0.0
	_toast.text = text
	_fit_toast()
	_toast.visible = true
	_toast.modulate.a = 1.0
	# Texto longo fica mais tempo (dá para ler): 1,8 s + 0,05 s por letra, até 5 s.
	_toast_left = minf(_TOAST_SECONDS + text.length() * 0.05, _TOAST_MAX_SECONDS)
	if fresh:
		UiFx.fade_in(_toast, 0.12)


## Aviso de tudo que entrou no inventário ([signal Network.items_gained]): "+3 Fragmento de rubi, +1 Espada".
func show_items_gained(gained: Dictionary[String, int]) -> void:
	SoundPlayer.play("item_pickup")
	var parts: Array[String] = []
	for item_name: String in gained:
		parts.append(I18n.t("hud.item_gained", {"n": gained[item_name], "item": item_name}))
	show_toast(", ".join(parts))


## Ajusta a pílula do aviso ao texto: uma linha da largura do texto, centrada; texto que não cabe na tela
## (menos [constant _TOAST_SIDE_PX] de cada lado) quebra em linhas com a largura máxima.
func _fit_toast() -> void:
	var box: StyleBox = _toast.get_theme_stylebox(&"normal")
	var max_width: float = maxf(_toast.get_parent_area_size().x - _TOAST_SIDE_PX * 2.0, 120.0)
	# Largura de uma linha medida pelo próprio Label (inclui o contorno da letra e a margem da pílula).
	_toast.autowrap_mode = TextServer.AUTOWRAP_OFF
	# + 2 px: folga do arredondamento, para a última letra não pular de linha.
	var one_line: float = ceilf(_toast.get_minimum_size().x) + 2.0
	var wraps: bool = one_line > max_width
	var width: float = max_width if wraps else one_line
	# Quebra ligada antes das bordas: com ela desligada a largura mínima (a linha inteira) prendia a pílula larga e
	# fora do centro.
	_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wraps else TextServer.AUTOWRAP_OFF
	# Altura pelas linhas quebradas na largura final: deixar o Label se medir sozinho fazia ele quebrar o texto na
	# largura antiga (estreita) e a pílula virava um arco da tela inteira (aviso de PvP em 2 linhas, 2026-12-08).
	var font: Font = _toast.get_theme_font(&"font")
	var font_size: int = _toast.get_theme_font_size(&"font_size")
	var inner: float = width - box.get_margin(SIDE_LEFT) - box.get_margin(SIDE_RIGHT) - 2.0
	var text_height: float = font.get_height(font_size)
	if wraps:
		text_height = font.get_multiline_string_size(_toast.text, HORIZONTAL_ALIGNMENT_CENTER, inner, font_size).y
	var height: float = ceilf(text_height + box.get_margin(SIDE_TOP) + box.get_margin(SIDE_BOTTOM))
	_toast.offset_left = -width / 2.0
	_toast.offset_right = width / 2.0
	_toast.offset_bottom = _toast.offset_top + height
	# O Label só refaz a medida depois de saber a largura nova: encolhe de novo no fim do quadro.
	_shrink_toast.call_deferred(height)


## Volta a pílula do aviso para [param height] px de altura (a medida velha do Label a deixava esticada).
func _shrink_toast(height: float) -> void:
	_toast.offset_bottom = _toast.offset_top + height
	_toast.size.y = height


## true com algum painel do menu aberto.
func is_menu_open() -> bool:
	for panel: PanelContainer in _all_panels():
		if panel.visible:
			return true
	return false


## true com "Jogadores Próximos" aberto: a [Zone] manda a lista a cada snapshot ([method set_nearby_players]).
func is_nearby_open() -> bool:
	return _nearby_panel.visible


## Atualiza a lista de Jogadores Próximos ([param players] já em ordem de distância, [SOC-02]).
func set_nearby_players(players: Array[PlayerState]) -> void:
	_nearby_panel.show_players(players)


## Chegaram os Atributos pedidos: mostra se a tela deles ainda está esperando por esse jogador.
func show_attributes(attributes: PlayerAttributes) -> void:
	_attributes_panel.show_attributes(attributes)


## O pedido de Atributos falhou (ex.: o jogador saiu da zona): mostra [param message] na tela deles, se aberta.
func show_attributes_error(message: String) -> void:
	if _attributes_panel.visible:
		_attributes_panel.show_error(message)


## Cria os painéis sociais ([SOC-02]) por cima do fundo escurecido e liga X/"Voltar"/opções.
func _build_social_panels() -> void:
	var root: Control = $Root
	_nearby_panel = NearbyPlayersPanel.new()
	_actions_panel = PlayerActionsPanel.new()
	_attributes_panel = AttributesPanel.new()
	for panel: PixelMenuPanel in [_nearby_panel, _actions_panel, _attributes_panel]:
		root.add_child(panel)
		panel.close_pressed.connect(_open_panel.bind(null))
	_nearby_panel.back_pressed.connect(_open_panel.bind(_menu_panel))
	_actions_panel.back_pressed.connect(func() -> void: _open_panel(_actions_origin))
	_attributes_panel.back_pressed.connect(_open_panel.bind(_actions_panel))
	# Resposta não chegou no tempo limite: "Tentar de novo" refaz o pedido.
	_attributes_panel.retry_requested.connect(inspect_requested.emit)
	_nearby_panel.player_chosen.connect(_on_nearby_player_chosen)
	_actions_panel.option_chosen.connect(_on_player_option)
	_actions_origin = _nearby_panel
	_build_group_ui()
	_build_friends_ui()
	_build_guild_ui()
	_build_ranking_ui()
	_build_premium_ui()
	_build_colosseum_ui()
	_build_horde_ui()
	_build_tickets_ui()
	_build_effect_bar()
	_build_language_setting()
	_build_social_settings()
	_build_perf_setting()
	_build_combat_feel_settings()
	_build_audio_settings()
	_build_desktop_settings()
	_finish_settings_tabs()
	_build_back_button()
	_build_blacksmith_ui()
	_build_storage_ui()
	_build_market_ui()
	_build_lobby_station_buttons()
	_build_chat_ui()
	_build_chest_ui()
	_build_trade_ui()
	_death_screen = DeathScreen.new()
	_death_screen.respawn_pressed.connect(respawn_requested.emit)
	# Último filho da HUD: fica por cima de painéis, joystick e cartas.
	add_child(_death_screen)


## Ferreiro ([JOGO-16]): botão "Ferreiro" acima da moldura dos controles (só aparece perto dele,
## [method set_blacksmith_near]) e a tela de melhoria em tela inteira.
func _build_blacksmith_ui() -> void:
	var root: Control = $Root
	_blacksmith_panel = BlacksmithPanel.new()
	root.add_child(_blacksmith_panel)
	_blacksmith_panel.close_pressed.connect(_open_panel.bind(null))
	_blacksmith_panel.upgrade_requested.connect(upgrade_requested.emit)
	_blacksmith_panel.fuse_requested.connect(fuse_requested.emit)
	_blacksmith_panel.shop_open_requested.connect(shop_open_requested.emit)
	_blacksmith_panel.shop_buy_requested.connect(shop_buy_requested.emit)
	_blacksmith_panel.shop_sell_requested.connect(shop_sell_requested.emit)
	_blacksmith_button = PixelMenuPanel.make_button(I18n.t("hud.blacksmith"))
	I18n.bind(_blacksmith_button, "hud.blacksmith")
	_blacksmith_button.custom_minimum_size = Vector2(260.0, 84.0)
	_blacksmith_button.visible = false
	_blacksmith_button.pressed.connect(_open_panel.bind(_blacksmith_panel))
	# Antes do fundo escurecido do Menu (fica atrás dos painéis).
	root.add_child(_blacksmith_button)
	root.move_child(_blacksmith_button, _menu_dimmer.get_index())
	_controls_frame.resized.connect(_place_blacksmith_button)
	_place_blacksmith_button()


func _place_blacksmith_button() -> void:
	var view: Vector2 = ($Root as Control).size
	_blacksmith_button.size = _blacksmith_button.custom_minimum_size
	_blacksmith_button.position = Vector2((view.x - _blacksmith_button.size.x) / 2.0, _above_controls() - _blacksmith_button.size.y - 16.0)


## Perto (ou longe) de um ferreiro vivo ([JOGO-16]): mostra/esconde o botão "Ferreiro"; longe, fecha a tela dele.
func set_blacksmith_near(near: bool) -> void:
	if _blacksmith_button.visible != near:
		_blacksmith_button.visible = near
		_place_blacksmith_button()
	if not near and _blacksmith_panel.visible:
		_open_panel(null)
		show_toast(I18n.t("hud.left_blacksmith"))


## Mercado ([JOGO-25]): botão "Mercado" (moeda) no lugar do botão do Ferreiro (só perto da tenda,
## [method set_market_near]) e a tela do Mercado.
func _build_market_ui() -> void:
	var root: Control = $Root
	_market_panel = MarketPanel.new()
	root.add_child(_market_panel)
	_market_panel.close_pressed.connect(_open_panel.bind(null))
	_market_panel.list_requested.connect(market_list_requested.emit)
	_market_panel.mine_requested.connect(market_mine_requested.emit)
	_market_panel.sell_requested.connect(market_sell_requested.emit)
	_market_panel.buy_requested.connect(market_buy_requested.emit)
	_market_panel.cancel_requested.connect(market_cancel_requested.emit)
	_market_button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(I18n.t("hud.market")), "icon_coin")
	I18n.bind(_market_button, "hud.market")
	_market_button.custom_minimum_size = Vector2(260.0, 84.0)
	_market_button.visible = false
	_market_button.pressed.connect(_open_panel.bind(_market_panel))
	root.add_child(_market_button)
	root.move_child(_market_button, _menu_dimmer.get_index())
	_controls_frame.resized.connect(_place_market_button)
	_place_market_button()


func _place_market_button() -> void:
	var view: Vector2 = ($Root as Control).size
	_market_button.size = _market_button.custom_minimum_size
	_market_button.position = Vector2((view.x - _market_button.size.x) / 2.0, _above_controls() - _market_button.size.y - 16.0)


## Perto (ou longe) da tenda do Mercador ([JOGO-25]): mostra/esconde o botão; longe, fecha a tela.
func set_market_near(near: bool) -> void:
	if _market_button.visible != near:
		_market_button.visible = near
		_place_market_button()
	if not near and _market_panel.visible:
		_open_panel(null)
		show_toast(I18n.t("hud.left_market"))


## Estações novas do lobby ([CRIA-09]): botões "Alquimia" (poção) e "Loja premium" (diamante) no lugar dos botões
## do Ferreiro/Mercador/Armazém (só perto delas, [method set_alchemy_near]/[method set_premium_near]). A Alquimia abre a
## Bancada ([AlchemyPanel], [JOGO-34]); a Loja premium abre a mesma loja do Menu.
func _build_lobby_station_buttons() -> void:
	_build_alchemy_ui()
	_alchemy_button = _make_station_button(I18n.t("hud.alchemy"), "icon_potion")
	I18n.bind(_alchemy_button, "hud.alchemy")
	_alchemy_button.pressed.connect(func() -> void: _open_panel(_alchemy_panel))
	_premium_station_button = _make_station_button(I18n.t("hud.premium_shop"), "icon_diamond")
	I18n.bind(_premium_station_button, "hud.premium_shop")
	_premium_station_button.pressed.connect(_open_panel.bind(_premium_panel))
	# Estande do Coliseu ([MUN-06]): abre a mesma janela do Menu (a tela do Coliseu é criada depois: busca na hora).
	_colosseum_station_button = _make_station_button(I18n.t("hud.colosseum"), "icon_colosseum")
	I18n.bind(_colosseum_station_button, "hud.colosseum")
	_colosseum_station_button.pressed.connect(func() -> void: _open_panel(_colosseum_panel))
	_controls_frame.resized.connect(_place_lobby_station_buttons)
	_place_lobby_station_buttons()


## Botão de estação escondido, acima dos controles (mesmo tamanho dos outros botões de estação).
func _make_station_button(text: String, icon: String) -> Button:
	var root: Control = $Root
	var button: Button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(text), icon)
	button.custom_minimum_size = Vector2(300.0, 84.0)
	button.visible = false
	root.add_child(button)
	root.move_child(button, _menu_dimmer.get_index())
	return button


func _place_lobby_station_buttons() -> void:
	var view: Vector2 = ($Root as Control).size
	for button: Button in [_alchemy_button, _premium_station_button, _colosseum_station_button]:
		button.size = button.custom_minimum_size
		button.position = Vector2((view.x - button.size.x) / 2.0, _above_controls() - button.size.y - 16.0)


## Perto (ou longe) do estande do Coliseu ([MUN-06]): mostra/esconde o botão "Coliseu" (a janela continua no Menu).
func set_colosseum_near(near: bool) -> void:
	if _colosseum_station_button.visible != near:
		_colosseum_station_button.visible = near
		_place_lobby_station_buttons()


## Perto (ou longe) da bancada de alquimia: mostra/esconde o botão; longe, fecha a tela dela.
func set_alchemy_near(near: bool) -> void:
	if _alchemy_button.visible != near:
		_alchemy_button.visible = near
		_place_lobby_station_buttons()
	if not near and _alchemy_panel.visible:
		_open_panel(null)
		show_toast(I18n.t("hud.left_alchemy"))


# --- Alquimia ([JOGO-34]) ---

## Poção → recurso que ela enche (as cartas com o mesmo recurso dividem a recarga). ATENÇÃO: PotionEffect.resource em
## mmo-server/src/items/stackables.ts.
const POTION_RESOURCE: Dictionary[String, String] = {"health_potion": "hp", "mana_potion": "mana"}
## Lado (px) do botão quadrado de coletar (a mão).
const GATHER_BUTTON_PX: float = 112.0
## Tamanho (px) da mão dentro do botão de coletar.
const GATHER_ICON_PX: int = 72
## Tamanho (px) de cada carta de consumível: mais baixa que as cartas, na largura do botão de cima.
const CONSUMABLE_CARD_SIZE: Vector2 = Vector2(160.0, 76.0)


## Tela da Bancada, as 2 cartas de consumível e o botão de coletar (a mão; mesmo lugar do "Abrir baú").
func _build_alchemy_ui() -> void:
	var root: Control = $Root
	_alchemy_panel = AlchemyPanel.new()
	root.add_child(_alchemy_panel)
	_alchemy_panel.close_pressed.connect(_open_panel.bind(null))
	_alchemy_panel.craft_requested.connect(craft_requested.emit)
	_blacksmith_panel.craft_requested.connect(craft_requested.emit)
	# Cartas de consumível: lado a lado numa linha embaixo do ataque e do Menu (pedido do dono, 2026-12-08).
	for i: int in range(2):
		var card: TouchActionButton = TouchActionButton.new()
		card.custom_minimum_size = CONSUMABLE_CARD_SIZE
		card.card_texture = _menu_button.card_texture
		card.card_pressed_texture = _menu_button.card_pressed_texture
		card.font_size = 22
		card.tapped.connect(_on_consumable_tapped.bind(i))
		_consumable_row.add_child(card)
		_consumable_cards.append(card)
	_refresh_consumable_cards()
	# Só a mão (pedido do dono, 2026-12-08): "Coletar Cogumelo..." cortava; vale para todo ponto de coleta.
	_gather_button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(""), "icon_hand", GATHER_ICON_PX)
	_gather_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gather_button.custom_minimum_size = Vector2(GATHER_BUTTON_PX, GATHER_BUTTON_PX)
	_gather_button.visible = false
	_gather_button.pressed.connect(func() -> void: gather_requested.emit(_near_gather))
	root.add_child(_gather_button)
	root.move_child(_gather_button, _menu_dimmer.get_index())
	_controls_frame.resized.connect(_place_gather_button)
	_place_gather_button()


func _place_gather_button() -> void:
	var view: Vector2 = ($Root as Control).size
	_gather_button.size = _gather_button.custom_minimum_size
	_gather_button.position = Vector2((view.x - _gather_button.size.x) / 2.0, _above_controls() - _gather_button.size.y - 16.0)


## As cartas de consumível mostram a poção posta e quantas há; vazia = "Poção / vazia". No Coliseu ficam apagadas
## (poção não vale lá, [JOGO-28]).
func _refresh_consumable_cards() -> void:
	for i: int in range(_consumable_cards.size()):
		var card: TouchActionButton = _consumable_cards[i]
		var item_id: String = _inventory.consumable_ids[i] if _inventory != null else ""
		var count: int = _inventory.consumable_counts[i] if _inventory != null else 0
		var has: bool = not item_id.is_empty() and count > 0
		# Na HUD só a figura da poção e quantas há (sem o nome: "Vida" saía da carta; pedido do dono, 2026-12-08).
		# Vazia: no celular "Poção / vazia"; no PC só a tecla (a carta apagada já diz que está vazia).
		var desktop: bool = InputActions.is_desktop()
		card.picture_only = true
		card.text = "" if has or desktop else I18n.t("hud.potion")
		card.caption = "" if has or desktop else (I18n.t("hud.colosseum") if _arena_mode else I18n.t("hud.empty"))
		card.badge = str(count) if has else ""
		card.picture = ItemIcons.item(item_id) if has else null
		# Menu aberto = fundo escurecido visível (não usa is_menu_open: roda antes de todas as telas existirem).
		card.enabled = not _arena_mode and not _menu_dimmer.visible
		card.modulate.a = 1.0 if has else 0.6
		card.queue_redraw()


func _on_consumable_tapped(card: int) -> void:
	if _inventory == null or _inventory.consumable_ids[card].is_empty() or _inventory.consumable_counts[card] <= 0:
		show_toast(I18n.t("hud.put_potion", {"n": card + 1}))
		return
	if _consumable_cards[card].cooldown_remaining() > 0.0:
		return
	consumable_use_requested.emit(card)


## Bebeu a poção ([signal Network.consumable_used]): as cartas com o mesmo tipo (vida ou mana) entram em recarga.
func show_consumable_used(_card: int, resource: String, cooldown: float) -> void:
	SoundPlayer.play("potion_drink")
	if _inventory == null:
		return
	for i: int in range(_consumable_cards.size()):
		if POTION_RESOURCE.get(_inventory.consumable_ids[i], "") == resource:
			_consumable_cards[i].set_cooldown(cooldown, cooldown)


## Receitas do welcome ([member Network.recipes]): Fornalha do Ferreiro e Bancada.
func set_recipes(recipes: Array[CraftRecipe]) -> void:
	_blacksmith_panel.set_recipes(recipes)
	_alchemy_panel.set_recipes(recipes)


## Craft feito ([signal Network.craft_result]): mensagem na tela aberta.
func show_craft_result(item_name: String, made: int) -> void:
	SoundPlayer.play("craft_done")
	if _alchemy_panel.visible:
		_alchemy_panel.show_result(item_name, made)
	elif _blacksmith_panel.visible:
		_blacksmith_panel.show_craft_result(item_name, made)
	else:
		show_toast(I18n.t("hud.crafted", {"n": made, "item": item_name}))


## Perto de um ponto de coleta disponível ([param node_id]; "" = nenhum): mostra a mão de coletar. [param label]
## ("Cogumelo vermelho") só vai na dica do botão: na tela fica só o ícone.
func set_gather_near(node_id: String, label: String) -> void:
	if node_id == _near_gather:
		return
	_near_gather = node_id
	_gather_button.tooltip_text = I18n.t("hud.gather_item", {"item": label}) if not label.is_empty() else I18n.t("hud.gather")
	_gather_button.visible = not node_id.is_empty()
	_place_gather_button()


## Coleta ([signal Network.gather_event]): começou → barrinha com o ícone; terminou/cancelou → some, com o aviso.
func show_gather(state: String, seconds: float, item_name: String, item_id: String) -> void:
	match state:
		"started":
			cast_bar.start(ItemIcons.item(item_id), seconds)
		"done":
			cast_bar.stop()
			show_toast(I18n.t("hud.gathered", {"item": I18n.item_name(item_id, item_name)}))
		"full":
			cast_bar.stop()
			show_toast(I18n.t("hud.bag_full"))
		"cancelled":
			cast_bar.stop()
			show_toast(I18n.t("hud.gather_cancelled"))


## Perto (ou longe) da estação da Loja premium: mostra/esconde o botão (a loja aberta fica: ela também abre pelo Menu).
func set_premium_near(near: bool) -> void:
	if _premium_station_button.visible != near:
		_premium_station_button.visible = near
		_place_lobby_station_buttons()


## Mercado: página da busca, seus anúncios e ação feita ([Network]).
func show_market_page(listings: Array[MarketListing], total: int, page: int, page_size: int) -> void:
	_market_panel.show_page(listings, total, page, page_size)


func show_market_mine(listings: Array[MarketListing], max_listings: int) -> void:
	_market_panel.show_mine(listings, max_listings)


func show_market_result(action: String, item_name: String, price: int, gold: int) -> void:
	if action == "buy":
		SoundPlayer.play("coin_spend")
	_market_panel.show_result(action, item_name, price, gold)


## Um item seu vendeu no Mercado (ao vivo ou ao entrar): aviso no topo.
func show_market_sold(item_name: String, price: int, buyer_name: String) -> void:
	SoundPlayer.play("coin_gain")
	show_toast(I18n.t("market.sold_toast", {"item": item_name, "price": InventoryView.format_gold(price), "name": buyer_name}))


## Chat ([SOC-09]): botão do chat (só o sprite do balão de fala, sem moldura; não lidas numa bolinha vermelha) à direita, logo acima da moldura dos controles (o do Ferreiro/Armazém fica no meio),
## o painel na metade de baixo e o resumo das 2 últimas mensagens à esquerda, que some em [constant CHAT_FEED_SECONDS] s.
func _build_chat_ui() -> void:
	var root: Control = $Root
	_chat_panel = ChatPanel.new()
	root.add_child(_chat_panel)
	_chat_panel.close_pressed.connect(_open_panel.bind(null))
	_chat_panel.send_requested.connect(chat_send_requested.emit)
	# Só o sprite do balão de fala (`icon_speech`: branco, com as reticências), sem a moldura de botão (flat); escurece um pouco
	# enquanto é tocado.
	_chat_button = PixelMenuPanel.set_icon(Button.new(), "icon_speech", 72)
	_chat_button.flat = true
	_chat_button.focus_mode = Control.FOCUS_NONE
	_chat_button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_chat_button.add_theme_color_override("icon_pressed_color", Color(0.7, 0.7, 0.7))
	_chat_button.add_theme_color_override("icon_hover_pressed_color", Color(0.7, 0.7, 0.7))
	_chat_button.custom_minimum_size = Vector2(88.0, 88.0)
	_chat_button.pressed.connect(open_chat)
	_chat_badge = Label.new()
	_chat_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chat_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chat_badge.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	_chat_badge.add_theme_color_override("font_color", Color.WHITE)
	var badge_style: StyleBoxFlat = StyleBoxFlat.new()
	badge_style.bg_color = Color(0.85, 0.15, 0.12)
	badge_style.set_corner_radius_all(14)
	badge_style.content_margin_left = 6.0
	badge_style.content_margin_right = 6.0
	_chat_badge.add_theme_stylebox_override("normal", badge_style)
	_chat_badge.custom_minimum_size = Vector2(28.0, 28.0)
	_chat_badge.position = Vector2(62.0, -2.0)
	_chat_badge.visible = false
	_chat_button.add_child(_chat_badge)
	root.add_child(_chat_button)
	root.move_child(_chat_button, _menu_dimmer.get_index())
	_chat_feed = Label.new()
	I18n.player_text(_chat_feed)
	_chat_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_feed.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	_chat_feed.add_theme_constant_override("outline_size", 8)
	_chat_feed.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_chat_feed.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chat_feed.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_chat_feed.visible = false
	root.add_child(_chat_feed)
	root.move_child(_chat_feed, _menu_dimmer.get_index())
	_controls_frame.resized.connect(_place_chat_ui)
	_place_chat_ui()


func _place_chat_ui() -> void:
	var view: Vector2 = ($Root as Control).size
	var top: float = _controls_frame.position.y
	_chat_button.size = _chat_button.custom_minimum_size
	_chat_button.position = Vector2(view.x - _chat_button.size.x - 24.0, top - _chat_button.size.y - 16.0)
	_chat_feed.size = Vector2(view.x * 0.62, 120.0)
	_chat_feed.position = Vector2(24.0, top - 120.0 - 16.0)


## Abre o chat (zera as não lidas). No PC ([CLI-15]) o cursor já fica no campo da mensagem.
func open_chat() -> void:
	_chat_unread = 0
	_chat_badge.visible = false
	_chat_feed.visible = false
	_open_panel(_chat_panel)
	if InputActions.is_desktop() and _chat_panel.visible:
		_chat_panel.focus_input.call_deferred()


## Chegou uma mensagem do chat ([signal Network.chat_received]): vai para o painel; com ele fechado, conta como não
## lida e aparece no resumo.
func add_chat_message(message: ChatMessage) -> void:
	_chat_panel.add_message(message)
	if message.from_id != _own_id:
		match message.channel:
			"private":
				SoundPlayer.play_notification("notify_message")
			"group", "guild":
				SoundPlayer.play_notification("notify_chat", -3.0)
	if _chat_panel.visible:
		return
	if message.from_id != _own_id:
		_chat_unread += 1
		_chat_badge.text = str(_chat_unread) if _chat_unread < 100 else "99+"
		_chat_badge.reset_size()
		_chat_badge.visible = true
	_chat_feed_lines.append(ChatPanel.short_line(message))
	if _chat_feed_lines.size() > 2:
		_chat_feed_lines.pop_front()
	_chat_feed.text = "\n".join(_chat_feed_lines)
	_chat_feed.add_theme_color_override("font_color", ChatPanel.COLORS.get(message.channel, Color.WHITE))
	_chat_feed.visible = true
	_chat_feed.modulate.a = 1.0
	_chat_feed_left = CHAT_FEED_SECONDS


## Sua mensagem foi recusada ([signal Network.chat_refused]).
func show_chat_refused(channel: String, reason: String, seconds: int) -> void:
	if _chat_panel.visible:
		_chat_panel.show_refused(channel, reason, seconds)
	else:
		show_toast(ChatPanel.refused_text(channel, reason, seconds))


## Resumo do chat: some aos poucos depois de [constant CHAT_FEED_SECONDS] s.
func _fade_chat_feed(delta: float) -> void:
	if _chat_feed == null or not _chat_feed.visible:
		return
	_chat_feed_left -= delta
	if _chat_feed_left <= 0.0:
		_chat_feed.visible = false
		_chat_feed_lines.clear()
	elif _chat_feed_left < 1.0:
		_chat_feed.modulate.a = _chat_feed_left


## Armazém ([JOGO-26]): botão "Armazém" (baú) no lugar do botão do Ferreiro (só aparece perto do baú grande,
## [method set_storage_near]) e a tela do Armazém.
func _build_storage_ui() -> void:
	var root: Control = $Root
	_storage_panel = StoragePanel.new()
	root.add_child(_storage_panel)
	_storage_panel.close_pressed.connect(_open_panel.bind(null))
	_storage_panel.put_requested.connect(storage_put_requested.emit)
	_storage_panel.take_requested.connect(storage_take_requested.emit)
	_storage_panel.buy_tab_requested.connect(storage_buy_tab_requested.emit)
	_storage_button = PixelMenuPanel.set_icon(PixelMenuPanel.make_button(I18n.t("hud.storage")), "icon_chest")
	I18n.bind(_storage_button, "hud.storage")
	_storage_button.custom_minimum_size = Vector2(260.0, 84.0)
	_storage_button.visible = false
	_storage_button.pressed.connect(_open_panel.bind(_storage_panel))
	root.add_child(_storage_button)
	root.move_child(_storage_button, _menu_dimmer.get_index())
	_controls_frame.resized.connect(_place_storage_button)
	_place_storage_button()


func _place_storage_button() -> void:
	var view: Vector2 = ($Root as Control).size
	_storage_button.size = _storage_button.custom_minimum_size
	_storage_button.position = Vector2((view.x - _storage_button.size.x) / 2.0, _above_controls() - _storage_button.size.y - 16.0)


## Perto (ou longe) do baú do Armazém ([JOGO-26]): mostra/esconde o botão; longe, fecha a tela.
func set_storage_near(near: bool) -> void:
	if _storage_button.visible != near:
		_storage_button.visible = near
		_place_storage_button()
	if not near and _storage_panel.visible:
		_open_panel(null)
		show_toast(I18n.t("hud.left_storage"))


## Baú ([JOGO-19]): botão "Abrir baú" no mesmo lugar do "Ferreiro" (os dois nunca aparecem juntos: o ferreiro fica
## na praça e os baús nos acampamentos) e a janela do baú.
func _build_chest_ui() -> void:
	var root: Control = $Root
	_chest_panel = ChestPanel.new()
	root.add_child(_chest_panel)
	_chest_panel.close_pressed.connect(_open_panel.bind(null))
	_chest_panel.back_pressed.connect(_open_panel.bind(null))
	_chest_panel.take_requested.connect(chest_take_requested.emit)
	_chest_panel.take_all_requested.connect(chest_take_all_requested.emit)
	_chest_button = PixelMenuPanel.make_button(I18n.t("hud.open_chest"))
	I18n.bind(_chest_button, "hud.open_chest")
	_chest_button.custom_minimum_size = Vector2(260.0, 84.0)
	_chest_button.visible = false
	_chest_button.pressed.connect(func() -> void: chest_open_requested.emit(_near_chest))
	root.add_child(_chest_button)
	root.move_child(_chest_button, _menu_dimmer.get_index())
	_controls_frame.resized.connect(_place_chest_button)
	_place_chest_button()


## Botão de ação do castelo ([JOGO-29]): Capturar, Pegar bolsa (do baú ou do chão) ou Cancelar. Criado na primeira vez.
func _ensure_castle_button() -> void:
	if _castle_button != null:
		return
	var root: Control = $Root
	_castle_button = PixelMenuPanel.make_button("")
	_castle_button.custom_minimum_size = Vector2(300.0, 92.0)
	_castle_button.visible = false
	_castle_button.pressed.connect(func() -> void: castle_action_requested.emit(_castle_action))
	root.add_child(_castle_button)
	root.move_child(_castle_button, _menu_dimmer.get_index())
	_controls_frame.resized.connect(_place_castle_button)
	_place_castle_button()


func _place_castle_button() -> void:
	var view: Vector2 = ($Root as Control).size
	_castle_button.size = _castle_button.custom_minimum_size
	# Mesmo lugar do "Abrir baú" e da mão de coletar, um pouco acima (o castelo e os baús dos acampamentos nunca se encontram).
	_castle_button.position = Vector2((view.x - _castle_button.size.x) / 2.0, _above_controls() - _castle_button.size.y - 16.0 - 100.0)


## Mostra o botão da ação [param action] do castelo ("" = esconde): "capture", "take_bag", "pickup", "cancel_capture", "cancel_pickup".
func set_castle_action(action: String) -> void:
	_ensure_castle_button()
	if action == _castle_action:
		return
	_castle_action = action
	_castle_button.visible = not action.is_empty()
	if not action.is_empty():
		_castle_button.text = I18n.t("hud.castle_" + action)
	_place_castle_button()


## Barra de captura da bandeira ([param kind] "capture", 30 s) ou de pegar a bolsa do chão ("pickup", 10 s) por
## [param seconds] s, com o ícone do que se faz. Some em [method hide_castle_bar].
func show_castle_bar(kind: String, seconds: float) -> void:
	var icon: String = "icon_guild" if kind == "capture" else "icon_coin"
	cast_bar.start(PixelMenuPanel.icon_texture(icon, 40), seconds)


## Esconde a barra do castelo (cancelou, terminou ou perdeu a captura).
func hide_castle_bar() -> void:
	cast_bar.stop()


func _place_chest_button() -> void:
	var view: Vector2 = ($Root as Control).size
	_chest_button.size = _chest_button.custom_minimum_size
	_chest_button.position = Vector2((view.x - _chest_button.size.x) / 2.0, _above_controls() - _chest_button.size.y - 16.0)


## Perto (ou longe) de um baú ABERTO ([param chest_id]; "" = nenhum): mostra/esconde "Abrir baú"; longe, fecha a janela.
func set_chest_near(chest_id: String) -> void:
	if chest_id == _near_chest:
		return
	_near_chest = chest_id
	_chest_button.visible = not chest_id.is_empty()
	_place_chest_button()
	if _chest_panel.visible and _chest_panel.chest_id() != chest_id:
		_open_panel(null)


## Morreu ([JOGO-21]): fecha o que estiver aberto e começa a tela de morte com o relatório do servidor.
func show_death(report: DeathReport) -> void:
	_open_panel(null)
	_death_screen.start(report)


## Está morto (snapshot): garante a tela (sem o relatório ainda, só "Você morreu" e o botão) e o tempo para renascer.
## Na arena do Coliseu ([JOGO-28]) não há tela de morte nem renascer: a faixa do placar mostra "Morto — assistindo o
## time" até o próximo round.
func set_dead(dead: bool, respawn_in: float) -> void:
	if _arena_mode:
		_arena_dead = dead
		_refresh_arena_bar()
		return
	if dead:
		if not _death_screen.is_showing():
			_open_panel(null)
			_death_screen.start_without_report()
		_death_screen.set_respawn_in(respawn_in)
	elif _death_screen.is_showing():
		_death_screen.finish()


## Chegou o que sobrou para você no baú [param chest] (resposta a abrir/pegar): abre a janela (ou atualiza).
func show_chest_loot(chest: ChestInfo, entries: Array[LootEntry]) -> void:
	_chest_panel.show_loot(chest, entries)
	if not _chest_panel.visible:
		_open_panel(_chest_panel)


## Resultado de uma tentativa no ferreiro ([signal Network.upgrade_result]).
func show_upgrade_result(uid: String, success: bool, cost: int, attribute: String, level: int, points: int) -> void:
	SoundPlayer.play("upgrade_ok" if success else "upgrade_fail")
	_blacksmith_panel.show_result(uid, success, cost, attribute, level, points)


## Lista da Loja do Ferreiro chegou ([signal Network.shop_received], [JOGO-23]).
func show_shop(items: Array[InventoryState.Item], prices: Array[int]) -> void:
	_blacksmith_panel.show_shop(items, prices)


## Compra/venda feita na Loja do Ferreiro ([signal Network.shop_result]).
func show_shop_result(action: String, item_id: String, gold: int) -> void:
	SoundPlayer.play("coin_spend" if action == "buy" else "coin_gain")
	_blacksmith_panel.show_shop_result(action, item_id, gold)


## Resultado de uma fusão no ferreiro ([signal Network.fuse_result], [JOGO-20]).
func show_fuse_result(uid: String, levels_gained: int, xp_gained: float, level: int, xp: float, xp_next: float) -> void:
	_blacksmith_panel.show_fuse_result(uid, levels_gained, xp_gained, level, xp, xp_next)


## Grupo ([SOC-03]): painel do Menu → Grupo, botão "Grupo" no Menu (cópia do de Jogadores Próximos, logo depois dele;
## escondido sem grupo) e a janela do convite (acima de tudo, fora do ciclo do Menu: não pausa o jogo).
func _build_group_ui() -> void:
	var root: Control = $Root
	_group_panel = GroupPanel.new()
	root.add_child(_group_panel)
	_group_panel.close_pressed.connect(_open_panel.bind(null))
	_group_panel.back_pressed.connect(_open_panel.bind(_menu_panel))
	_group_panel.member_chosen.connect(_on_group_member_chosen)
	_group_panel.leave_pressed.connect(_on_leave_group_pressed)
	var players_button: Button = %PlayersButton
	_group_button = players_button.duplicate() as Button
	_group_button.name = "GroupButton"
	_group_button.unique_name_in_owner = false
	I18n.bind(_group_button, "hud.group")
	_group_button.visible = false
	players_button.add_sibling(_group_button)
	_group_button.pressed.connect(_open_panel.bind(_group_panel))
	_menu_base_height = _menu_panel.offset_bottom - _menu_panel.offset_top
	_invite_panel = RequestPanel.new()
	root.add_child(_invite_panel)
	_invite_panel.answered.connect(_on_request_answered)


## Amizade ([SOC-04]): painel do Menu → Amigos e o botão "Amigos" (sempre visível, logo depois do "Grupo").
func _build_friends_ui() -> void:
	var root: Control = $Root
	_friends_panel = FriendsPanel.new()
	root.add_child(_friends_panel)
	_friends_panel.close_pressed.connect(_open_panel.bind(null))
	_friends_panel.back_pressed.connect(_open_panel.bind(_menu_panel))
	_friends_panel.friend_chosen.connect(_on_friend_chosen)
	_friends_panel.show_friends(_friends)
	var players_button: Button = %PlayersButton
	_friends_button = players_button.duplicate() as Button
	_friends_button.name = "FriendsButton"
	_friends_button.unique_name_in_owner = false
	I18n.bind(_friends_button, "hud.friends")
	_friends_button.visible = true
	_group_button.add_sibling(_friends_button)
	_friends_button.pressed.connect(_open_panel.bind(_friends_panel))
	_refresh_menu_height()


## Guilda ([SOC-06]): painel do Menu → Guilda e o botão "Guilda" (sempre visível, logo depois de "Amigos").
func _build_guild_ui() -> void:
	var root: Control = $Root
	_guild_panel = GuildPanel.new()
	root.add_child(_guild_panel)
	_guild_panel.close_pressed.connect(_open_panel.bind(null))
	_guild_panel.back_pressed.connect(func() -> void:
		if not _guild_panel.go_back():
			_open_panel(_menu_panel))
	_guild_panel.member_chosen.connect(_on_guild_member_chosen)
	_guild_panel.create_pressed.connect(func(guild_name: String, tag: String, description: String) -> void:
		guild_create_requested.emit(guild_name, tag, description))
	_guild_panel.list_requested.connect(func(query: String) -> void: guild_list_requested.emit(query))
	_guild_panel.info_requested.connect(func(guild_id: String) -> void: guild_info_requested.emit(guild_id))
	_guild_panel.join_requested.connect(func(guild_id: String) -> void: guild_join_requested.emit(guild_id))
	_guild_panel.request_answered.connect(func(player_id: String, accept: bool) -> void: guild_request_answered.emit(player_id, accept))
	_guild_panel.description_saved.connect(func(description: String) -> void: guild_description_saved.emit(description))
	_guild_panel.leave_pressed.connect(guild_leave_requested.emit)
	var players_button: Button = %PlayersButton
	_guild_button = players_button.duplicate() as Button
	_guild_button.name = "GuildButton"
	_guild_button.unique_name_in_owner = false
	I18n.bind(_guild_button, "hud.guild")
	# Ícone próprio (escudo azul com espada, [CLI-08]); duplicado de "Jogadores Próximos", vinha com o ícone deles.
	PixelMenuPanel.set_icon(_guild_button, "icon_guild")
	_guild_button.visible = true
	_friends_button.add_sibling(_guild_button)
	_guild_button.pressed.connect(_open_panel.bind(_guild_panel))
	_refresh_menu_height()


## Ranking ([SOC-07]): painel do Menu → Ranking e o botão "Ranking" (sempre visível, logo depois de "Guilda").
func _build_ranking_ui() -> void:
	var root: Control = $Root
	_ranking_panel = RankingPanel.new()
	root.add_child(_ranking_panel)
	_ranking_panel.close_pressed.connect(_open_panel.bind(null))
	_ranking_panel.back_pressed.connect(_open_panel.bind(_menu_panel))
	_ranking_panel.ranking_requested.connect(func(category: String, period: String) -> void: ranking_requested.emit(category, period))
	var players_button: Button = %PlayersButton
	_ranking_button = players_button.duplicate() as Button
	_ranking_button.name = "RankingButton"
	_ranking_button.unique_name_in_owner = false
	I18n.bind(_ranking_button, "hud.ranking")
	_ranking_button.visible = true
	_guild_button.add_sibling(_ranking_button)
	_ranking_button.pressed.connect(_open_panel.bind(_ranking_panel))
	_refresh_menu_height()


## Loja premium ([JOGO-27]): painel do Menu → Loja e o botão "Loja" (ícone de diamante, logo depois de "Ranking").
func _build_premium_ui() -> void:
	_premium_panel = PremiumShopPanel.new()
	$Root.add_child(_premium_panel)
	_premium_panel.close_pressed.connect(_open_panel.bind(null))
	_premium_panel.back_pressed.connect(_open_panel.bind(_menu_panel))
	_premium_panel.open_requested.connect(premium_open_requested.emit)
	_premium_panel.buy_requested.connect(func(product_id: String, expected_price: int) -> void: premium_buy_requested.emit(product_id, expected_price))
	_premium_panel.wardrobe_requested.connect(open_wardrobe)
	_premium_panel.rename_requested.connect(_open_panel.bind(_rename_panel))
	_premium_panel.pack_requested.connect(func(pack_id: String) -> void: premium_pack_requested.emit(pack_id))
	_premium_panel.history_requested.connect(premium_history_requested.emit)
	_premium_button = _ranking_button.duplicate() as Button
	_premium_button.name = "PremiumButton"
	I18n.bind(_premium_button, "hud.shop")
	PixelMenuPanel.set_icon(_premium_button, "icon_diamond")
	_ranking_button.add_sibling(_premium_button)
	var recall_button: Button = _ranking_button.duplicate() as Button
	recall_button.name = "RecallButton"
	I18n.bind(recall_button, "hud.recall")
	PixelMenuPanel.set_icon(recall_button, "icon_exit")
	_premium_button.add_sibling(recall_button)
	recall_button.pressed.connect(func() -> void:
		_open_panel(null)
		recall_requested.emit())
	_premium_button.pressed.connect(_open_panel.bind(_premium_panel))
	_refresh_menu_height()
	# Trocar o nome ([JOGO-38]): "Voltar" volta para a Loja.
	_rename_panel = RenamePanel.new()
	_rename_panel.name = "RenamePanel"
	$Root.add_child(_rename_panel)
	_rename_panel.close_pressed.connect(_open_panel.bind(null))
	_rename_panel.back_pressed.connect(_open_panel.bind(_premium_panel))
	_rename_panel.rename_requested.connect(func(new_username: String, expected_price: int) -> void:
		premium_rename_requested.emit(new_username, expected_price))
	_build_wardrobe_ui()


## Guarda-roupa ([JOGO-37]): abas "Mochila" / "Visual" no topo do Inventário; a Visual troca o conteúdo pelo
## [WardrobeView]. Feito por código para não mexer na cena do Inventário.
func _build_wardrobe_ui() -> void:
	var column: Node = _inventory_view.get_parent()
	_inventory_tabs = PixelTabBar.new()
	_inventory_tabs.name = "InventoryTabs"
	I18n.bind(_inventory_tabs.add_tab("bag", I18n.t("inventory.tab_bag")), "inventory.tab_bag")
	I18n.bind(_inventory_tabs.add_tab("visual", I18n.t("inventory.tab_visual")), "inventory.tab_visual")
	column.add_child(_inventory_tabs)
	column.move_child(_inventory_tabs, _inventory_view.get_index())
	_wardrobe_view = WardrobeView.new()
	_wardrobe_view.name = "WardrobeView"
	_wardrobe_view.visible = false
	column.add_child(_wardrobe_view)
	column.move_child(_wardrobe_view, _inventory_view.get_index() + 1)
	_inventory_tabs.tab_selected.connect(_show_inventory_tab)
	_inventory_tabs.select("bag")
	_wardrobe_view.wardrobe_set_requested.connect(func(kind: String, set_name: String, cosmetic_id: String) -> void:
		wardrobe_set_requested.emit(kind, set_name, cosmetic_id))
	_wardrobe_view.shop_requested.connect(func(product_id: String) -> void:
		_open_panel(_premium_panel)
		_premium_panel.open_product(product_id))
	_inventory_panel.visibility_changed.connect(func() -> void:
		if not _inventory_panel.visible:
			_show_inventory_tab("bag"))


## Mostra a aba [param id] do Inventário ("bag" = mochila, "visual" = Guarda-roupa).
func _show_inventory_tab(id: String) -> void:
	_inventory_tabs.select(id)
	_inventory_view.visible = id != "visual"
	_wardrobe_view.visible = id == "visual"
	if id == "visual":
		_refresh_wardrobe()


## Abre o Inventário na aba Visual (o "Usar" da Loja).
func open_wardrobe() -> void:
	_open_panel(_inventory_panel)
	if _inventory_panel.visible:
		_show_inventory_tab("visual")


## Redesenha o Guarda-roupa com o estado da Loja e o jogador local.
func _refresh_wardrobe() -> void:
	if _wardrobe_view == null:
		return
	var network: Network = Network.instance
	var me: PlayerState = null if network == null else network.get_player(network.player_id)
	_wardrobe_view.show_state(null if network == null else network.premium, me)


## Tickets ([SOC-10]): painel do Menu → Tickets e o botão "Tickets" (logo depois de "Coliseu"). Só no celular: no PC
## ([CLI-15]) o suporte é o da Steam, então nem o botão nem o painel existem.
func _build_tickets_ui() -> void:
	if InputActions.is_desktop():
		return
	_tickets_panel = TicketsPanel.new()
	$Root.add_child(_tickets_panel)
	_tickets_panel.close_pressed.connect(_open_panel.bind(null))
	_tickets_panel.back_pressed.connect(func() -> void:
		if not _tickets_panel.go_back():
			_open_panel(_menu_panel))
	_tickets_panel.list_requested.connect(ticket_list_requested.emit)
	_tickets_panel.staff_list_requested.connect(ticket_staff_list_requested.emit)
	_tickets_panel.create_requested.connect(func(kind: String, title: String, text: String) -> void:
		ticket_create_requested.emit(kind, title, text))
	_tickets_panel.progress_requested.connect(func(ticket_id: String) -> void: ticket_progress_requested.emit(ticket_id))
	_tickets_panel.close_requested.connect(func(ticket_id: String, reply: String) -> void:
		ticket_close_requested.emit(ticket_id, reply))
	_tickets_button = _ranking_button.duplicate() as Button
	_tickets_button.name = "TicketsButton"
	I18n.bind(_tickets_button, "hud.tickets")
	PixelMenuPanel.set_icon(_tickets_button, "icon_list")
	_tickets_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tickets_button.pressed.connect(_open_panel.bind(_tickets_panel))
	# Mesma linha do "Mapa" (duas palavras curtas, metade da largura cada): uma linha a mais não cabia no Menu de uma
	# tela 720×1280 (o teste da interface, [CLI-12], acusou o X e o "Sair da conta" fora da tela).
	var map_button: Button = %MapButton
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "MapTicketsRow"
	row.add_theme_constant_override("separation", 16)
	map_button.add_sibling(row)
	map_button.reparent(row, false)
	map_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_tickets_button)


## Liga a aba "Todos" do Menu → Tickets para a equipe (moderador/admin, veio no auth_ok).
func set_ticket_staff(staff: bool) -> void:
	if _tickets_panel != null:
		_tickets_panel.set_staff(staff)


## Chegou a lista dos meus tickets.
func show_my_tickets(tickets: Array[TicketInfo], open: int, max_open: int) -> void:
	if _tickets_panel != null:
		_tickets_panel.show_mine(tickets, open, max_open)


## Chegou a lista de todos os tickets (equipe).
func show_staff_tickets(tickets: Array[TicketInfo]) -> void:
	if _tickets_panel != null:
		_tickets_panel.show_all(tickets)


## Ticket enviado / atendido: aviso no topo e o painel volta para a lista certa.
func on_ticket_result(action: String, title: String) -> void:
	match action:
		"create":
			show_toast(I18n.t("tickets.sent"))
		"progress":
			show_toast(I18n.t("tickets.in_progress_toast", {"title": title}))
		"close":
			show_toast(I18n.t("tickets.closed_toast", {"title": title}))
	if _tickets_panel != null:
		_tickets_panel.on_result(action)


## A equipe respondeu um ticket meu: aviso no topo (ver a resposta em Menu → Tickets).
func show_ticket_answered(title: String) -> void:
	SoundPlayer.play_notification("notify_ticket")
	show_toast(I18n.t("tickets.answered_toast", {"title": title}))


## Coliseu ([JOGO-28]): painel do Menu → Coliseu e o botão "Coliseu" (logo depois de "Loja"); a janela "Partida
## encontrada"; o botão "Sair da partida" (no lugar do Coliseu, só na arena) e a faixa do placar no topo.
func _build_colosseum_ui() -> void:
	var root: Control = $Root
	_colosseum_panel = ColosseumPanel.new()
	root.add_child(_colosseum_panel)
	_colosseum_panel.close_pressed.connect(_open_panel.bind(null))
	_colosseum_panel.back_pressed.connect(func() -> void: _open_panel(_events_panel))
	_colosseum_panel.open_requested.connect(colosseum_open_requested.emit)
	_colosseum_panel.queue_requested.connect(func(mode: String) -> void: colosseum_queue_requested.emit(mode))
	_colosseum_panel.leave_requested.connect(colosseum_leave_requested.emit)
	_colosseum_button = _ranking_button.duplicate() as Button
	_colosseum_button.name = "EventsButton"
	# O botão do Menu agora é "Eventos" ([JOGO-42]): abre a lista com o Coliseu e a Horda (o estande do Coliseu no lobby
	# continua abrindo o painel do Coliseu direto).
	I18n.bind(_colosseum_button, "hud.events")
	PixelMenuPanel.set_icon(_colosseum_button, "icon_colosseum")
	_premium_button.add_sibling(_colosseum_button)
	_colosseum_button.pressed.connect(func() -> void: _open_panel(_events_panel))
	_leave_match_button = _ranking_button.duplicate() as Button
	_leave_match_button.name = "LeaveMatchButton"
	_leave_match_button.text = I18n.t("hud.leave_match")
	PixelMenuPanel.set_icon(_leave_match_button, "icon_exit")
	_leave_match_button.visible = false
	_colosseum_button.add_sibling(_leave_match_button)
	_leave_match_button.pressed.connect(_on_leave_match_pressed)
	_colosseum_found = ColosseumFoundPanel.new()
	root.add_child(_colosseum_found)
	_colosseum_found.answered.connect(func(accept: bool) -> void: colosseum_answered.emit(accept))
	_arena_bar = PixelMenuPanel.make_label("")
	_arena_bar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_arena_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_arena_bar.offset_top = 180.0
	_arena_bar.offset_bottom = 260.0
	_arena_bar.add_theme_font_size_override("font_size", 32)
	_arena_bar.add_theme_constant_override("outline_size", 8)
	_arena_bar.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_arena_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_arena_bar.visible = false
	root.add_child(_arena_bar)
	root.move_child(_arena_bar, _menu_dimmer.get_index())
	_countdown_label = PixelMenuPanel.make_label("")
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_countdown_label.add_theme_font_size_override("font_size", 220)
	_countdown_label.add_theme_constant_override("outline_size", 16)
	_countdown_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_countdown_label.visible = false
	root.add_child(_countdown_label)
	root.move_child(_countdown_label, _menu_dimmer.get_index())
	_queue_chip = PixelMenuPanel.make_button("")
	PixelMenuPanel.set_icon(_queue_chip, "icon_colosseum", 28)
	_queue_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_queue_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_queue_chip.offset_top = 270.0
	_queue_chip.offset_left = -170.0
	_queue_chip.offset_right = 170.0
	_queue_chip.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	_queue_chip.modulate = Color(1, 1, 1, 0.9)
	_queue_chip.visible = false
	_queue_chip.pressed.connect(_open_panel.bind(_colosseum_panel))
	root.add_child(_queue_chip)
	root.move_child(_queue_chip, _menu_dimmer.get_index())
	_colosseum_result_panel = ColosseumResultPanel.new()
	root.add_child(_colosseum_result_panel)
	_colosseum_result_panel.close_pressed.connect(_open_panel.bind(null))
	_colosseum_result_panel.back_pressed.connect(_open_panel.bind(null))
	_refresh_menu_height()


## Liga/desliga o modo arena do Coliseu ([JOGO-28]): na arena o inventário real, a Loja, o Grupo e o Coliseu somem
## do Menu (o servidor recusaria com `in_colosseum`) e aparecem "Sair da partida" e a faixa do placar.
func set_arena_mode(on: bool) -> void:
	_arena_mode = on
	_arena_dead = false
	(%InventoryButton as Button).visible = not on
	_premium_button.visible = not on
	_colosseum_button.visible = not on
	_group_button.visible = not on and _group_button.visible
	_leave_match_button.visible = on
	_leave_match_armed = false
	_refresh_consumable_cards()
	_leave_match_button.text = I18n.t("hud.leave_match")
	_arena_bar.visible = on
	if on:
		_colosseum_found.close()
		# A partida começou: a fila acabou (o servidor manda o colosseum_info novo depois).
		_queued_mode = ""
	_refresh_queue_chip()
	_refresh_arena_bar()
	_refresh_effect_bar()


## Coliseu: tela do Coliseu chegou. Acabou de entrar na fila → fecha o painel e deixa só o aviso pequeno no topo
## ([method _refresh_queue_chip]); saiu da fila (botão, saiu da praça: o servidor tira e manda isto) → o aviso some.
func show_colosseum_info(info: ColosseumData.Info) -> void:
	_colosseum_panel.show_info(info)
	var entered: bool = _queued_mode.is_empty() and not info.queued.is_empty()
	if entered:
		_queued_since_ms = Time.get_ticks_msec()
		if _colosseum_panel.visible:
			_open_panel(null)
	_queued_mode = info.queued
	_refresh_queue_chip()


## Aviso da fila do Coliseu: visível só esperando na fila e fora da arena, com o modo e há quanto tempo espera.
func _refresh_queue_chip() -> void:
	if _queue_chip == null:
		return
	_queue_chip.visible = not _queued_mode.is_empty() and not _arena_mode
	if not _queue_chip.visible:
		return
	var seconds: int = (Time.get_ticks_msec() - _queued_since_ms) / 1000
	var text: String = I18n.t("hud.colosseum_queue", {"mode": _queued_mode, "time": "%d:%02d" % [seconds / 60, seconds % 60]})
	if _queue_chip.text != text:
		_queue_chip.text = text


## Coliseu: "Partida encontrada" (janela no alto; não pausa o jogo).
func show_colosseum_found(mode: String, seconds: int, total: int) -> void:
	_colosseum_found.open(mode, seconds, total)


## Coliseu: quantos já aceitaram.
func show_colosseum_accept_status(accepted: int, total: int) -> void:
	_colosseum_found.set_accepted(accepted, total)


## Coliseu: a partida encontrada caiu.
func show_colosseum_cancelled(reason: String, requeued: bool, ban_seconds: int) -> void:
	_colosseum_found.close()
	var text: String = I18n.t("colosseum.requeued") if requeued else I18n.t("colosseum.left_queue")
	if reason == "you_refused" and ban_seconds > 0:
		text = I18n.t("colosseum.banned", {"n": ceili(ban_seconds / 60.0)})
	show_toast(text)
	_colosseum_panel.show_message(text, not requeued)


## Coliseu: recusa do servidor (praça, bloqueio, healer no 1x1...) aparece no painel, se aberto.
func show_colosseum_error(message: String) -> void:
	_colosseum_panel.show_message(message)


## Coliseu: placar novo da partida (fase, round, tempo).
func set_colosseum_state(state: ColosseumData.MatchState) -> void:
	_arena_state = state
	if state != null:
		_colosseum_found.close()
	_refresh_arena_bar()


## Coliseu: fim da partida (o prêmio já entrou na conta): abre a tela de fim.
func show_colosseum_result(result: ColosseumData.Result) -> void:
	_colosseum_result_panel.show_result(result)
	_open_panel(_colosseum_result_panel)


## Placar da partida e se estou morto (faixa do topo na arena).
var _arena_state: ColosseumData.MatchState = null
var _arena_dead: bool = false


func _process_arena_bar() -> void:
	if _arena_mode:
		_refresh_arena_bar()
	elif not _queued_mode.is_empty():
		_refresh_queue_chip()
	if _horde_queued:
		_refresh_horde_chip()


## Texto da faixa do placar: fase, round, placar (meu time primeiro), tempo e, morto, "assistindo o time".
func _refresh_arena_bar() -> void:
	if _arena_bar == null or not _arena_mode:
		return
	var state: ColosseumData.MatchState = _arena_state
	if state == null:
		_arena_bar.text = I18n.t("hud.colosseum")
		return
	var mine: int = state.score[state.team]
	var theirs: int = state.score[1 - state.team]
	var seconds: int = state.seconds_now()
	var clock: String = "%d:%02d" % [seconds / 60, seconds % 60]
	var text: String = ""
	match state.phase:
		ColosseumData.PHASE_LOADING:
			text = I18n.t("arena.loading", {"time": clock})
		ColosseumData.PHASE_PREP:
			text = I18n.t("arena.prep")
		ColosseumData.PHASE_ROUND:
			text = I18n.t("arena.round", {"round": state.round, "mine": mine, "theirs": theirs, "time": clock})
		ColosseumData.PHASE_PAUSE:
			text = I18n.t("arena.pause", {"round": state.round, "mine": mine, "theirs": theirs, "n": seconds})
		_:
			text = I18n.t("arena.over", {"mine": mine, "theirs": theirs})
	if _arena_dead and state.phase == ColosseumData.PHASE_ROUND:
		text += "\n" + I18n.t("arena.dead")
	_arena_bar.text = text
	_countdown_label.visible = state.phase == ColosseumData.PHASE_PREP
	if _countdown_label.visible:
		_countdown_label.text = str(maxi(1, ceili((state.seconds_left * 1000.0 - (Time.get_ticks_msec() - state.received_ms)) / 1000.0)))


## "Sair da partida": 1º toque arma ("Tocar de novo para sair"), 2º confirma o abandono.
func _on_leave_match_pressed() -> void:
	if not _leave_match_armed:
		_leave_match_armed = true
		_leave_match_button.text = I18n.t("hud.leave_confirm")
		get_tree().create_timer(4.0).timeout.connect(func() -> void:
			_leave_match_armed = false
			if _leave_match_button != null:
				_leave_match_button.text = I18n.t("hud.leave_match"))
		return
	_leave_match_armed = false
	_open_panel(null)
	colosseum_leave_match_requested.emit()


## Horda ([JOGO-42]): monta o painel Eventos, o da Horda, a janela "Partida encontrada", o fim da partida, o aviso da fila e a camada
## de tela da partida.
func _build_horde_ui() -> void:
	var root: Control = $Root
	_events_panel = EventsPanel.new()
	root.add_child(_events_panel)
	_events_panel.close_pressed.connect(_open_panel.bind(null))
	_events_panel.back_pressed.connect(_open_panel.bind(_menu_panel))
	_events_panel.colosseum_chosen.connect(_open_panel.bind(_colosseum_panel))
	_events_panel.horde_chosen.connect(func() -> void: _open_panel(_horde_panel))
	_horde_panel = HordePanel.new()
	root.add_child(_horde_panel)
	_horde_panel.close_pressed.connect(_open_panel.bind(null))
	_horde_panel.back_pressed.connect(_open_panel.bind(_events_panel))
	_horde_panel.open_requested.connect(horde_open_requested.emit)
	_horde_panel.queue_requested.connect(horde_queue_requested.emit)
	_horde_panel.leave_requested.connect(horde_leave_requested.emit)
	_horde_panel.set_group(_group, _own_id)
	_horde_found = HordeFoundPanel.new()
	root.add_child(_horde_found)
	_horde_found.answered.connect(func(accept: bool) -> void: horde_answered.emit(accept))
	_horde_result_panel = HordeResultPanel.new()
	root.add_child(_horde_result_panel)
	_horde_result_panel.close_pressed.connect(_open_panel.bind(null))
	_horde_result_panel.back_pressed.connect(_open_panel.bind(null))
	_horde_chip = PixelMenuPanel.make_button("")
	PixelMenuPanel.set_icon(_horde_chip, "icon_colosseum", 28)
	_horde_chip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_horde_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_horde_chip.offset_top = 340.0
	_horde_chip.offset_left = -170.0
	_horde_chip.offset_right = 170.0
	_horde_chip.add_theme_font_size_override("font_size", PixelMenuPanel.MIN_FONT_PX)
	_horde_chip.modulate = Color(1, 1, 1, 0.9)
	_horde_chip.visible = false
	_horde_chip.pressed.connect(_open_panel.bind(_horde_panel))
	root.add_child(_horde_chip)
	root.move_child(_horde_chip, _menu_dimmer.get_index())
	_horde_hud = HordeHud.new()
	root.add_child(_horde_hud)
	root.move_child(_horde_hud, _menu_dimmer.get_index())
	_horde_hud.voted.connect(func(choice: String) -> void: horde_voted.emit(choice))


## Liga/desliga o modo da arena da Horda ([JOGO-42]): somem do Menu a Loja premium, o Grupo e os Eventos (o servidor recusaria
## com `in_horde`); não há "Sair da partida" (só se sai pela votação). O Inventário, a mochila e as poções continuam.
func set_horde_mode(on: bool) -> void:
	_horde_mode = on
	if on:
		_premium_button.visible = false
		_colosseum_button.visible = false
		_group_button.visible = false
		_horde_found.close()
		_horde_queued = false
	_horde_hud.set_active(on)
	_refresh_horde_chip()


## Horda: a tela da Horda chegou. Acabou de entrar na fila → fecha o painel e deixa só o aviso pequeno no topo.
func show_horde_info(info: HordeData.Info) -> void:
	_horde_panel.show_info(info)
	if info.queued and not _horde_queued:
		_horde_queued_since_ms = Time.get_ticks_msec()
		if _horde_panel.visible:
			_open_panel(null)
	_horde_queued = info.queued
	_refresh_horde_chip()


## Aviso da fila da Horda: visível só esperando na fila, fora da partida.
func _refresh_horde_chip() -> void:
	if _horde_chip == null:
		return
	_horde_chip.visible = _horde_queued and not _horde_mode
	if not _horde_chip.visible:
		return
	var seconds: int = (Time.get_ticks_msec() - _horde_queued_since_ms) / 1000
	var text: String = I18n.t("hud.horde_queue", {"time": "%d:%02d" % [seconds / 60, seconds % 60]})
	if _horde_chip.text != text:
		_horde_chip.text = text


## Horda: "Partida encontrada" (janela no alto; não pausa o jogo).
func show_horde_found(seconds: int, total: int) -> void:
	_horde_found.open(seconds, total)


## Horda: quantos já aceitaram.
func show_horde_accept_status(accepted: int, total: int) -> void:
	_horde_found.set_accepted(accepted, total)


## Horda: a partida encontrada caiu (sem punição); a fila acabou para todos.
func show_horde_cancelled(reason: String) -> void:
	_horde_found.close()
	_horde_queued = false
	_refresh_horde_chip()
	var text: String = I18n.t("horde.cancelled_" + reason) if I18n.has("horde.cancelled_" + reason) else I18n.t("horde.cancelled_left")
	show_toast(text)
	_horde_panel.show_message(text, true)


## Horda: recusa do servidor (fora do lobby, mochila cheia, já em fila...) aparece no painel, se aberto (o aviso na tela já vem do mundo).
func show_horde_error(message: String) -> void:
	_horde_panel.show_message(message)


## Horda: estado novo da partida (fase, horda, monstros, votação).
func set_horde_state(state: HordeData.State) -> void:
	if state != null:
		_horde_found.close()
	_horde_hud.set_state(state)


## Horda: fim da partida (o prêmio já entrou na conta): abre a tela de fim.
func show_horde_result(result: HordeData.Result) -> void:
	_horde_result_panel.show_result(result)
	_open_panel(_horde_result_panel)


## Horda: o que a Sacola aberta deu (os equipamentos já estão na mochila).
func show_horde_bag(result: HordeData.BagResult) -> void:
	var names: Array[String] = []
	for item: Dictionary in result.items:
		names.append(Protocol.read_string(item, "name"))
	var text: String = I18n.t("horde.bag_opened", {"wave": result.wave, "n": result.items.size(), "fragments": result.fragments})
	if not names.is_empty():
		text += "\n" + ", ".join(names)
	show_toast(text)


## Loja premium: estado novo (saldo, efeitos, catálogo).
func show_premium(state: PremiumState) -> void:
	var network: Network = Network.instance
	if network != null:
		_premium_panel.set_player(network.get_player(network.player_id))
		_rename_panel.show_state(state, network.username)
	_premium_panel.show_state(state)
	if _wardrobe_view != null and _wardrobe_view.visible:
		_refresh_wardrobe()


## Loja premium: compra feita (mensagem na Loja e aviso na tela).
func show_premium_result(kind: String, _id: String, item_name: String, diamonds: int) -> void:
	_premium_panel.show_result(kind, item_name, diamonds)
	if kind == "rename":
		return
	show_toast(I18n.t("shop.diamonds_added", {"n": InventoryView.format_gold(diamonds)}) if kind == "pack" else I18n.t("shop.bought", {"item": item_name}))


## Loja premium: o preço mudou entre os toques (a oferta virou); quem estava comprando pede confirmação de novo.
func show_premium_price_changed(product_id: String, price: int) -> void:
	if product_id == "rename" and _rename_panel.visible:
		_rename_panel.show_price_changed(price)
	else:
		_premium_panel.show_price_changed(product_id, price)


## Outra recusa da Loja premium (já possui, convidado, compra em andamento): mensagem na Loja.
func show_premium_error(message: String) -> void:
	_premium_panel.show_error(message)


## Trocou o nome ([JOGO-38]).
func show_renamed(new_username: String, _next_in: int) -> void:
	_rename_panel.show_done(new_username)
	show_toast(I18n.t("rename.done_toast", {"name": new_username}))


## Recusa da troca de nome: a mensagem do servidor na tela de trocar o nome.
func show_rename_error(_code: String, message: String) -> void:
	_rename_panel.show_error(message)


## Loja premium: histórico de compras chegou.
func show_premium_history(entries: Array[PremiumState.HistoryEntry]) -> void:
	_premium_panel.show_history(entries)


## Loja premium: recusou por falta de Diamantes (a Loja abre os pacotes).
func show_premium_not_enough() -> void:
	_premium_panel.show_not_enough()


## Troca ([SOC-05]): a janela da troca (no ciclo dos painéis: pausa os controles enquanto aberta).
func _build_trade_ui() -> void:
	_trade_panel = TradePanel.new()
	$Root.add_child(_trade_panel)
	_trade_panel.offer_changed.connect(func(uids: Array[String], gold: int) -> void: trade_offer_changed.emit(uids, gold))
	_trade_panel.confirm_pressed.connect(trade_confirm_requested.emit)
	_trade_panel.cancel_pressed.connect(_open_panel.bind(null))


## Chegou um pedido de troca: janela Aceitar/Recusar no alto da tela ([RequestPanel]).
func show_trade_request(from_id: String, from_name: String, expires_in: float) -> void:
	_invite_panel.add_request(RequestPanel.KIND_TRADE, from_id, from_name, expires_in)


## Chegou o estado da minha troca: abre a janela (fechando o que estiver aberto) ou atualiza. Abrir descarta os outros
## pedidos de troca (só uma troca por vez).
func show_trade(state: TradeState) -> void:
	var opening: bool = not _trade_panel.is_active()
	_trade_panel.show_state(state)
	if opening:
		_invite_panel.clear_kind(RequestPanel.KIND_TRADE)
	if not _trade_panel.visible:
		_open_panel(_trade_panel)


## A troca acabou ([param message] = aviso: aconteceu, cancelada, longe...): fecha a janela sem mandar "cancelar".
func end_trade(message: String) -> void:
	var was_open: bool = _trade_panel.visible
	_trade_panel.clear()
	if was_open:
		_open_panel(null)
	if not message.is_empty():
		show_toast(message)


## Chegou uma tabela de ranking: mostra se o painel ainda está naquela aba.
func show_ranking(ranking: RankingData) -> void:
	_ranking_panel.show_ranking(ranking, _guild != null)


## Minha guilda mudou ([param guild] null = sem guilda; [param own_id] = meu id): atualiza o painel; se as opções
## abertas eram de alguém que saiu da guilda, volta para a lista. Entrar numa guilda descarta os outros convites.
func set_guild(guild: GuildState, own_id: String) -> void:
	var joined: bool = _guild == null and guild != null
	_guild = guild
	_own_id = own_id
	_guild_panel.show_guild(guild, own_id)
	if joined:
		_invite_panel.clear_kind(RequestPanel.KIND_GUILD)
	var from_guild: bool = _actions_panel.visible and _actions_origin == _guild_panel
	if from_guild and (guild == null or guild.find_member(_actions_panel.player_id) == null):
		_open_panel(_guild_panel)


## Chegou a lista do Procurar guilda (da busca [param query]).
func show_guild_list(query: String, guilds: Array[GuildState.Summary]) -> void:
	_guild_panel.show_list(query, guilds)


## Chegou a ficha de uma guilda.
func show_guild_info(info: GuildState.Info) -> void:
	_guild_panel.show_info(info)


## Chegou um convite de guilda: janela Aceitar/Recusar no alto da tela ([RequestPanel]).
func show_guild_invite(from_id: String, from_name: String, guild_title: String, expires_in: float) -> void:
	_invite_panel.add_request(RequestPanel.KIND_GUILD, from_id, from_name, expires_in, guild_title)


## true se posso convidar [param player_id] para a minha guilda: sou líder/oficial, há vaga e ele não tem guilda.
func _can_guild_invite(player_id: String) -> bool:
	if _guild == null or player_id == _own_id or not _guild.can_invite(_own_id) or _guild.members.size() >= GuildState.MAX_MEMBERS:
		return false
	var state: PlayerState = Network.instance.get_player(player_id) if Network.instance != null else null
	return state != null and state.guild_id.is_empty()


## Tocou num membro no painel da Guilda: Atributos (se está na zona), Solicitar amizade, e conforme o meu cargo
## Promover/Rebaixar (líder) e Expulsar (líder: qualquer um; oficial: membro comum).
func _on_guild_member_chosen(player_id: String, title: String) -> void:
	var options: Array[PlayerActionsPanel.Option] = []
	if Network.instance != null and Network.instance.get_player(player_id) != null:
		options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_ATTRIBUTES, I18n.t("actions.attributes")))
	options.append_array(_friend_request_options(player_id))
	if _guild != null:
		if _guild.role_of(_own_id) == GuildState.ROLE_LEADER:
			var role: String = _guild.role_of(player_id)
			if role == GuildState.ROLE_MEMBER:
				options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_GUILD_PROMOTE, I18n.t("actions.promote")))
			elif role == GuildState.ROLE_OFFICER:
				options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_GUILD_DEMOTE, I18n.t("actions.demote")))
		if _guild.can_kick(_own_id, player_id):
			options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_GUILD_KICK, I18n.t("actions.guild_kick")))
	_actions_origin = _guild_panel
	_actions_panel.show_options(player_id, title, options)
	_open_panel(_actions_panel)


## Configuração ([SOC-04]): "Solicitações de amizade" e "Convites de grupo", cada uma com os botões Sempre/Ocultar, e
## "Perfil" com Público/Amigos/Ninguém ([SOC-08]); o escolhido aceso (filete e texto dourados, [method PixelMenuPanel.mark_tab]), os outros apagados. Acima do "Voltar".
func _build_social_settings() -> void:
	for key: String in _SOCIAL_ROWS.keys():
		var buttons: HBoxContainer = _add_setting_row(SETTINGS_TAB_GAME, _SOCIAL_ROWS[key])
		var options: Dictionary = _SOCIAL_OPTIONS[key]
		for value: String in options.keys():
			var button: Button = PixelMenuPanel.make_button("")
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.pressed.connect(_on_social_option.bind(key, value))
			buttons.add_child(button)
			_social_buttons["%s|%s" % [key, value]] = button
	_refresh_social_buttons()


## Configuração → Jogo → "Idioma" ([CLI-16]): Português / English, salvo só neste aparelho. Troca na hora: as telas
## abertas e a HUD mudam juntas ([method _on_language_changed]).
func _build_language_setting() -> void:
	var buttons: HBoxContainer = _add_setting_row(SETTINGS_TAB_GAME, "settings.language")
	for language_code: String in LocaleInfo.LANGUAGES:
		# O nome de cada idioma fica sempre na própria língua (quem não entende a atual acha a sua).
		var button: Button = PixelMenuPanel.make_button(I18n.t("settings.language.%s" % language_code))
		button.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(I18n.set_language.bind(language_code))
		buttons.add_child(button)
		_language_buttons[language_code] = button
	_refresh_language_buttons()
	I18n.changed().connect(_on_language_changed)


func _refresh_language_buttons() -> void:
	for language_code: String in _language_buttons:
		PixelMenuPanel.mark_tab(_language_buttons[language_code], I18n.language() == language_code)


## Idioma trocado: refaz o que a HUD montou em código (textos com valores, botões de escolha, cartas).
func _on_language_changed() -> void:
	_refresh_language_buttons()
	_refresh_social_buttons()
	_refresh_perf_buttons()
	_refresh_combat_feel_buttons()
	_refresh_effect_size_buttons()
	_refresh_consumable_cards()
	if _window_buttons.size() > 0:
		_refresh_window_buttons()
	if _leave_match_button != null and not _leave_match_armed:
		_leave_match_button.text = I18n.t("hud.leave_match")


## Medidor de desempenho ([INFRA-12]): linha pequena logo acima da moldura de baixo (ping, rede, FPS) e, na Configuração, "Medidor de
## desempenho" Mostrar/Ocultar (salvo só neste aparelho, [LocalSettings]).
func _build_perf_setting() -> void:
	_perf_overlay = PerfOverlay.new()
	# Logo acima da moldura de baixo (canto livre da tela); acompanha a margem dela em _apply_safe_margins.
	_perf_overlay.anchor_top = 1.0
	_perf_overlay.anchor_bottom = 1.0
	_perf_overlay.anchor_right = 1.0
	_perf_overlay.offset_left = _controls_frame.offset_left + 8.0
	_perf_overlay.offset_right = _controls_frame.offset_right
	_perf_overlay.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	$Root.add_child(_perf_overlay)
	_perf_overlay.visible = LocalSettings.show_perf()
	var buttons: HBoxContainer = _add_setting_row(SETTINGS_TAB_GAME, "settings.perf")
	for value: bool in [true, false]:
		var button: Button = PixelMenuPanel.make_button("")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_perf_option.bind(value))
		buttons.add_child(button)
		_perf_buttons[value] = button
	_refresh_perf_buttons()


func _on_perf_option(enabled: bool) -> void:
	LocalSettings.set_show_perf(enabled)
	_perf_overlay.visible = enabled
	_refresh_perf_buttons()


func _refresh_perf_buttons() -> void:
	for value: bool in _perf_buttons.keys():
		var selected: bool = _perf_overlay.visible == value
		var text: String = I18n.t("settings.show") if value else I18n.t("settings.hide")
		var button: Button = _perf_buttons[value]
		button.text = text
		PixelMenuPanel.mark_tab(button, selected)


## Sensação do combate ([JOGO-30]), salvo só neste aparelho ([LocalSettings]): "Tremor de tela" Normal/Fraco/Desligado
## e "Reduzir clarões" Sim/Não (o clarão de golpe vira uma tinta fraca). Acima do "Voltar".
func _build_combat_feel_settings() -> void:
	var shake_row: HBoxContainer = _add_setting_row(SETTINGS_TAB_VIDEO, "settings.shake")
	for level: float in LocalSettings.SHAKE_LEVELS:
		var button: Button = PixelMenuPanel.make_button("")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_shake_option.bind(level))
		shake_row.add_child(button)
		_shake_buttons[level] = button
	var flash_row: HBoxContainer = _add_setting_row(SETTINGS_TAB_VIDEO, "settings.reduce_flash")
	for value: bool in [true, false]:
		var button: Button = PixelMenuPanel.make_button("")
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_flash_option.bind(value))
		flash_row.add_child(button)
		_flash_buttons[value] = button
	var smith_row: HBoxContainer = _add_setting_row(SETTINGS_TAB_GAME, "settings.smith_animation")
	for value: bool in [true, false]:
		var smith_button: Button = PixelMenuPanel.make_button("")
		smith_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		smith_button.pressed.connect(_on_smith_animation_option.bind(value))
		smith_row.add_child(smith_button)
		_smith_anim_buttons[value] = smith_button
	if InputActions.is_desktop():
		var hold_row: HBoxContainer = _add_setting_row(SETTINGS_TAB_GAME, "settings.hold_ability")
		for value: bool in [false, true]:
			var hold_button: Button = PixelMenuPanel.make_button("")
			hold_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hold_button.pressed.connect(_on_hold_option.bind(value))
			hold_row.add_child(hold_button)
			_hold_buttons[value] = hold_button
	_refresh_combat_feel_buttons()
	var effect_row: HBoxContainer = _add_setting_row(SETTINGS_TAB_VIDEO, "settings.effect_size")
	for px: int in LocalSettings.EFFECT_SIZES:
		var size_button: Button = PixelMenuPanel.make_button("")
		size_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_button.pressed.connect(_on_effect_size_option.bind(px))
		effect_row.add_child(size_button)
		_effect_size_buttons[px] = size_button
	_refresh_effect_size_buttons()


## Configuração → Vídeo → "Efeitos na tela": tamanho do quadrado da [EffectBar] (pequeno/médio/grande).
func _on_effect_size_option(px: int) -> void:
	LocalSettings.set_effect_size(px)
	_effect_bar.set_square_size(px)
	_apply_safe_margins()
	_refresh_effect_size_buttons()


func _refresh_effect_size_buttons() -> void:
	var current: int = LocalSettings.effect_size()
	var keys: Array[String] = ["settings.size_small", "settings.size_medium", "settings.size_large"]
	for i: int in LocalSettings.EFFECT_SIZES.size():
		var px: int = LocalSettings.EFFECT_SIZES[i]
		var button: Button = _effect_size_buttons[px]
		button.text = I18n.t(keys[i])
		PixelMenuPanel.mark_tab(button, px == current)


## Linha da Configuração: título [param title] + linha de botões vazia (devolvida), no fim da aba [param tab]
## ([method _settings_rows]).
func _add_setting_row(tab: String, title: String) -> HBoxContainer:
	var rows: VBoxContainer = _settings_rows(tab)
	var title_label: Label = PixelMenuPanel.make_label(I18n.t(title))
	I18n.bind(title_label, title)
	rows.add_child(title_label)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	rows.add_child(buttons)
	return buttons


## Lista de opções da aba [param tab] da Configuração. Na primeira chamada monta, entre o título e o "Voltar", a
## linha de abas de pasta ([constant _SETTINGS_TABS], [PixelTabBar]) e embaixo dela a lista que rola com o dedo quando não cabe (título, abas
## e "Voltar" ficam sempre à vista; altura máxima [constant _SETTINGS_ROWS_HEIGHT]). Só a lista da aba escolhida aparece.
func _settings_rows(tab: String) -> VBoxContainer:
	if _settings_boxes.is_empty():
		var back: Button = %SettingsBackButton
		var column: VBoxContainer = back.get_parent() as VBoxContainer
		_settings_tab_bar = PixelTabBar.new()
		_settings_tab_bar.name = "SettingsTabs"
		_settings_tab_bar.tab_selected.connect(_select_settings_tab)
		column.add_child(_settings_tab_bar)
		column.move_child(_settings_tab_bar, back.get_index())
		var scroll: ScrollContainer = PixelMenuPanel.make_scroll()
		scroll.name = "OptionsScroll"
		scroll.custom_minimum_size = Vector2(0.0, _SETTINGS_ROWS_HEIGHT)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(scroll)
		column.move_child(scroll, back.get_index())
		var holder: VBoxContainer = VBoxContainer.new()
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(holder)
		for tab_name: String in _SETTINGS_TABS:
			_settings_tab_buttons[tab_name] = _settings_tab_bar.add_tab(tab_name, I18n.t("settings.tab.%s" % tab_name))
			I18n.bind(_settings_tab_buttons[tab_name], "settings.tab.%s" % tab_name)
			var box: VBoxContainer = VBoxContainer.new()
			box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_theme_constant_override("separation", 20)
			holder.add_child(box)
			_settings_boxes[tab_name] = box
	return _settings_boxes[tab]


## Depois de todas as opções criadas: esconde as abas vazias e abre a primeira.
func _finish_settings_tabs() -> void:
	for tab_name: String in _SETTINGS_TABS:
		_settings_tab_bar.set_tab_visible(tab_name, _settings_boxes[tab_name].get_child_count() > 0)
	_select_settings_tab(SETTINGS_TAB_VIDEO)


## Mostra só as opções da aba [param tab] da Configuração e acende o botão dela.
func _select_settings_tab(tab: String) -> void:
	for tab_name: String in _SETTINGS_TABS:
		_settings_boxes[tab_name].visible = tab_name == tab
	_settings_tab_bar.select(tab)
	var scroll: ScrollContainer = _settings_boxes[tab].get_parent().get_parent() as ScrollContainer
	scroll.scroll_vertical = 0


## Configuração → Áudio: um volume para cada barramento ([AudioBuses]): Geral, Música, Sons e Notificação, cada um
## 100% / 60% / 30% / Mudo, salvo só neste aparelho ([LocalSettings], [CLI-17]).
func _build_audio_settings() -> void:
	for bus_name: String in _AUDIO_ROWS:
		var row: HBoxContainer = _add_setting_row(SETTINGS_TAB_AUDIO, _AUDIO_ROWS[bus_name])
		var buttons: Dictionary[float, Button] = {}
		for level: float in LocalSettings.VOLUME_LEVELS:
			var button: Button = PixelMenuPanel.make_button(I18n.t("settings.mute") if level <= 0.0 else "%d%%" % roundi(level * 100.0))
			if level <= 0.0:
				I18n.bind(button, "settings.mute")
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.pressed.connect(func() -> void:
				LocalSettings.set_bus_volume(bus_name, level)
				_refresh_volume_buttons())
			row.add_child(button)
			buttons[level] = button
		_volume_buttons[bus_name] = buttons
	_refresh_volume_buttons()


func _refresh_volume_buttons() -> void:
	for bus_name: String in _volume_buttons:
		var current: float = LocalSettings.bus_volume(bus_name)
		var buttons: Dictionary[float, Button] = _volume_buttons[bus_name]
		for level: float in buttons:
			PixelMenuPanel.mark_tab(buttons[level], is_equal_approx(current, level))


func _on_shake_option(level: float) -> void:
	LocalSettings.set_shake_strength(level)
	_refresh_combat_feel_buttons()


func _on_flash_option(enabled: bool) -> void:
	LocalSettings.set_reduce_flash(enabled)
	_refresh_combat_feel_buttons()


## "Animação do ferreiro": Sim mostra a forja carregando; Não mostra só o resultado.
func _on_smith_animation_option(enabled: bool) -> void:
	LocalSettings.set_smith_animation(enabled)
	_refresh_combat_feel_buttons()


## "Segurar habilidade": Mostrar área (padrão) ou Repetir enquanto segura ([DesktopControls]).
func _on_hold_option(repeat: bool) -> void:
	LocalSettings.set_hold_repeat(repeat)
	_refresh_combat_feel_buttons()


func _refresh_combat_feel_buttons() -> void:
	var strength: float = LocalSettings.shake_strength()
	for level: float in _shake_buttons.keys():
		var button: Button = _shake_buttons[level]
		button.text = I18n.t("settings.shake_normal") if level >= 1.0 else (I18n.t("settings.shake_weak") if level > 0.0 else I18n.t("settings.off"))
		PixelMenuPanel.mark_tab(button, is_equal_approx(strength, level))
	var reduced: bool = LocalSettings.reduce_flash()
	for value: bool in _flash_buttons.keys():
		var flash_button: Button = _flash_buttons[value]
		flash_button.text = I18n.t("common.yes") if value else I18n.t("common.no")
		PixelMenuPanel.mark_tab(flash_button, reduced == value)
	var smith_on: bool = LocalSettings.smith_animation()
	for value: bool in _smith_anim_buttons.keys():
		var smith_button: Button = _smith_anim_buttons[value]
		smith_button.text = I18n.t("common.yes") if value else I18n.t("common.no")
		PixelMenuPanel.mark_tab(smith_button, smith_on == value)
	var hold_on: bool = LocalSettings.hold_repeat()
	for value: bool in _hold_buttons.keys():
		var hold_button: Button = _hold_buttons[value]
		hold_button.text = I18n.t("settings.hold_repeat") if value else I18n.t("settings.hold_show")
		PixelMenuPanel.mark_tab(hold_button, hold_on == value)


## Tocou em Sempre/Ocultar: manda a Configuração nova ao servidor (a tela muda quando ele confirmar).
func _on_social_option(key: String, value: String) -> void:
	if _social[key] == value:
		return
	var changed: Dictionary[String, String] = _social.duplicate()
	changed[key] = value
	social_settings_requested.emit(changed["friendRequests"], changed["groupInvites"], changed["guildInvites"], changed["profile"], changed["tradeRequests"])


## A Configuração social salva na conta mudou (auth_ok ou confirmação do servidor): acende a opção de cada linha.
func set_social_settings(friend_requests: String, group_invites: String, guild_invites: String, profile: String, trade_requests: String) -> void:
	_social["tradeRequests"] = trade_requests
	_social["friendRequests"] = friend_requests
	_social["groupInvites"] = group_invites
	_social["guildInvites"] = guild_invites
	_social["profile"] = profile
	_refresh_social_buttons()


func _refresh_social_buttons() -> void:
	for key: String in _social_buttons.keys():
		var parts: PackedStringArray = key.split("|")
		var selected: bool = _social.get(parts[0], "") == parts[1]
		var options: Dictionary = _SOCIAL_OPTIONS[parts[0]]
		var text: String = I18n.t(str(options[parts[1]]))
		var button: Button = _social_buttons[key]
		button.text = text
		PixelMenuPanel.mark_tab(button, selected)


## Altura do Menu: os botões da cena + "Amigos" + "Guilda" + "Ranking" + "Loja" + "Grupo" (só com grupo), centralizado.
func _refresh_menu_height() -> void:
	var extra_rows: int = (1 if _friends_button != null else 0) + (1 if _guild_button != null else 0) + (1 if _ranking_button != null else 0) + (1 if _premium_button != null else 0) + (1 if _colosseum_button != null else 0) + (1 if _group != null else 0)
	var height: float = _menu_base_height + extra_rows * (PixelMenuPanel.BUTTON_HEIGHT_PX + 20.0)
	_menu_panel.offset_top = -height / 2.0
	_menu_panel.offset_bottom = height / 2.0


## Resposta na janela de pedidos: vai para o grupo ou para a amizade, conforme o tipo.
func _on_request_answered(kind: String, from_id: String, accept: bool) -> void:
	if kind == RequestPanel.KIND_FRIEND:
		friend_answered.emit(from_id, accept)
	elif kind == RequestPanel.KIND_GUILD:
		guild_answered.emit(from_id, accept)
	elif kind == RequestPanel.KIND_TRADE:
		trade_answered.emit(from_id, accept)
	else:
		group_answered.emit(from_id, accept)


## Chegou um pedido de amizade: janela Aceitar/Recusar no alto da tela ([RequestPanel]).
func show_friend_request(from_id: String, from_name: String, expires_in: float) -> void:
	_invite_panel.add_request(RequestPanel.KIND_FRIEND, from_id, from_name, expires_in)


## Minha lista de amigos mudou ([SOC-04]): atualiza o painel; se as opções abertas eram de um amigo que deixou de ser,
## volta para a lista. As opções de Jogadores Próximos/Grupo leem [member _friends] ao abrir.
func set_friends(list: FriendList) -> void:
	_friends = list
	_friends_panel.show_friends(list)
	if _actions_panel.visible and _actions_origin == _friends_panel and not list.has(_actions_panel.player_id):
		_open_panel(_friends_panel)


## Tocou num amigo: Atributos e Convidar para o grupo só se ele está na minha zona (o servidor só responde a quem
## está nela); Remover amigo sempre.
func _on_friend_chosen(player_id: String, title: String) -> void:
	var options: Array[PlayerActionsPanel.Option] = []
	var here: bool = Network.instance != null and Network.instance.get_player(player_id) != null
	if here:
		options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_ATTRIBUTES, I18n.t("actions.attributes")))
		if _can_invite(player_id):
			options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_GROUP_INVITE, I18n.t("actions.group_invite")))
	options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_FRIEND_REMOVE, I18n.t("actions.friend_remove")))
	_actions_origin = _friends_panel
	_actions_panel.show_options(player_id, title, options)
	_open_panel(_actions_panel)


## "Solicitar amizade" nas opções (Jogadores Próximos e Grupo), ou nada se ele já é meu amigo.
func _friend_request_options(player_id: String) -> Array[PlayerActionsPanel.Option]:
	var options: Array[PlayerActionsPanel.Option] = []
	if not _friends.has(player_id):
		options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_FRIEND, I18n.t("actions.friend_request")))
	return options


## Meu grupo mudou ([param group] null = sem grupo; [param own_id] = meu id): mostra/esconde o botão "Grupo" do Menu,
## atualiza o painel e, se saí do grupo com o painel dele aberto, volta ao Menu. Entrar num grupo descarta os outros
## convites pendentes (aceitar seria recusado).
func set_group(group: GroupState, own_id: String) -> void:
	var joined: bool = _group == null and group != null
	_group = group
	_own_id = own_id
	if _horde_panel != null:
		_horde_panel.set_group(group, own_id)
	_group_button.visible = group != null
	_refresh_menu_height()
	_group_panel.show_group(group, own_id)
	if joined:
		_invite_panel.clear_kind(RequestPanel.KIND_GROUP)
	var from_group: bool = _actions_panel.visible and _actions_origin == _group_panel
	if group == null and (_group_panel.visible or from_group):
		_open_panel(_menu_panel)
	elif from_group and not group.has(_actions_panel.player_id):
		# O membro das opções abertas saiu do grupo: volta para a lista.
		_open_panel(_group_panel)


## Chegou um convite de grupo: janela Aceitar/Recusar no alto da tela ([RequestPanel]).
func show_group_invite(from_id: String, from_name: String, expires_in: float) -> void:
	_invite_panel.add_request(RequestPanel.KIND_GROUP, from_id, from_name, expires_in)


## true se posso convidar [param player_id]: sem grupo, ou sou o líder e ele não é do grupo (sem limite de membros desde o plan-6) ([SOC-03]).
func _can_invite(player_id: String) -> bool:
	if player_id == _own_id:
		return false
	if _group == null:
		return true
	return _group.leader_id == _own_id and not _group.has(player_id)


## Tocou num membro no painel do Grupo: Atributos, Solicitar amizade (se ainda não é amigo) e, se sou o líder,
## Expulsar.
func _on_group_member_chosen(player_id: String, title: String) -> void:
	var options: Array[PlayerActionsPanel.Option] = [
		PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_ATTRIBUTES, I18n.t("actions.attributes")),
	]
	options.append_array(_friend_request_options(player_id))
	if _group != null and _group.leader_id == _own_id:
		options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_GROUP_KICK, I18n.t("actions.group_kick")))
	_actions_origin = _group_panel
	_actions_panel.show_options(player_id, title, options)
	_open_panel(_actions_panel)


func _on_leave_group_pressed() -> void:
	group_leave_requested.emit()


## Tocou num jogador da lista: as opções sobre ele. "Convidar para o grupo" só aparece se posso convidar (sem grupo,
## ou líder com vaga) e ele não é do meu grupo ([SOC-03]); "Solicitar amizade" só se ainda não é amigo ([SOC-04]).
func _on_nearby_player_chosen(player_id: String, title: String) -> void:
	var options: Array[PlayerActionsPanel.Option] = [
		PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_ATTRIBUTES, I18n.t("actions.attributes")),
	]
	options.append_array(_friend_request_options(player_id))
	if _can_invite(player_id):
		options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_GROUP_INVITE, I18n.t("actions.group_invite")))
	if _can_guild_invite(player_id):
		options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_GUILD_INVITE, I18n.t("actions.guild_invite")))
	# Troca ([SOC-05]): só a até 10 m (o servidor confere de novo); longe aparece apagada com o motivo.
	if player_id != _own_id:
		options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_MESSAGE, I18n.t("actions.message")))
		var near: bool = _distance_to(player_id) <= Protocol.TRADE_RANGE
		options.append(PlayerActionsPanel.Option.new(PlayerActionsPanel.OPTION_TRADE, I18n.t("actions.trade"), near, "" if near else I18n.t("actions.come_closer")))
	_actions_origin = _nearby_panel
	_actions_panel.show_options(player_id, title, options)
	_open_panel(_actions_panel)


## Distância (m, no chão) entre mim e o jogador [param player_id] pelo último snapshot; INF se algum não está na vista.
func _distance_to(player_id: String) -> float:
	if Network.instance == null:
		return INF
	var me: PlayerState = Network.instance.get_player(Network.instance.player_id)
	var other: PlayerState = Network.instance.get_player(player_id)
	if me == null or other == null:
		return INF
	return Vector2(me.x - other.x, me.z - other.z).length()


func _on_player_option(option_id: String) -> void:
	var target: String = _actions_panel.player_id
	match option_id:
		PlayerActionsPanel.OPTION_ATTRIBUTES:
			_attributes_panel.show_loading(target, _actions_panel.player_title)
			_open_panel(_attributes_panel)
			inspect_requested.emit(target)
		PlayerActionsPanel.OPTION_GROUP_INVITE:
			# A resposta ("X aceitou/recusou") chega depois como aviso.
			# Continua nas opções da MESMA pessoa (voltar para a lista parecia perguntar "qual pessoa?").
			group_invite_requested.emit(target)
			show_toast(I18n.t("actions.invite_sent"))
		PlayerActionsPanel.OPTION_GROUP_KICK:
			group_kick_requested.emit(target)
			_open_panel(_group_panel)
		PlayerActionsPanel.OPTION_FRIEND:
			# A resposta ("X aceitou/recusou") chega depois como aviso.
			friend_request_requested.emit(target)
			show_toast(I18n.t("actions.friend_request_sent"))
		PlayerActionsPanel.OPTION_MESSAGE:
			# Privado do chat ([SOC-09]) com o nome dele já preenchido.
			var state: PlayerState = Network.instance.get_player(target)
			if state != null:
				open_chat()
				_chat_panel.start_private(state.name)
		PlayerActionsPanel.OPTION_TRADE:
			# Aceitou: a janela da troca abre sozinha (trade_state); recusou/expirou: aviso.
			trade_request_requested.emit(target)
			show_toast(I18n.t("actions.trade_request_sent"))
		PlayerActionsPanel.OPTION_GUILD_INVITE:
			guild_invite_requested.emit(target)
			show_toast(I18n.t("actions.guild_invite_sent"))
		PlayerActionsPanel.OPTION_GUILD_KICK:
			guild_kick_requested.emit(target)
			_open_panel(_guild_panel)
		PlayerActionsPanel.OPTION_GUILD_PROMOTE:
			guild_role_requested.emit(target, GuildState.ROLE_OFFICER)
			_open_panel(_guild_panel)
		PlayerActionsPanel.OPTION_GUILD_DEMOTE:
			guild_role_requested.emit(target, GuildState.ROLE_MEMBER)
			_open_panel(_guild_panel)
		PlayerActionsPanel.OPTION_FRIEND_REMOVE:
			# Volta à lista; ela se atualiza quando o servidor confirmar (e o aviso "X foi removido" aparece).
			friend_remove_requested.emit(target)
			_open_panel(_friends_panel)


## Botão voltar do Android ([CLI-08]): o Godot fecha o app nele por padrão. Dentro do jogo ele passa a fechar o que
## estiver aberto e, com nada aberto, pergunta "Sair do jogo?". Fora do jogo (login, escolha de personagem) volta o
## padrão (fecha o app), restaurado em [method _exit_tree]. Não mexe no project.godot (fica preso no APK, [INFRA-08]).
func _build_back_button() -> void:
	get_tree().quit_on_go_back = false
	_quit_panel = PixelMenuPanel.new()
	_quit_panel.name = "QuitPanel"
	_quit_panel.set_title_key("hud.quit_title")
	_quit_panel.close_pressed.connect(_open_panel.bind(null))
	_quit_panel.back_button.visible = false
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var yes: Button = PixelMenuPanel.make_button(I18n.t("common.yes"))
	var no: Button = PixelMenuPanel.make_button(I18n.t("common.no"))
	I18n.bind(yes, "common.yes")
	I18n.bind(no, "common.no")
	for button: Button in [yes, no]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	yes.pressed.connect(func() -> void: get_tree().quit())
	no.pressed.connect(_open_panel.bind(null))
	_quit_panel.body.add_child(row)
	$Root.add_child(_quit_panel)


func _exit_tree() -> void:
	get_tree().quit_on_go_back = true


# --- PC: mouse e teclado ([CLI-15]) ---

## Proporção da coluna da HUD no PC (a mesma do celular em pé, 9:16).
const DESKTOP_COLUMN_ASPECT: float = 9.0 / 16.0


## PC: tamanho das cartas de habilidade e de consumível na barra de baixo (px; no celular 104×140).
const DESKTOP_CARD_SIZE: Vector2 = Vector2(88.0, 118.0)
## PC: lado do botão de ataque e tamanho do Menu na barra (px; no celular 160 e 160×96).
const DESKTOP_ATTACK_SIDE: float = 118.0
const DESKTOP_MENU_SIZE: Vector2 = Vector2(150.0, 80.0)
## PC: fonte (px) do "Menu" na barra (no celular 28): menor e com o botão mais largo, para não encostar na borda.
const DESKTOP_MENU_FONT_PX: int = 24
## PC: largura (px) da moldura de vida/mana e da linha de XP no topo (no celular, a coluna inteira menos a margem).
const DESKTOP_VITALS_WIDTH: float = 540.0
## PC: espaço (px) entre os grupos da barra (cartas | ataque | consumíveis | Menu).
const DESKTOP_BAR_SEPARATION: int = 16
## PC: folga (px) que toda janela deixa em cima e embaixo (pedido do dono, 2026-12-08: o Menu encostava nas bordas).
const DESKTOP_PANEL_MARGIN: float = 56.0
## Celular: folga (px) em cima e embaixo do Inventário.
const TOUCH_INVENTORY_MARGIN: float = 32.0
## PC: largura máxima (px) do Inventário, que abre largo com boneco e mochila lado a lado ([InventoryView]).
const DESKTOP_WIDE_PANEL_MAX: float = 1500.0
## PC: largura máxima (px) da Loja premium (cartões em 2 colunas, [PremiumShopPanel]).
const DESKTOP_SHOP_MAX: float = 1100.0
## PC: folga (px) entre as duas colunas do Ferreiro largo (a da direita é a lista de itens, [BlacksmithPanel]).
const DESKTOP_PAIR_GAP: float = 24.0


## PC: menus numa coluna em pé no meio da tela (o mundo continua na tela toda, mostrando mais dos lados, [CLI-02]).
## Embaixo, **uma barra só, tudo lado a lado e menor** (pedido do dono): as 6 cartas, o ataque, os 2 consumíveis e o
## Menu, centrada e da largura do que tem dentro (passa da coluna); a barra pega o clique (clicar entre as cartas não
## ataca). Em cima, vida/mana e XP mais estreitas. Joystick escondido (WASD anda) e a tecla de cada carta no canto.
func _setup_desktop_layout() -> void:
	get_viewport().size_changed.connect(_apply_desktop_column)
	_apply_desktop_column()
	joystick.accepts_touch = false
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "DesktopBar"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", DESKTOP_BAR_SEPARATION)
	_card_row.get_parent().add_child(bar)
	# Cartas de habilidade só com a figura, sem o nome (pedido do dono). Consumíveis também ([method _refresh_consumable_cards]).
	for card: TouchActionButton in _cards:
		card.custom_minimum_size = DESKTOP_CARD_SIZE
		card.picture_only = true
	for card: TouchActionButton in _consumable_cards:
		card.custom_minimum_size = DESKTOP_CARD_SIZE
	attack_button.custom_minimum_size = Vector2.ONE * DESKTOP_ATTACK_SIDE
	_menu_button.custom_minimum_size = DESKTOP_MENU_SIZE
	_menu_button.font_size = DESKTOP_MENU_FONT_PX
	_consumable_row.add_theme_constant_override("separation", 6)
	for node: Control in [_card_row, attack_button, _consumable_row, _menu_button]:
		node.reparent(bar, false)
		node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	(%BottomRow as Control).visible = false
	# Moldura do tamanho da barra, centrada embaixo; altura = a do conteúdo (a margem de baixo vem de
	# _apply_safe_margins, que guarda estas posições).
	_controls_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_controls_frame.anchor_left = 0.5
	_controls_frame.anchor_right = 0.5
	_controls_frame.offset_left = 0.0
	_controls_frame.offset_right = 0.0
	_controls_frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_controls_frame.update_minimum_size()
	_controls_frame.offset_top = _controls_frame.offset_bottom - _controls_frame.get_combined_minimum_size().y
	for node: Control in [_vitals_frame, _xp_row]:
		node.anchor_left = 0.5
		node.anchor_right = 0.5
		node.offset_left = -DESKTOP_VITALS_WIDTH / 2.0
		node.offset_right = DESKTOP_VITALS_WIDTH / 2.0
	refresh_key_hints()


## Coluna de largura altura × 9/16 (ou a tela toda, se for mais estreita), centrada. O fundo escurecido dos menus
## continua cobrindo a tela inteira (clicar fora da janela fecha, como no celular).
func _apply_desktop_column() -> void:
	var root: Control = $Root
	var view: Vector2 = get_viewport().get_visible_rect().size
	var width: float = minf(view.x, view.y * DESKTOP_COLUMN_ASPECT)
	root.anchor_left = 0.5
	root.anchor_right = 0.5
	root.offset_left = -width / 2.0
	root.offset_right = width / 2.0
	var outside: float = (view.x - width) / 2.0
	_menu_dimmer.offset_left = -outside
	_menu_dimmer.offset_right = outside
	# Inventário: mais largo que a coluna (boneco e mochila lado a lado), até DESKTOP_WIDE_PANEL_MAX.
	var wide: float = maxf(width, minf(view.x - DESKTOP_PANEL_MARGIN * 2.0, DESKTOP_WIDE_PANEL_MAX))
	_inventory_panel.offset_left = -(wide - width) / 2.0
	_inventory_panel.offset_right = (wide - width) / 2.0
	# Armazém e Mercado: largos como o Inventário (duas colunas / listas em 2 colunas); a Loja premium (janela centrada)
	# abre mais larga, com os cartões em 2 colunas.
	for panel: PanelContainer in [_storage_panel, _market_panel]:
		if panel != null:
			panel.offset_left = -(wide - width) / 2.0
			panel.offset_right = (wide - width) / 2.0
	if _premium_panel != null:
		_premium_panel.fit_width(minf(wide, DESKTOP_SHOP_MAX) if InputActions.is_desktop() else 0.0)
	# Ferreiro: com espaço, largo (duas colunas) e a lista de itens à direita; senão, na coluna como no celular.
	if _blacksmith_panel != null:
		var side: bool = _smith_wide_fits()
		var smith_width: float = width * 2.0 + DESKTOP_PAIR_GAP if side else width
		_blacksmith_panel.offset_left = -(smith_width - width) / 2.0
		_blacksmith_panel.offset_right = (smith_width - width) / 2.0
		_blacksmith_panel.set_side_list(side)
	for panel: PanelContainer in _all_panels():
		if panel != null and panel.visible:
			_fit_desktop_panel(panel)


## PC: a janela [param panel] deixa [constant DESKTOP_PANEL_MARGIN] px livres em cima e embaixo. Janela de tela
## inteira (Inventário, ficha do item...) encolhe nas bordas; janela centrada (Menu, Configuração...) mais alta que o
## espaço é reduzida por escala, inteira e no meio (a animação de abrir termina nessa escala, [UiFx]). No celular, nada.
func _fit_desktop_panel(panel: PanelContainer) -> void:
	if not InputActions.is_desktop():
		# Celular: o Inventário (sem o "Voltar", só o X) não encosta na borda de cima nem na de baixo da tela.
		if panel == _inventory_panel:
			panel.offset_top = TOUCH_INVENTORY_MARGIN
			panel.offset_bottom = -TOUCH_INVENTORY_MARGIN
		return
	if is_zero_approx(panel.anchor_top) and is_equal_approx(panel.anchor_bottom, 1.0):
		panel.offset_top = DESKTOP_PANEL_MARGIN
		panel.offset_bottom = -DESKTOP_PANEL_MARGIN
		return
	# Na 1ª abertura a medida ainda é a de quando estava escondida (Amigos: 2731 px em vez de 980) e a janela abria
	# minúscula (2026-12-08): remede quando ela se arruma (sinal resized) e corrige a escala.
	if not panel.resized.is_connected(_on_desktop_panel_resized):
		panel.resized.connect(_on_desktop_panel_resized.bind(panel))
	panel.set_meta(UiFx.REST_SCALE_META, Vector2.ONE * _desktop_panel_factor(panel))
	# Centro pela proporção: a janela que muda de tamanho depois (lista que chega do servidor) continua no meio.
	panel.pivot_offset = Vector2.ZERO
	panel.pivot_offset_ratio = Vector2(0.5, 0.5)
	panel.scale = panel.get_meta(UiFx.REST_SCALE_META)


## PC: escala (até 1) para a janela centrada [param panel] caber na altura da tela menos as folgas.
func _desktop_panel_factor(panel: PanelContainer) -> float:
	var room: float = get_viewport().get_visible_rect().size.y - DESKTOP_PANEL_MARGIN * 2.0
	var height: float = panel.size.y
	return minf(1.0, room / height) if height > 0.0 else 1.0


## PC: a janela aberta mudou de tamanho (arrumou o conteúdo, lista nova): se a escala certa mudou, aplica na hora.
func _on_desktop_panel_resized(panel: PanelContainer) -> void:
	if not panel.visible:
		return
	var factor: Vector2 = Vector2.ONE * _desktop_panel_factor(panel)
	if not factor.is_equal_approx(panel.get_meta(UiFx.REST_SCALE_META, Vector2.ONE)):
		panel.set_meta(UiFx.REST_SCALE_META, factor)
		UiFx.settle(panel)


## Escreve no canto de cada carta a tecla dela ([KeyBindings]); no celular, nada.
func refresh_key_hints() -> void:
	if not InputActions.is_desktop():
		return
	for i: int in range(_cards.size()):
		_cards[i].key_hint = KeyBindings.key_label(KeyBindings.CARDS[i])
	for i: int in range(_consumable_cards.size()):
		_consumable_cards[i].key_hint = KeyBindings.key_label(KeyBindings.CONSUMABLES[i])
	_menu_button.key_hint = "Esc"


## Esc no PC: morto, nada; janela aberta, fecha (como o voltar do Android); nada aberto, abre o Menu.
func desktop_back() -> void:
	if _death_screen != null and _death_screen.visible:
		return
	if is_any_panel_open():
		_open_panel(null)
	else:
		_open_panel(_menu_panel)


## Atalho de janela no PC ([KeyBindings.SHORTCUTS]): abre a janela (como o botão dela no Menu); já aberta, fecha.
func toggle_shortcut(action: StringName) -> void:
	var targets: Dictionary[StringName, Array] = {
		KeyBindings.OPEN_INVENTORY: [_inventory_panel, %InventoryButton],
		KeyBindings.OPEN_MAP: [_map_panel, %MapButton],
		KeyBindings.OPEN_PLAYERS: [_nearby_panel, %PlayersButton],
		KeyBindings.OPEN_FRIENDS: [_friends_panel, _friends_button],
		KeyBindings.OPEN_GUILD: [_guild_panel, _guild_button],
	}
	if not targets.has(action) or (_death_screen != null and _death_screen.visible):
		return
	var panel: PanelContainer = targets[action][0]
	var button: Button = targets[action][1]
	if panel.visible:
		_open_panel(null)
	else:
		button.pressed.emit()


## Tecla B no PC ([MUN-08]): começa o ritual de voltar ao lobby (morto, nada).
func press_recall() -> void:
	if _death_screen != null and _death_screen.visible:
		return
	recall_requested.emit()


## Tecla do consumível [param card] no PC: igual a tocar na carta (vazia avisa; no Coliseu, nada).
func press_consumable(card: int) -> void:
	if card >= 0 and card < _consumable_cards.size() and _consumable_cards[card].enabled:
		_on_consumable_tapped(card)


## Configuração no PC: "Tela" (tela cheia / janela / sem borda, [WindowSettings]) e o botão "Teclas" ([KeyBindingsPanel]).
func _build_desktop_settings() -> void:
	_key_bindings_panel = KeyBindingsPanel.new()
	$Root.add_child(_key_bindings_panel)
	_key_bindings_panel.close_pressed.connect(_open_panel.bind(null))
	_key_bindings_panel.back_pressed.connect(_open_panel.bind(_settings_panel))
	_key_bindings_panel.bindings_changed.connect(refresh_key_hints)
	if not InputActions.is_desktop():
		return
	var window_row: HBoxContainer = _add_setting_row(SETTINGS_TAB_VIDEO, "settings.window")
	for mode: int in [WindowSettings.Mode.FULLSCREEN, WindowSettings.Mode.WINDOWED, WindowSettings.Mode.BORDERLESS]:
		var button: Button = PixelMenuPanel.make_button(WindowSettings.title(mode as WindowSettings.Mode))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			WindowSettings.choose(mode as WindowSettings.Mode)
			_refresh_window_buttons())
		window_row.add_child(button)
		_window_buttons[mode] = button
	_refresh_window_buttons()
	var keys_row: HBoxContainer = _add_setting_row(SETTINGS_TAB_CONTROLS, "settings.keys")
	var keys_button: Button = PixelMenuPanel.make_button(I18n.t("settings.change_keys"))
	keys_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keys_button.pressed.connect(_open_panel.bind(_key_bindings_panel))
	keys_row.add_child(keys_button)


func _refresh_window_buttons() -> void:
	var current: int = WindowSettings.current()
	for mode: int in _window_buttons:
		PixelMenuPanel.mark_tab(_window_buttons[mode], mode == current)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back()


## Voltar (Android): morto, nada (a tela de morte decide); janela aberta (inclui chat e "Sair do jogo?"), fecha;
## nada aberto, pergunta "Sair do jogo?". Público para o teste ([CLI-12]).
func handle_back() -> void:
	if _death_screen != null and _death_screen.visible:
		return
	for panel: PanelContainer in _all_panels():
		if panel != null and panel.visible:
			_open_panel(null)
			return
	_open_panel(_quit_panel)


## true se alguma janela do menu está aberta.
func is_any_panel_open() -> bool:
	for panel: PanelContainer in _all_panels():
		if panel != null and panel.visible:
			return true
	return false


## Todos os painéis do menu (um aberto por vez). Os que só existem numa plataforma (Tickets só no celular, [SOC-10])
## entram só quando existem.
func _all_panels() -> Array[PanelContainer]:
	var panels: Array[PanelContainer] = [_quit_panel, _menu_panel, _inventory_panel, _settings_panel, _item_detail, _map_panel, _nearby_panel, _actions_panel, _attributes_panel, _group_panel, _friends_panel, _guild_panel, _ranking_panel, _premium_panel, _rename_panel, _colosseum_panel, _colosseum_result_panel, _events_panel, _horde_panel, _horde_result_panel, _blacksmith_panel, _storage_panel, _market_panel, _chat_panel, _chest_panel, _trade_panel, _alchemy_panel, _key_bindings_panel]
	if _tickets_panel != null:
		panels.append(_tickets_panel)
	return panels


## Abre [param panel] e fecha os outros; null fecha tudo. Com menu aberto, os controles do jogo param.
## PC: cabe o Ferreiro largo, com a lista de itens ao lado? (a janela tem que ter duas colunas + o espaço).
func _smith_wide_fits() -> bool:
	if not InputActions.is_desktop():
		return false
	var view: Vector2 = get_viewport().get_visible_rect().size
	var width: float = minf(view.x, view.y * DESKTOP_COLUMN_ASPECT)
	return view.x - DESKTOP_PANEL_MARGIN * 2.0 >= width * 2.0 + DESKTOP_PAIR_GAP


func _open_panel(panel: PanelContainer) -> void:
	# "Em combate" ([JOGO-33]): não abre inventário/serviços/portal. Quem já está numa dessas telas (abriu antes do
	# combate) ainda navega entre elas (ex.: ficha do item → Voltar); as ações em si o servidor recusa.
	if _combat_seconds > 0 and panel != null and not panel.visible:
		var blocked: Array[PanelContainer] = _combat_blocked_panels()
		if blocked.has(panel) and not blocked.any(func(open: PanelContainer) -> bool: return open.visible):
			show_toast(I18n.t("hud.in_combat_blocked"))
			return
	# Fechar a janela de uma troca em andamento (X, Cancelar, tocar fora, morrer) cancela a troca ([SOC-05]).
	if _trade_panel != null and _trade_panel.visible and panel != _trade_panel and _trade_panel.is_active():
		_trade_panel.clear()
		trade_cancel_requested.emit()
	var was_playing: bool = not _menu_dimmer.visible
	for candidate: PanelContainer in _all_panels():
		var shown: bool = candidate == panel
		var opening: bool = shown and not candidate.visible
		candidate.visible = shown
		if shown:
			_fit_desktop_panel(candidate)
		# Entrada curta (cresce e aparece, [CLI-07]); só ao abrir, não quando o mesmo painel é "reaberto" para atualizar.
		if opening:
			UiFx.pop_in(candidate)
			SoundPlayer.play("ui_open")
	if InputActions.is_desktop():
		_apply_desktop_column()
	var playing: bool = panel == null
	_menu_dimmer.visible = not playing
	if was_playing and not playing:
		UiFx.fade_in(_menu_dimmer)
	elif not was_playing and playing:
		SoundPlayer.play("ui_close")
	joystick.set_process_input(playing)
	attack_button.enabled = playing
	_menu_button.enabled = playing
	for card: TouchActionButton in _cards:
		card.enabled = playing and not card.text.is_empty()
	for card: TouchActionButton in _consumable_cards:
		card.enabled = playing and not _arena_mode
	# Solta o joystick se estava sendo usado quando o menu abriu.
	if not playing:
		joystick.release()


## Toque fora dos painéis (no fundo escurecido) fecha o menu. Só no apertar: o soltar do toque que abriu o
## menu não pode fechá-lo de novo.
func _on_dimmer_input(event: InputEvent) -> void:
	var pressed: bool = false
	if event is InputEventMouseButton:
		pressed = (event as InputEventMouseButton).pressed
	elif event is InputEventScreenTouch:
		pressed = (event as InputEventScreenTouch).pressed
	if pressed:
		_menu_dimmer.accept_event()
		_open_panel(null)


func _on_logout_pressed() -> void:
	_logout_button.disabled = true
	logout_requested.emit()


## Barra + texto "atual / máximo". Chamado a cada snapshot (20/s): só mexe no que mudou (trocar o texto refaz o
## layout do rótulo; [CLI-08]).
func _set_bar(bar: ProgressBar, label: Label, current: float, maximum: float) -> void:
	var max_value: float = maxf(1.0, maximum)
	var value: float = clampf(current, 0.0, maximum)
	if bar.max_value != max_value:
		bar.max_value = max_value
	if bar.value != value:
		bar.value = value
	var text: String = "%d / %d" % [roundi(current), roundi(maximum)]
	if label.text != text:
		label.text = text


## Cores da linha de XP (cinza/ciano, cantos retos) e do quadrado do nível (preto, número ciano).
func _style_experience() -> void:
	_set_bar_color(_xp_bar, XP_FILL_COLOR)
	var back: StyleBoxFlat = StyleBoxFlat.new()
	back.bg_color = XP_BACK_COLOR
	_xp_bar.add_theme_stylebox_override("background", back)
	var box: StyleBoxFlat = StyleBoxFlat.new()
	box.bg_color = LEVEL_BOX_COLOR
	box.set_content_margin_all(2.0)
	_level_box.add_theme_stylebox_override("panel", box)
	_level_label.add_theme_color_override("font_color", XP_FILL_COLOR)


func _set_bar_color(bar: ProgressBar, color: Color) -> void:
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = color
	# Cantos retos: combina com a moldura pixel art.
	bar.add_theme_stylebox_override("fill", fill)




## Desenvolvimento ([DevScreenshot] `--dev-open=`): abre a janela [param panel_name] (menu, inventario, config,
## teclas, mapa, amigos, proximos, ferreiro, tickets, tickets-novo, tickets-todos — os três últimos só no celular ou com `--touch`) para conferir num print sem clicar.
func dev_open(panel_name: String) -> void:
	var panels: Dictionary[String, PanelContainer] = {
		"menu": _menu_panel, "inventario": _inventory_panel, "config": _settings_panel,
		"teclas": _key_bindings_panel, "mapa": _map_panel, "amigos": _friends_panel, "proximos": _nearby_panel,
		"ferreiro": _blacksmith_panel,
	}
	if _tickets_panel != null:
		panels["tickets"] = _tickets_panel
		panels["tickets-novo"] = _tickets_panel
		panels["tickets-todos"] = _tickets_panel
	if panels.has(panel_name):
		_open_panel(panels[panel_name])
	if panel_name == "tickets-novo" and _tickets_panel != null:
		_tickets_panel.open_form()
	if panel_name == "tickets-todos" and _tickets_panel != null:
		_tickets_panel.open_staff()
