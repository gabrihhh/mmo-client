class_name Protocol
extends RefCounted
## Contrato de rede cliente ↔ servidor (constantes e leitura tipada do JSON).
##
## Transporte: WebSocket, um objeto JSON por mensagem de texto: { "type": String, "data": Dictionary }.
## Posições em metros, rotações em radianos.
## Fluxo: conectar → register/login/resume → auth_ok → join → welcome → input/snapshot.
##
## ATENÇÃO: espelho de mmo-server/src/net/protocol.ts (e das regras de conta em
## mmo-server/src/accounts/credentials.ts). Mudou lá → mude aqui e atualize mmo-docs [INFRA-04], [INFRA-07].

## Versão do protocolo enviada ao autenticar. Precisa ser igual a PROTOCOL_VERSION do servidor.
## v17: [constant MSG_GROUP_POSITIONS] (membros do grupo longe, para o mapa, [SOC-03]).
## v18: [code]tauntSeconds[/code] no AbilityView do inventário (Desafio do cavaleiro provoca os monstros, [JOGO-14]).
## v19: [constant MSG_BAG_MOVE], [code]index[/code] no [constant MSG_UNEQUIP] (arrastar no Inventário, [CLI-10]) e
## [code]gold[/code] no [code]me[/code] do snapshot (moedas, [JOGO-15]).
## v20: ferreiro ([JOGO-16]): [constant MSG_UPGRADE] / [constant MSG_UPGRADE_RESULT], nível e atributos no ItemView,
## [code]service[/code] no NpcSnapshot e [code]crit[/code] no evento de dano.
## v21: [code]levels[/code] (nível de melhoria das peças) no PlayerInfo e no evento [code]look[/code]: brilho ([JOGO-17]).
## v22: snapshot por diferença ([INFRA-11]): cada entrada traz só os campos que mudaram, [code]gone[/code] lista
## quem saiu da vista, [code]me[/code] parcial; posição em cm; eventos só de perto; limite da multidão.
## v23: baús dos acampamentos ([JOGO-19]): [code]chests[/code] no welcome, evento [code]chest[/code],
## [constant MSG_CHEST_OPEN] / [constant MSG_CHEST_TAKE] / [constant MSG_CHEST_LOOT].
## v24: fusão no ferreiro ([JOGO-20]): [constant MSG_FUSE] / [constant MSG_FUSE_RESULT], xp/xpNext/fusionXp no item.
## v25: tela de morte ([JOGO-21]): [constant MSG_DEATH_REPORT] e [constant MSG_RESPAWN].
## v26: PvP ([JOGO-22]): [code]levelsLost[/code] no [constant MSG_DEATH_REPORT].
## v27: recuperar senha ([INFRA-13]): [constant MSG_PASSWORD_RESET_REQUEST]/[constant MSG_PASSWORD_RESET_CONFIRM].
## v28: acampamentos ([JOGO-19]): [code]resetIn[/code] (segundos até o acampamento voltar) no baú do welcome e no
## evento [code]chest[/code], que também vem quando o relógio começa/muda/para (mapa, [CLI-11]).
## v29: perfil ([SOC-08]): [code]profile[/code] ([constant PROFILE_PUBLIC]/[constant PROFILE_FRIENDS]/
## [constant PROFILE_NOBODY]) na Configuração social; [constant MSG_ATTRIBUTES] traz [code]stats[/code] ou, perfil
## fechado, só [code]hidden: true[/code].
## v30: guilda ([SOC-06]): [constant MSG_GUILD_CREATE] etc. → [constant MSG_GUILD] / [constant MSG_GUILD_INVITED] /
## [constant MSG_GUILD_NOTICE]; [constant MSG_PLAYER_GUILD]; guildId/guildTag no PlayerInfo; guildInvites na
## Configuração social.
## v31: rankings ([SOC-07]): [constant MSG_RANKING_REQUEST] → [constant MSG_RANKING].
## v32: Procurar guilda e solicitações ([SOC-06]): [constant MSG_GUILD_LIST], [constant MSG_GUILD_INFO],
## [constant MSG_GUILD_REQUEST], [constant MSG_GUILD_REQUEST_ANSWER], [constant MSG_GUILD_DESCRIPTION].
## v33: busca no Procurar guilda: [constant MSG_GUILD_LIST] com { query } (nome ou tag; acha também as cheias).
## v34: troca entre jogadores ([SOC-05]): [constant MSG_TRADE_REQUEST] / [constant MSG_TRADE_ANSWER] /
## [constant MSG_TRADE_OFFER] / [constant MSG_TRADE_CONFIRM] / [constant MSG_TRADE_CANCEL] → [constant MSG_TRADE_REQUESTED]
## / [constant MSG_TRADE_STATE] / [constant MSG_TRADE_DONE] / [constant MSG_TRADE_NOTICE]; tradeRequests na
## Configuração social.
## v35: [constant MSG_ITEM_DESTROY] (botão Destruir da ficha do item, [JOGO-24]).
## v36: Loja do Ferreiro ([JOGO-23]): [constant MSG_SHOP_OPEN] / [constant MSG_SHOP_BUY] / [constant MSG_SHOP_SELL] →
## [constant MSG_SHOP] / [constant MSG_SHOP_RESULT]; sellPrice no item.
## v37: Armazém ([JOGO-26]): [constant MSG_STORAGE_PUT] / [constant MSG_STORAGE_TAKE] / [constant MSG_STORAGE_BUY_TAB]
## → inventory com storage/storageCapacity/storageTabCost; NPC com service "storage".
## v38: chat ([SOC-09]): [constant MSG_CHAT_SEND] → [constant MSG_CHAT] / [constant MSG_CHAT_REFUSED].
## v39: Mercado ([JOGO-25]): market_list/market_mine/market_sell/market_buy/market_cancel → market_page/
## market_mine_list/market_result/market_sold; NPC com service "market".
## v40: Loja premium ([JOGO-27]): premium_open/premium_buy/premium_pack/premium_history → premium/premium_result/
## premium_history_list; [code]guaranteed[/code] no [constant MSG_UPGRADE]; [code]protected[/code] no
## [constant MSG_DEATH_REPORT].
## v41: Coliseu ([JOGO-28]): colosseum_open/queue/leave/accept/decline/point/leave_match → colosseum_info/found/
## accept_status/cancelled/state/result; [code]kind[/code]/[code]arena[/code] no welcome; categorias colosseum_* no
## ranking; erros in_colosseum e colosseum_*; [code]pieces[/code] (minhas peças de arena) no colosseum_state.
## v57: Coliseu com o corpo de verdade ([JOGO-28]): colosseum_queue só com o modo; some colosseum_point, o erro
## colosseum_no_choices e [code]choicesLeft[/code]/[code]pieces[/code] do colosseum_state; entra colosseum_ready e a fase
## [code]loading[/code] (30 s; passou, partida cancelada) antes da contagem [code]prep[/code] (3-2-1).
## v42: [code]weapon[/code] no [constant MSG_CHOOSE_BODY] (arma inicial, chega vestida, [CLI-09]).
## v43: ataque simples livre ([JOGO-05]): sai a mensagem attack (alvo fixo) e o [code]target[/code] do me; o golpe vai
## como [constant MSG_CAST] com o id do ataque da arma e uma direção; [code]arc[/code]/[code]maxTargets[/code] na
## habilidade e [code]arc[/code]/[code]instant[/code] no cast_start.
## v44: lobby e mapas ([MUN-06]): [constant MSG_TELEPORT]; [code]teleports[/code] no welcome (destinos do portal);
## [code]wallRadius[/code] no [code]sim[/code] (muro redondo do lobby); NPC com [code]service: "portal"[/code].
## v45: "Em combate" ([JOGO-33]): [code]combat[/code] no [code]me[/code] (segundos que faltam, 0 = fora) e o erro
## [constant ERR_IN_COMBAT].
## v46: estações novas do lobby ([CRIA-09]): NPC com [code]service: "alchemy"[/code] (bancada de alquimia) e
## [code]"premium"[/code] (Loja premium).
## v47: itens empilháveis ([JOGO-34]): [code]kind[/code]/[code]count[/code]/[code]maxStack[/code] no item
## ([code]slot[/code] null em material/poção); [constant MSG_BAG_SPLIT]; erros [code]not_sellable[/code] e
## [code]invalid_amount[/code].
## v48: alquimia ([JOGO-34]): [constant MSG_GATHER_START] → [constant MSG_GATHER]; [constant MSG_CRAFT] →
## [constant MSG_CRAFT_RESULT]; [constant MSG_CONSUMABLE_SET]/[constant MSG_CONSUMABLE_USE] →
## [constant MSG_CONSUMABLE_USED]; [code]gatherNodes[/code]/[code]gatherHidden[/code]/[code]recipes[/code] no welcome;
## [code]consumables[/code] no inventory.
## v49: tickets ([SOC-10]): [constant MSG_TICKET_CREATE]/[constant MSG_TICKET_LIST]/[constant MSG_TICKET_STAFF_LIST]/
## [constant MSG_TICKET_PROGRESS]/[constant MSG_TICKET_CLOSE] → [constant MSG_TICKET_LIST]/
## [constant MSG_TICKET_STAFF_LIST]/[constant MSG_TICKET_RESULT]/[constant MSG_TICKET_ANSWERED]; [code]staff[/code] no
## auth_ok.
## v50: [constant MSG_CHEST_TAKE_ALL] ("Pegar tudo" do baú, [JOGO-19]).
## v51: mundo em grade 3x3 ([MUN-07]): sai o portal (teleport, teleports, service "portal", teleport_denied); entram
## [code]exits[/code] no welcome (arcos e portões: passar andando, [ZoneExit]), o erro [constant ERR_EXIT_BLOCKED],
## NPC com [code]service: "colosseum"[/code] (estande do Coliseu) e [constant MSG_GATHER_NODES] (sai o
## [code]gatherHidden[/code] do welcome).
## v57: Coliseu com o corpo de verdade (colosseum_ready, fase loading; ver as notas acima e mmo-server/src/net/protocol.ts).
## v52: corpos de monstro novos no body do NPC (BODY_PEASANT_ZOMBIE ... BODY_ROYAL_GUARD, um por mapa, [JOGO-35]).
## v53: remake da Loja premium ([JOGO-27], [JOGO-37], [JOGO-38]): Vitrine, preço com desconto, cosméticos, Guarda-roupa,
## +10 mochila e trocar o nome no [constant MSG_PREMIUM]; [constant MSG_PREMIUM_BUY] exige expectedPrice
## ([constant MSG_PREMIUM_PRICE_CHANGED]); [constant MSG_WARDROBE_SET], [constant MSG_PREMIUM_RENAME],
## [constant MSG_RENAME_RESULT]; [code]cosmetics[/code] no PlayerInfo e no evento look; previousNames no ticket da equipe.
## v54: idiomas ([CLI-16], [INFRA-15]): error e avisos com key + params ([ServerText]); pacotes com prices por moeda;
## itemId/count nos avisos do Mercado; id no histórico da Loja; kind no NPC; killerKind na tela de morte.
## v59: tutorial da primeira entrada ([JOGO-40]): [constant MSG_TUTORIAL] (servidor: passo atual) e [constant MSG_TUTORIAL_ACK] (cliente).
## v60: castelos das guildas ([JOGO-29]): [constant MSG_CASTLE_CAPTURE], [constant MSG_CASTLE_CAPTURE_CANCEL],
## [constant MSG_CASTLE_TAKE_BAG], [constant MSG_BAG_PICKUP], [constant MSG_BAG_PICKUP_CANCEL] (cliente);
## [constant MSG_CASTLE_STATE], [constant MSG_BAG_STATE], [constant MSG_BAG_NOTICE] (servidor); [code]boxes[/code] no
## [code]sim.walls[/code] do welcome; erros [constant ERR_CASTLE_NO_GUILD] etc.
## v61: [code]nextPayoutIn[/code] no [constant MSG_CASTLE_STATE] (segundos até a próxima bolsa de 3 h do castelo; null = parado).
## v63: ajuda dos comandos do admin ([JOGO-43]): [constant MSG_ADMIN_HINT] nos dois sentidos ([code]text[/code] → partes, exemplo e
## sugestões); [code]admin[/code] no auth_ok.
## v62: Modo Horda ([JOGO-42]): horde_open/queue/leave/accept/decline/ready/vote/bag_open → horde_info/found/accept_status/
## cancelled/state/result/bag_result; [code]kind[/code] "horde" com [code]horde: { radius }[/code] no welcome; item
## [code]kind[/code] "bag" (Sacola de horda +N); categoria [code]horde[/code] no ranking; erros in_horde e horde_*; o grupo
## não tem mais limite de membros.
const VERSION: int = 63

# --- Cliente → servidor ---
## Cria conta. data: { version, client, username, email, password }. As três mensagens de autenticação levam
## [code]client: { platform, pack }[/code] = o pacote do jogo em uso ([PackInfo]; pack 0 = dev), v16, [INFRA-08].
const MSG_REGISTER: String = "register"
## Entra com username OU e-mail + senha. data: { version, login, password }.
const MSG_LOGIN: String = "login"
## Entra com o token de sessão salvo no aparelho. data: { version, sessionToken }.
const MSG_RESUME: String = "resume"
## Encerra a sessão deste aparelho e fecha a conexão. data: {}.
const MSG_LOGOUT: String = "logout"
## Esqueci a senha ([INFRA-13]): manda um código para o e-mail da conta. data: { version, client, login (username ou
## e-mail) }. Resposta: sempre [constant MSG_PASSWORD_RESET_SENT] (não diz se a conta existe).
## ATENÇÃO: ClientMessageType.PasswordResetRequest em mmo-server/src/net/protocol.ts.
const MSG_PASSWORD_RESET_REQUEST: String = "password_reset_request"
## Troca a senha com o código do e-mail. data: { version, client, login, code, password }. Resposta:
## [constant MSG_PASSWORD_RESET_DONE] ou erro [code]invalid_reset_code[/code] / [code]invalid_password[/code].
const MSG_PASSWORD_RESET_CONFIRM: String = "password_reset_confirm"
## Sinal de vida do celular parado ([INFRA-12]): vazio, a cada ~100 ms sem outros envios, para o Wi-Fi do Android não
## entrar em economia de energia. ATENÇÃO: ClientMessageType.KeepAlive em mmo-server/src/net/protocol.ts.
const MSG_KEEP_ALIVE: String = "ka"
## Pede para entrar numa zona (depois de autenticar). data: { zone: String }.
const MSG_JOIN: String = "join"
## Escolhe o corpo do personagem, uma vez só (primeira entrada). data: { body: [constant BODY_MALE] |
## [constant BODY_FEMALE], weapon: itemId da arma inicial (v42; uma das STARTER_WEAPONS do servidor; vem vestida) }. Resposta: [constant MSG_BODY_CHOSEN]. Ver mmo-docs [INFRA-07].
const MSG_CHOOSE_BODY: String = "choose_body"
## Corpos de personagem. ATENÇÃO: espelho de BODY_TYPES em mmo-server/src/net/protocol.ts.
const BODY_MALE: String = "male"
const BODY_FEMALE: String = "female"
## Corpos de monstro (só NPC; nenhum jogador escolhe): o zumbi ([JOGO-13]) e um por mapa da grade ([JOGO-35], v52).
## ATENÇÃO: MONSTER_BODY_TYPES em mmo-server/src/net/protocol.ts.
const BODY_ZOMBIE: String = "zombie"
## Zumbi camponês (Campina dos Novatos).
const BODY_PEASANT_ZOMBIE: String = "peasant_zombie"
## Esqueleto (Bosque dos Gemidos).
const BODY_SKELETON: String = "skeleton"
## Fantasma (Vala dos Esquecidos).
const BODY_GHOST: String = "ghost"
## Zumbi do pântano (Charco Podre).
const BODY_SWAMP_ZOMBIE: String = "swamp_zombie"
## Golem de pedra (Ruínas Caídas).
const BODY_STONE_GOLEM: String = "stone_golem"
## Coveiro morto-vivo (Cemitério Antigo).
const BODY_GRAVEDIGGER: String = "gravedigger"
## Cavaleiro sangrento (Forte Sangrento).
const BODY_BLOOD_KNIGHT: String = "blood_knight"
## Guarda real zumbi (Trono do Rei Zumbi).
const BODY_ROYAL_GUARD: String = "royal_guard"
## Intenção de movimento de UM tick (o servidor simula; o cliente não manda posição).
## data: { seq: int crescente, x, z: direção no mundo, comprimento até 1 }. Ver mmo-docs [INFRA-09].
const MSG_INPUT: String = "input"
## Veste um item da mochila (o do slot volta para a mochila). data: { uid }. Ver mmo-docs [JOGO-04].
const MSG_EQUIP: String = "equip"
## Tira o item do slot para a mochila. data: { slot: "hand" | "head" | "chest" | "feet", index?: vaga da mochila onde
## foi solto (sem = no fim) }.
const MSG_UNEQUIP: String = "unequip"
## Arrasta um item na mochila: [code]from[/code] e [code]to[/code] são **vagas** da grade (0 = primeira): vaga livre =
## o item fica lá; ocupada = trocam de lugar. data: { from: int, to: int }. Ver mmo-docs [JOGO-04], [CLI-10].
const MSG_BAG_MOVE: String = "bag_move"
## "Organizar": junta pilhas iguais, ordena e tira os buracos da mochila. Sem dados. v56, [CLI-10].
const MSG_BAG_SORT: String = "bag_sort"
## Divide uma pilha da mochila: { uid, amount } tira [code]amount[/code] unidades para uma vaga nova ([JOGO-34]).
## Responde com o [code]inventory[/code] novo.
const MSG_BAG_SPLIT: String = "bag_split"
## Destrói um item para sempre: { uid } ([JOGO-24]). Responde com o [code]inventory[/code] novo.
const MSG_ITEM_DESTROY: String = "item_destroy"
## Começa a coletar um ponto do mapa ([JOGO-34]): { nodeId }. Resposta: [constant MSG_GATHER].
const MSG_GATHER_START: String = "gather_start"
## Faz uma receita na Fornalha ou na Bancada: { recipe, times }. Resposta: inventory + [constant MSG_CRAFT_RESULT].
const MSG_CRAFT: String = "craft"
## Põe uma poção na carta de consumível: { card: 0|1, itemId | null } ([JOGO-34]). Resposta: inventory.
const MSG_CONSUMABLE_SET: String = "consumable_set"
## Bebe a poção da carta: { card }. Resposta: inventory + [constant MSG_CONSUMABLE_USED].
const MSG_CONSUMABLE_USE: String = "consumable_use"
## Abre a aba Loja do Ferreiro: pede a lista à venda (sem payload). Resposta: [constant MSG_SHOP] ([JOGO-23]).
const MSG_SHOP_OPEN: String = "shop_open"
## Compra uma peça +0: { itemId }. Resposta: [constant MSG_SHOP_RESULT] + inventory, ou erro.
const MSG_SHOP_BUY: String = "shop_buy"
## Vende um item da mochila: { uid }. Resposta: [constant MSG_SHOP_RESULT] + inventory, ou erro.
const MSG_SHOP_SELL: String = "shop_sell"
## Guarda um item da mochila no Armazém: { uid } ([JOGO-26]). Resposta: inventory novo, ou erro.
const MSG_STORAGE_PUT: String = "storage_put"
## Tira um item do Armazém para a mochila: { uid }. Resposta: inventory novo, ou erro.
const MSG_STORAGE_TAKE: String = "storage_take"
## Compra mais uma aba de 20 espaços no Armazém (sem payload). Resposta: inventory novo, ou erro.
const MSG_STORAGE_BUY_TAB: String = "storage_buy_tab"
## Manda uma mensagem no chat: { channel, text, to? } ([SOC-09]). Resposta: [constant MSG_CHAT] ou [constant MSG_CHAT_REFUSED].
const MSG_CHAT_SEND: String = "chat_send"
## Ajuda de digitação dos comandos do admin ([JOGO-43]), nos dois sentidos. Cliente: { text } (o campo do chat); servidor:
## { text, params, active, example, start, options: [{ value, label }] } ([signal Network.admin_hint_received]).
const MSG_ADMIN_HINT: String = "admin_hint"
## Mercado ([JOGO-25]): busca { query, slot, sort: "price"|"new", page } → [constant MSG_MARKET_PAGE].
const MSG_MARKET_LIST: String = "market_list"
## Meus anúncios (sem payload) → [constant MSG_MARKET_MINE_LIST].
const MSG_MARKET_MINE: String = "market_mine"
## Anunciar { uid, price } (paga 5% de taxa agora) → [constant MSG_MARKET_RESULT] + inventory.
const MSG_MARKET_SELL: String = "market_sell"
## Comprar { listingId } → [constant MSG_MARKET_RESULT] + inventory.
const MSG_MARKET_BUY: String = "market_buy"
## Cancelar (ativo) / retirar (vencido) { listingId }: item e taxa voltam.
const MSG_MARKET_CANCEL: String = "market_cancel"
## Abre um ticket ([SOC-10]). data: { kind ([constant TicketInfo.KIND_BUG]/[constant TicketInfo.KIND_IDEA]), title,
## text, device (modelo e Android, só informativo) }. Resposta: [constant MSG_TICKET_RESULT] + [constant MSG_TICKET_LIST].
const MSG_TICKET_CREATE: String = "ticket_create"
## Meus tickets (é também o nome da resposta: { tickets, open, maxOpen }). Sem data.
const MSG_TICKET_LIST: String = "ticket_list"
## Todos os tickets, só equipe (é também o nome da resposta: { tickets }). Sem data.
const MSG_TICKET_STAFF_LIST: String = "ticket_staff_list"
## Equipe marca "Em andamento". data: { ticketId }.
const MSG_TICKET_PROGRESS: String = "ticket_progress"
## Equipe fecha com a resposta final. data: { ticketId, reply }.
const MSG_TICKET_CLOSE: String = "ticket_close"
## Tenta melhorar um item no ferreiro (perto dele, com moedas). data: { uid, attribute: id de [ItemAttributes],
## guaranteed: bool (pedra garantida da Loja premium, [JOGO-27]) }.
## Resposta: [constant MSG_UPGRADE_RESULT] (+ inventário se subiu) ou erro (not_enough_gold, too_far...). [JOGO-16]
const MSG_UPGRADE: String = "upgrade"
## Loja premium ([JOGO-27]): abre (sem payload; resposta [constant MSG_PREMIUM]).
const MSG_PREMIUM_OPEN: String = "premium_open"
## Compra um produto com Diamantes: { productId, expectedPrice } (o preço mostrado). Resposta: [constant MSG_PREMIUM_RESULT]
## + [constant MSG_PREMIUM], ou [constant MSG_PREMIUM_PRICE_CHANGED] se o preço mudou (nada cobrado).
const MSG_PREMIUM_BUY: String = "premium_buy"
## Muda o Guarda-roupa ([JOGO-37]): { kind: "set"|"weapon"|"aura"|"trail", set (conjunto ou null), cosmeticId (ou null =
## Padrão/Nenhum) }. Resposta: [constant MSG_PREMIUM] (e o evento look para todos, se o visual mudar).
const MSG_WARDROBE_SET: String = "wardrobe_set"
## Troca o nome ([JOGO-38]): { username, expectedPrice }. Resposta: [constant MSG_PREMIUM_RESULT] +
## [constant MSG_RENAME_RESULT] + [constant MSG_PREMIUM], ou erro (nada cobrado).
const MSG_PREMIUM_RENAME: String = "premium_rename"
## Compra um pacote de Diamantes: { packId } (hoje só a compra de teste do servidor de dev). Mesma resposta.
const MSG_PREMIUM_PACK: String = "premium_pack"
## Pede o histórico de compras (sem payload; resposta [constant MSG_PREMIUM_HISTORY_LIST]).
const MSG_PREMIUM_HISTORY: String = "premium_history"
# Horda ([JOGO-42]). ATENÇÃO: ClientMessageType.Horde* em mmo-server/src/net/protocol.ts.
## Abre o Menu → Eventos → Horda (sem payload; resposta [constant MSG_HORDE_INFO]).
const MSG_HORDE_OPEN: String = "horde_open"
## Entra na fila da Horda (sem payload): solo, ou o grupo inteiro se eu sou o líder; só no lobby.
const MSG_HORDE_QUEUE: String = "horde_queue"
## Sai da fila (sem payload; na janela de aceite cancela a partida de todos, sem punição).
const MSG_HORDE_LEAVE: String = "horde_leave"
## Aceita a partida encontrada (sem payload).
const MSG_HORDE_ACCEPT: String = "horde_accept"
## Recusa a partida encontrada (sem payload; cancela para todos, sem punição).
const MSG_HORDE_DECLINE: String = "horde_decline"
## A arena da Horda terminou de carregar aqui (sem payload): a contagem 5-1 começa quando todos mandam (30 s no máximo).
const MSG_HORDE_READY: String = "horde_ready"
## Voto da votação (hordas 5, 10, 15...): { choice: "stay"|"leave" }.
const MSG_HORDE_VOTE: String = "horde_vote"
## Abre uma Sacola de horda da mochila (só fora da arena): { uid }. Resposta: [constant MSG_HORDE_BAG_RESULT].
const MSG_HORDE_BAG_OPEN: String = "horde_bag_open"
# Coliseu ([JOGO-28]). ATENÇÃO: ClientMessageType.Colosseum* em mmo-server/src/net/protocol.ts.
## Abre o Menu → Coliseu (sem payload; resposta [constant MSG_COLOSSEUM_INFO]).
const MSG_COLOSSEUM_OPEN: String = "colosseum_open"
## Entra na fila (nas pedras da praça): { mode: "1x1"|"2x2"|"3x3", build: { hand, head, chest, feet: conjunto } }.
const MSG_COLOSSEUM_QUEUE: String = "colosseum_queue"
## Sai da fila (sem payload; na janela de aceite conta como recusa).
const MSG_COLOSSEUM_LEAVE: String = "colosseum_leave"
## Aceita a partida encontrada (sem payload).
const MSG_COLOSSEUM_ACCEPT: String = "colosseum_accept"
## Recusa a partida encontrada (sem payload).
const MSG_COLOSSEUM_DECLINE: String = "colosseum_decline"
## A arena terminou de carregar aqui (sem payload): a contagem 3-2-1 começa quando todos mandam; quem passa de 30 s
## sem carregar cancela a partida. v57.
const MSG_COLOSSEUM_READY: String = "colosseum_ready"
## Botão "Sair da partida" (abandono; sem payload).
const MSG_COLOSSEUM_LEAVE_MATCH: String = "colosseum_leave_match"
## Abre o baú de um acampamento (perto e aberto): {chestId}. Resposta: [constant MSG_CHEST_LOOT] ou erro. [JOGO-19]
## ATENÇÃO: ClientMessageType.ChestOpen em mmo-server/src/net/protocol.ts.
const MSG_CHEST_OPEN: String = "chest_open"
## Funde no ferreiro um item da mochila em outro igual: {targetUid, materialUid}. Resposta: [constant MSG_FUSE_RESULT]
## + inventário, ou erro (not_same_item, material_equipped, too_far). [JOGO-20]
const MSG_FUSE: String = "fuse"
## Tela de morte → "Renascer": renasce no spawn agora (sem payload). [JOGO-21]
const MSG_RESPAWN: String = "respawn"
## Voltar ao lobby (tecla B, [MUN-08]): começa o ritual de 8 s. Espelho: ClientMessageType.Recall no servidor.
const MSG_RECALL: String = "recall"
## Começa a capturar a bandeira do castelo do mapa ([JOGO-29]): 30 s perto dela, sem dano. Sem payload.
const MSG_CASTLE_CAPTURE: String = "castle_capture"
## Desiste da captura. Sem payload.
const MSG_CASTLE_CAPTURE_CANCEL: String = "castle_capture_cancel"
## Abre o baú do castelo (guilda dona, perto dele) e leva a bolsa mais antiga. Sem payload.
const MSG_CASTLE_TAKE_BAG: String = "castle_take_bag"
## Começa a pegar a bolsa do chão mais perto (10 s parado, sem dano). Sem payload.
const MSG_BAG_PICKUP: String = "bag_pickup"
## Desiste de pegar a bolsa do chão. Sem payload.
const MSG_BAG_PICKUP_CANCEL: String = "bag_pickup_cancel"
## Pega um item/moedas do baú: {chestId, lootId}. Resposta: [constant MSG_CHEST_LOOT] atualizado (+ inventário se item).
const MSG_CHEST_TAKE: String = "chest_take"
## "Pegar tudo" do baú: {chestId}. Pega as moedas e os itens que couberem; resposta: um [constant MSG_CHEST_LOOT] com o
## que sobrou (+ inventário) e, se algo não coube, o erro bag_full. ATENÇÃO: = ChestTakeAll em mmo-server/src/net/protocol.ts.
const MSG_CHEST_TAKE_ALL: String = "chest_take_all"
## Lança uma habilidade vestida ou o ataque simples (o id do ataque da arma + direção x/z: golpe livre, sem alvo
## fixo, [JOGO-05]). data: { abilityId, targetId?, x?, z?, seq? } (x/z = direção ou ponto, conforme a
## mira; seq = só Investida/Disparada e o golpe com passo das adagas, na MESMA sequência dos inputs). Ver mmo-docs
## [JOGO-06], [JOGO-07].
const MSG_CAST: String = "cast"
## Pede os atributos de um jogador da zona (Menu → Jogadores Próximos → Atributos). data: { playerId }.
## Resposta: [constant MSG_ATTRIBUTES] ou erro [constant ERR_PLAYER_NOT_FOUND]. Ver mmo-docs [SOC-02].
const MSG_INSPECT: String = "inspect"
## Convida um jogador da zona para o seu grupo (sem grupo, ele nasce quando o outro aceitar; com grupo, só o líder
## convida). data: { playerId }. Ver mmo-docs [SOC-03].
const MSG_GROUP_INVITE: String = "group_invite"
## Responde a um convite recebido ([constant MSG_GROUP_INVITED]). data: { fromId, accept: bool }.
const MSG_GROUP_ANSWER: String = "group_answer"
## Líder expulsa um membro. data: { playerId }.
const MSG_GROUP_KICK: String = "group_kick"
## Sai do grupo. data: {}.
const MSG_GROUP_LEAVE: String = "group_leave"
## Guilda ([SOC-06]). Cria (custa [constant GUILD_CREATE_COST] moedas, vira líder). data: { name, tag, description }.
const MSG_GUILD_CREATE: String = "guild_create"
## Convida um jogador online para a minha guilda (líder/oficial). data: { playerId }.
const MSG_GUILD_INVITE: String = "guild_invite"
## Responde a um convite de guilda ([constant MSG_GUILD_INVITED]). data: { fromId, accept: bool }.
const MSG_GUILD_ANSWER: String = "guild_answer"
## Sai da guilda (1 h sem aceitar convite de outra). data: {}.
const MSG_GUILD_LEAVE: String = "guild_leave"
## Expulsa um membro (líder: qualquer um; oficial: só membro comum). data: { playerId }.
const MSG_GUILD_KICK: String = "guild_kick"
## Líder muda o cargo de um membro. data: { playerId, role: [constant GuildState.ROLE_OFFICER] | ROLE_MEMBER }.
const MSG_GUILD_ROLE: String = "guild_role"
## Troca ([SOC-05]): pede para trocar com um jogador a até [constant TRADE_RANGE] m. data: { playerId }. O outro recebe
## [constant MSG_TRADE_REQUESTED]; a resposta volta como [constant MSG_TRADE_STATE] (abriu) ou [constant MSG_TRADE_NOTICE].
const MSG_TRADE_REQUEST: String = "trade_request"
## Responde a um pedido de troca. data: { fromId, accept: bool }.
const MSG_TRADE_ANSWER: String = "trade_answer"
## Troca a MINHA oferta inteira. data: { uids: Array[String] (itens da mochila), gold: int }. Zera as confirmações.
const MSG_TRADE_OFFER: String = "trade_offer"
## Confirma a troca como está (só [constant TRADE_CONFIRM_DELAY] s depois da última mudança). data: {}.
const MSG_TRADE_CONFIRM: String = "trade_confirm"
## Fecha a janela de troca (cancela para os dois). data: {}.
const MSG_TRADE_CANCEL: String = "trade_cancel"
## Distância máxima (m) para pedir/manter a troca. ATENÇÃO: TRADE_RANGE em mmo-server/src/net/protocol.ts.
const TRADE_RANGE: float = 10.0
## Segundos depois da última mudança até "Confirmar" valer. ATENÇÃO: TRADE_CONFIRM_DELAY_SECONDS no servidor.
const TRADE_CONFIRM_DELAY: float = 2.0
## Pede uma tabela de ranking ([SOC-07]). data: { category, period } ([RankingData] CATEGORY_* / PERIOD_*).
const MSG_RANKING_REQUEST: String = "ranking_request"
## Procurar guilda: pede a lista (data { query }: vazio = as que não estão cheias; com texto = busca por nome/tag, cheias
## incluídas); a resposta vem com o mesmo nome: { query, guilds: Array[{ id, name, tag, members }] } (da mais cheia para
## a mais vazia). Lido por [GuildState.Summary].
const MSG_GUILD_LIST: String = "guild_list"
## Ficha de uma guilda: pede com { guildId }; a resposta (mesmo nome) traz { id, name, tag, description, leaderName,
## members, createdAt (ms), monsterXp, kills, requested }. Lido por [GuildState.Info].
const MSG_GUILD_INFO: String = "guild_info"
## Pede para entrar numa guilda (líder/oficial aceita). data: { guildId }.
const MSG_GUILD_REQUEST: String = "guild_request"
## Líder/oficial aceita ou recusa um pedido. data: { playerId, accept }.
const MSG_GUILD_REQUEST_ANSWER: String = "guild_request_answer"
## Líder troca a descrição. data: { description }.
const MSG_GUILD_DESCRIPTION: String = "guild_description"
## Moedas para criar uma guilda. ATENÇÃO: GUILD_CREATE_COST em mmo-server/src/net/protocol.ts.
const GUILD_CREATE_COST: int = 1000
## Pede amizade a um jogador online (ou fake de teste). data: { playerId }. Resposta: aviso [constant MSG_FRIEND_NOTICE]
## (aceitou/recusou/expirou) ou erro. Ver mmo-docs [SOC-04].
const MSG_FRIEND_REQUEST: String = "friend_request"
## Responde a um pedido de amizade recebido ([constant MSG_FRIEND_REQUESTED]). data: { fromId, accept: bool }.
const MSG_FRIEND_ANSWER: String = "friend_answer"
## Desfaz uma amizade (dos dois lados). data: { playerId }.
const MSG_FRIEND_REMOVE: String = "friend_remove"
## Configuração social, nos DOIS sentidos: o cliente manda a mudança, o servidor salva na conta e responde com a
## mesma mensagem (confirmação). data: { friendRequests, groupInvites, guildInvites, tradeRequests: [constant SOCIAL_ALWAYS]
## | [constant SOCIAL_HIDE], profile: [constant PROFILE_PUBLIC] | [constant PROFILE_FRIENDS] | [constant PROFILE_NOBODY] }.
const MSG_SOCIAL_SETTINGS: String = "social_settings"
## Opções da Configuração social: mostrar os pedidos/convites, ou recusar sozinho sem mostrar nada.
## ATENÇÃO: espelho de SOCIAL_VISIBILITIES em mmo-server/src/net/protocol.ts.
const SOCIAL_ALWAYS: String = "always"
const SOCIAL_HIDE: String = "hide"
## Quem vê o seu perfil (tela de Atributos, [SOC-08]): todos, só amigos ou ninguém (você sempre vê o seu).
## ATENÇÃO: espelho de PROFILE_VISIBILITIES em mmo-server/src/net/protocol.ts.
const PROFILE_PUBLIC: String = "public"
const PROFILE_FRIENDS: String = "friends"
const PROFILE_NOBODY: String = "nobody"

# --- Servidor → cliente ---
## Autenticação aceita. data: { playerId, username (como foi cadastrado), sessionToken, body ("male" | "female" |
## null = ainda não escolheu: mostrar a escolha antes do join), social: { friendRequests, groupInvites, profile } (Configuração
## social salva na conta, [SOC-04]) }.
const MSG_AUTH_OK: String = "auth_ok"
## Corpo escolhido e salvo (resposta ao [constant MSG_CHOOSE_BODY]). data: { body }.
const MSG_BODY_CHOSEN: String = "body_chosen"
## "Se a conta existe, mandamos o código" ([INFRA-13]). data: {}.
const MSG_PASSWORD_RESET_SENT: String = "password_reset_sent"
## Senha trocada; todas as sessões da conta caíram (entrar com a senha nova). data: {}.
const MSG_PASSWORD_RESET_DONE: String = "password_reset_done"
## Entrada na zona aceita. data: { playerId, zone, tick: int, sim: { tickRate, moveSpeed, zoneHalfSize },
## players: Array[PlayerInfo] } (PlayerInfo = PlayerSnapshot + name + look + body). look = { hand, head, chest, feet:
## itemId ou null } (o que veste; [ART-02]). ATENÇÃO: Look em mmo-server/src/net/protocol.ts.
const MSG_WELCOME: String = "welcome"
## Outro jogador entrou. data: { player: PlayerInfo }.
const MSG_PLAYER_JOINED: String = "player_joined"
## Um jogador saiu. data: { id: String }.
const MSG_PLAYER_LEFT: String = "player_left"
## Estado da zona a cada tick (20 Hz). data: { tick: int, ack: int (último input MEU aplicado),
## players: Array[PlayerSnapshot] (com shield), npcs: Array[NpcSnapshot], events: Array[CombatEvent],
## me: { mana, maxMana, respawnIn, target } }. PlayerSnapshot = { id, x, y, z, rotY, hp, maxHp, dead }.
## CombatEvent = { type: "damage", source, target, amount, absorbed, ability } | { type: "heal", source, target,
## amount, ability } | { type: "impact", source, ability, x, z, radius } | { type: "cast_start", source, ability,
## target, duration, x?, z?, radius?, aim?, release? } (release = s antes do fim em que o tiro sai da mão; [JOGO-08]) | { type: "cast_cancel", source, ability } (andou durante o lançamento:
## sem efeito; habilidade: mana devolvida, recarga zerada; golpe do ataque simples: recomeça quando parar; [JOGO-05]/[JOGO-06]) | { type: "miss", source, target, ability } | { type: "death", id, killer } | { type: "respawn", id }
## | { type: "look", id, look } (trocou o que veste) | { type: "projectile", id, source, ability, x, z, dirX, dirZ,
## speed, range, radius } | { type: "projectile_end", id, x, z } ([JOGO-08]).
## me.casting = { ability, target, remaining } ou null (golpe em andamento).
const MSG_SNAPSHOT: String = "snapshot"
## Inventário completo. data: { equipped: { hand, head, chest, feet: ItemView ou null }, bag: Array[ItemView],
## bagCapacity, unarmedAttack: AbilityView }. ItemView = { uid, itemId, name, slot, basicAttack, abilities }.
const MSG_INVENTORY: String = "inventory"
## Resultado da melhoria no ferreiro. data: { uid, success, cost, attribute, level, points }. ATENÇÃO:
## UpgradeResultData em mmo-server/src/net/protocol.ts. [JOGO-16]
const MSG_UPGRADE_RESULT: String = "upgrade_result"
## O que sobrou para você num baú: {chestId, entries: [{lootId, kind: "item", item: ItemView} | {lootId, kind: "gold",
## amount}]}. [JOGO-19] ATENÇÃO: ChestLootData em mmo-server/src/net/protocol.ts.
const MSG_CHEST_LOOT: String = "chest_loot"
## Resultado da fusão: {uid, levelsGained, xpGained, level, xp, xpNext}. [JOGO-20]
const MSG_FUSE_RESULT: String = "fuse_result"
## Coleta ([JOGO-34]): { nodeId, state: "started" | "done" | "full" | "cancelled", seconds, itemId?, respawnIn? }.
const MSG_GATHER: String = "gather"
## Os pontos de coleta da zona mudaram (alguém coletou, ou um voltou em outro lugar): { nodes: [{id, itemId, x, z}] }
## = todos no chão agora ([JOGO-34]). ATENÇÃO: ServerMessageType.GatherNodes em mmo-server/src/net/protocol.ts.
const MSG_GATHER_NODES: String = "gather_nodes"
## Craft feito: { recipe, itemId, itemName, made }.
const MSG_CRAFT_RESULT: String = "craft_result"
## Passo atual do tutorial da primeira entrada ([JOGO-40]): { step, fresh }. Passo 9 = concluído.
## ATENÇÃO: ServerMessageType.Tutorial em mmo-server/src/net/protocol.ts.
const MSG_TUTORIAL: String = "tutorial"
## Terminou um passo que só o cliente vê (andar, chegar nas estações): { step }. ATENÇÃO: ClientMessageType.TutorialAck no servidor.
const MSG_TUTORIAL_ACK: String = "tutorial_ack"
## Bebeu a poção: { card, itemId, resource: "hp" | "mana", cooldown } (recarga em s).
const MSG_CONSUMABLE_USED: String = "consumable_used"
## Lista da Loja do Ferreiro: { offers: [{ item, price }] } ([JOGO-23]).
const MSG_SHOP: String = "shop"
## Mensagem do chat ([SOC-09], [ChatMessage]).
const MSG_CHAT: String = "chat"
## Mercado: uma página da busca { listings, total, page, pageSize }.
const MSG_MARKET_PAGE: String = "market_page"
## Mercado: seus anúncios { listings, maxListings }.
const MSG_MARKET_MINE_LIST: String = "market_mine_list"
## Mercado: feito { action: "sell"|"buy"|"cancel", itemName, price, gold }.
const MSG_MARKET_RESULT: String = "market_result"
## Mercado: um item seu vendeu { itemName, price, buyerName }.
const MSG_MARKET_SOLD: String = "market_sold"
## Ticket aberto / em andamento / fechado: { action ("create" | "progress" | "close"), title } ([SOC-10]).
const MSG_TICKET_RESULT: String = "ticket_result"
## A equipe respondeu um ticket seu (ao vivo ou ao entrar): { ticketId, title }.
const MSG_TICKET_ANSWERED: String = "ticket_answered"
## Sua mensagem não foi enviada: { channel, reason, seconds } ([SOC-09]).
const MSG_CHAT_REFUSED: String = "chat_refused"
## Compra/venda feita: { action: "buy"|"sell", itemId, gold } ([JOGO-23]).
const MSG_SHOP_RESULT: String = "shop_result"
## Você morreu: {killer, goldLost, xpLost, equipped: [{slot, item}], pickedSlot, broken, protected,
## autoRespawnSeconds}. [JOGO-21] ATENÇÃO: DeathReportData em mmo-server/src/net/protocol.ts.
const MSG_DEATH_REPORT: String = "death_report"
## Loja premium: saldo, efeitos, produtos e pacotes ([PremiumState], [JOGO-27]).
const MSG_PREMIUM: String = "premium"
## Loja premium: compra feita { kind: "pack"|"product", id, name, diamonds }.
const MSG_PREMIUM_RESULT: String = "premium_result"
## Loja premium: histórico { entries: [{ at (ms), kind, name, diamonds, test }] }.
const MSG_PREMIUM_HISTORY_LIST: String = "premium_history_list"
## Loja premium: o preço mostrado mudou (oferta virou) { productId, price }; nada cobrado, confirmar de novo.
const MSG_PREMIUM_PRICE_CHANGED: String = "premium_price_changed"
## Trocou o nome ([JOGO-38]): { username (o novo, também o login), nextRenameIn (s) }.
const MSG_RENAME_RESULT: String = "rename_result"
# Horda ([JOGO-42]). ATENÇÃO: ServerMessageType.Horde* e os payloads em mmo-server/src/net/protocol.ts.
## Monstros que entraram/saíram da arena da Horda depois do welcome: { add: [NpcSnapshot], remove: [id] }.
const MSG_NPC_SYNC: String = "npc_sync"
## Tela da Horda: { queued, waiting }.
const MSG_HORDE_INFO: String = "horde_info"
## "Partida encontrada": { seconds, total }.
const MSG_HORDE_FOUND: String = "horde_found"
## Quantos aceitaram: { accepted, total }.
const MSG_HORDE_ACCEPT_STATUS: String = "horde_accept_status"
## A partida encontrada caiu (sem punição): { reason: "you_refused"|"other_refused"|"left" }.
const MSG_HORDE_CANCELLED: String = "horde_cancelled"
## Estado da partida: { phase: "loading"|"countdown"|"wave"|"vote"|"over", wave, secondsLeft, monstersAlive, monstersTotal,
## myVote: "stay"|"leave"|null, members: [{ id, name, dead, offline, voted }] }.
const MSG_HORDE_STATE: String = "horde_state"
## Fim para você: { outcome: "left"|"wiped"|"cancelled", wave, gold, xp, bags, level }.
const MSG_HORDE_RESULT: String = "horde_result"
## O que a sacola aberta deu: { wave, items: [item], fragments }.
const MSG_HORDE_BAG_RESULT: String = "horde_bag_result"
# Coliseu ([JOGO-28]). ATENÇÃO: ServerMessageType.Colosseum* e os payloads em mmo-server/src/net/protocol.ts.
## Tela do Coliseu: { rating: {modo: n}, points, banSeconds, queued: modo|null, waiting: {modo: n}, rewardsToday, rewardsLimit }.
const MSG_COLOSSEUM_INFO: String = "colosseum_info"
## "Partida encontrada": { mode, seconds, total }.
const MSG_COLOSSEUM_FOUND: String = "colosseum_found"
## Quantos aceitaram: { accepted, total }.
const MSG_COLOSSEUM_ACCEPT_STATUS: String = "colosseum_accept_status"
## A partida encontrada caiu: { reason: "you_refused"|"other_refused", requeued, banSeconds }.
const MSG_COLOSSEUM_CANCELLED: String = "colosseum_cancelled"
## Placar: { mode, phase: "loading"|"prep"|"round"|"pause"|"over", round, score: [a, b], secondsLeft, team,
## teams: [[{ id, name, build, abandoned }], [...]] } ([code]build[/code] = conjunto de cada peça vestida, "" = sem peça).
const MSG_COLOSSEUM_STATE: String = "colosseum_state"
## Fim para você: { mode, outcome: "win"|"loss"|"draw"|"abandon", annulled, winner, score, gold, xp, points,
## ratingDelta, rating, rewarded, level }.
const MSG_COLOSSEUM_RESULT: String = "colosseum_result"
## Atributos de um jogador (resposta ao [constant MSG_INSPECT]). data: { id, name, level, maxHp, maxMana,
## power: { damage, healing, shield } (multiplicadores pelo nível, 1 = nível 0), equipped: { hand, head, chest, feet:
## { itemId, name, set } ou null }, stats: { monsterXp, kills, deaths } ([SOC-08]) }. Perfil fechado para mim:
## só { id, name, level, hidden: true }. ATENÇÃO: AttributesData em mmo-server/src/net/protocol.ts; lido por
## [PlayerAttributes]. Ver mmo-docs [SOC-02].
const MSG_ATTRIBUTES: String = "attributes"
## Estado do MEU grupo, a cada mudança. data: { group: { leaderId, members: Array[{ id, name, level }] } ou null (sem
## grupo) }. Membros na ordem em que entraram (o líder é o primeiro). ATENÇÃO: GroupView em
## mmo-server/src/net/protocol.ts; lido por [GroupState]. Ver mmo-docs [SOC-03].
const MSG_GROUP: String = "group"
## Alguém me convidou para o grupo dele (janela Aceitar/Recusar). data: { fromId, fromName, expiresIn (s) }.
const MSG_GROUP_INVITED: String = "group_invited"
## Aviso pequeno do grupo, pronto para mostrar. data: { code ("accepted" | "rejected" | "expired" | "in_group" |
## "joined" | "left" | "kicked" | "leader" | "disbanded"), name, message }.
const MSG_GROUP_NOTICE: String = "group_notice"
## A MINHA guilda ([SOC-06]), após o auth_ok e a cada mudança. data: { guild: { id, name, tag, members: Array[{ id, name,
## role, online, level (ou null) }] } ou null }. ATENÇÃO: GuildView em mmo-server/src/net/protocol.ts; lido por
## [GuildState].
const MSG_GUILD: String = "guild"
## Alguém me convidou para a guilda dele. data: { fromId, fromName, guildName, guildTag, expiresIn (s) }.
const MSG_GUILD_INVITED: String = "guild_invited"
## Aviso pequeno da guilda, pronto para mostrar. data: { code, message }.
const MSG_GUILD_NOTICE: String = "guild_notice"
## A guilda de um jogador da zona mudou (tag no nome, cor de guildeiro). data: { id, guildId, guildTag } (null = sem).
const MSG_PLAYER_GUILD: String = "player_guild"
## Estado do castelo do mapa em que estou ([JOGO-29]): ao entrar e a cada mudança. Lido por [CastleState].
const MSG_CASTLE_STATE: String = "castle_state"
## Bolsas do castelo na zona: quem carrega, as do chão, o círculo, a minha bolsa e a barra de pegar. Lido por [CastleState.BagState].
const MSG_BAG_STATE: String = "bag_state"
## Aviso da bolsa (soltou, entregou), pronto para mostrar. data: { kind, key, params, message }.
const MSG_BAG_NOTICE: String = "bag_notice"
## Uma tabela de ranking ([SOC-07]). data: { category, period, rows: Array[{ rank, id, name, value }], me (ou null),
## resetsIn (s), age (s) }. Lido por [RankingData].
const MSG_RANKING: String = "ranking"
## Onde estão os membros do MEU grupo que ficaram FORA da minha área de interesse (não vêm no snapshot), para o mapa do
## Menu ([CLI-11]). data: { members: Array[{ id, x, z }] } (m, 1 casa decimal). Só para quem está em grupo, a
## [constant GROUP_POSITIONS_HZ] Hz, e só quando há membro longe (v17). ATENÇÃO: GroupPositionsData em
## mmo-server/src/net/protocol.ts. Ver mmo-docs [SOC-03].
const MSG_GROUP_POSITIONS: String = "group_positions"
## Frequência (Hz) de [constant MSG_GROUP_POSITIONS]. ATENÇÃO: GROUP_POSITIONS_HZ em mmo-server/src/net/protocol.ts.
const GROUP_POSITIONS_HZ: float = 2.0
## Minha lista de amigos com online/offline (após o auth_ok, no join e a cada mudança). data: { friends: Array[{ id,
## name, online: bool }] } (online primeiro). ATENÇÃO: FriendView em mmo-server/src/net/protocol.ts; lido por
## [FriendList]. Ver mmo-docs [SOC-04].
const MSG_FRIENDS: String = "friends"
## Alguém pediu minha amizade (janela Aceitar/Recusar). data: { fromId, fromName, expiresIn (s) }.
const MSG_FRIEND_REQUESTED: String = "friend_requested"
## Aviso pequeno de amizade, pronto para mostrar. data: { code ("accepted" | "rejected" | "expired" | "added" |
## "removed"), name, message }.
const MSG_FRIEND_NOTICE: String = "friend_notice"
## Há pacote do jogo mais novo para esta plataforma (no lugar do auth_ok, ou com o jogo aberto quando sai versão
## nova). data: { version: int }. Logo depois o servidor fecha com [constant CLOSE_UPDATE_REQUIRED] e o [Network] abre
## o [LiveUpdater], que baixa e entra de novo sozinho. Ver mmo-docs [INFRA-08].
## ATENÇÃO: contrato ESTÁVEL entre versões do protocolo (UpdateRequired em mmo-server/src/net/protocol.ts).
const MSG_UPDATE_REQUIRED: String = "update_required"
## Troca ([SOC-05]): alguém quer trocar comigo (janela Aceitar/Recusar). data: { fromId, fromName, expiresIn (s) }.
const MSG_TRADE_REQUESTED: String = "trade_requested"
## Estado da MINHA troca aberta, a cada mudança. data: { partnerId, partnerName, mine/theirs: { items: Array[ItemView],
## gold }, myConfirmed, theirConfirmed, confirmIn (s), countdown (s ou null), problem (texto ou null) }. ATENÇÃO:
## TradeStateData em mmo-server/src/net/protocol.ts; lido por [TradeState].
const MSG_TRADE_STATE: String = "trade_state"
## A troca aconteceu (logo depois vêm o inventory e as moedas no me). data: { partnerName }.
const MSG_TRADE_DONE: String = "trade_done"
## Aviso de troca (a janela fecha): data: { code ("rejected" | "expired" | "busy" | "cancelled" | "too_far" | "damaged" |
## "left" | "failed"), name, message }.
const MSG_TRADE_NOTICE: String = "trade_notice"
## Pedido recusado ou mensagem inválida. data: { code: String, message: String }.
const MSG_ERROR: String = "error"

## Close code enviado pelo servidor ao recusar a entrada (precedido de uma mensagem "error").
const CLOSE_REJECTED: int = 4000
## Close code do servidor quando a conexão não respondeu ao heartbeat.
const CLOSE_TIMEOUT: int = 4001
## Close code quando a mesma conta entrou por outra conexão (outro aparelho/janela).
const CLOSE_REPLACED: int = 4002
## Close code depois do [constant MSG_UPDATE_REQUIRED] (pacote do jogo desatualizado).
const CLOSE_UPDATE_REQUIRED: int = 4003

## Erro: versão do protocolo diferente da do servidor (fecha a conexão). Fora do dev, o [Network] tenta atualizar
## sozinho ([LiveUpdater]): servidor com protocolo novo quase sempre quer dizer pacote novo publicado.
const ERR_VERSION_MISMATCH: String = "version_mismatch"
## Erro: token de sessão não vale mais (o cliente apaga o token e mostra o formulário).
const ERR_INVALID_SESSION: String = "invalid_session"
## Erro: [constant MSG_INSPECT] de quem não está (mais) na zona.
const ERR_PLAYER_NOT_FOUND: String = "player_not_found"
## Erro: o arco/portão não deixou passar ([MUN-07]): bateu em alguém há pouco ou o mapa do outro lado é "Em breve". A
## mensagem vem pronta e vira aviso no topo. ATENÇÃO: ErrorCode.ExitBlocked em mmo-server/src/net/protocol.ts.
const ERR_EXIT_BLOCKED: String = "exit_blocked"
## Erros do castelo e da bolsa ([JOGO-29]); viram aviso na tela (mensagem pronta). ATENÇÃO: ErrorCode.Castle*/Bag* no servidor.
const ERR_CASTLE_NO_GUILD: String = "castle_no_guild"
const ERR_CASTLE_NOT_OWNER: String = "castle_not_owner"
const ERR_CASTLE_DENIED: String = "castle_denied"
const ERR_BAG_BUSY: String = "bag_busy"
const ERR_BAG_BLOCKED: String = "bag_blocked"
## Erros dos pedidos de grupo ([SOC-03]); viram aviso na tela (a mensagem vem pronta do servidor).
const ERR_NOT_GROUP_LEADER: String = "not_group_leader"
## (obsoleto: o grupo não tem mais limite desde o protocolo 62; o servidor não manda mais)
const ERR_GROUP_FULL: String = "group_full"
const ERR_INVALID_INVITE: String = "invalid_invite"
const ERR_INVITE_NOT_FOUND: String = "invite_not_found"
const ERR_ALREADY_IN_GROUP: String = "already_in_group"
const ERR_NOT_IN_GROUP: String = "not_in_group"
## Erros dos pedidos de amizade ([SOC-04]); viram aviso na tela (a mensagem vem pronta do servidor).
const ERR_INVALID_FRIEND_REQUEST: String = "invalid_friend_request"
const ERR_ALREADY_FRIENDS: String = "already_friends"
const ERR_FRIEND_REQUEST_PENDING: String = "friend_request_pending"
const ERR_FRIEND_REQUEST_NOT_FOUND: String = "friend_request_not_found"
const ERR_FRIEND_LIST_FULL: String = "friend_list_full"
## Coliseu ([JOGO-28]): pedido que não vale dentro da arena; fila fora da praça; bloqueado; já em fila/partida;
## healer no 1x1; convidado; aceitar sem partida; escolha fora da preparação; escolhas acabaram.
const ERR_IN_COLOSSEUM: String = "in_colosseum"
## "Em combate" ([JOGO-33]): troca de item, troca com jogador, teleporte ou tela de serviço logo depois de dar/levar
## dano de monstro ou jogador. ATENÇÃO: espelho de ErrorCode.InCombat em mmo-server/src/net/protocol.ts.
const ERR_IN_COMBAT: String = "in_combat"
const ERR_COLOSSEUM_NOT_IN_SQUARE: String = "colosseum_not_in_square"
const ERR_COLOSSEUM_BANNED: String = "colosseum_banned"
const ERR_COLOSSEUM_ALREADY_QUEUED: String = "colosseum_already_queued"
const ERR_COLOSSEUM_HEALER_NOT_ALLOWED: String = "colosseum_healer_not_allowed"
const ERR_COLOSSEUM_GUEST: String = "colosseum_guest"
const ERR_COLOSSEUM_NOT_PENDING: String = "colosseum_not_pending"
const ERR_COLOSSEUM_NOT_IN_PREP: String = "colosseum_not_in_prep"
## Horda ([JOGO-42]): pedido que não vale dentro da partida; fila fora do lobby; já em fila; convidado; sem partida
## encontrada/sem votação; não é o líder; alguém sem vaga na mochila; sacola que não abre.
const ERR_IN_HORDE: String = "in_horde"
const ERR_HORDE_NOT_IN_LOBBY: String = "horde_not_in_lobby"
const ERR_HORDE_ALREADY_QUEUED: String = "horde_already_queued"
const ERR_HORDE_GUEST: String = "horde_guest"
const ERR_HORDE_NOT_PENDING: String = "horde_not_pending"
const ERR_HORDE_NOT_LEADER: String = "horde_not_leader"
const ERR_HORDE_NO_BAG_SPACE: String = "horde_no_bag_space"
const ERR_HORDE_BAG_FAILED: String = "horde_bag_failed"
const ERR_NOT_FRIENDS: String = "not_friends"
## Loja premium ([JOGO-27]): Diamantes a menos que o preço (a Loja leva aos pacotes).
const ERR_NOT_ENOUGH_DIAMONDS: String = "not_enough_diamonds"
## Loja premium: compra de produto único que a conta já tem.
const ERR_ALREADY_OWNED: String = "already_owned"
## Loja premium ([JOGO-27]): outra compra desta conexão ainda em andamento.
const ERR_PURCHASE_PENDING: String = "purchase_pending"
## Loja premium: conta de convidado não compra, não troca o nome nem usa cosméticos.
const ERR_PREMIUM_GUEST: String = "premium_guest"
## Guarda-roupa ([JOGO-37]): cosmético que a conta não tem / de outro tipo ou conjunto.
const ERR_COSMETIC_NOT_OWNED: String = "cosmetic_not_owned"
const ERR_COSMETIC_WRONG_SET: String = "cosmetic_wrong_set"
## Trocar o nome ([JOGO-38]): proibido, em uso, reservado, na espera de 30 dias, bloqueado agora, igual ao atual.
const ERR_USERNAME_FORBIDDEN: String = "username_forbidden"
const ERR_USERNAME_TAKEN: String = "username_taken"
const ERR_INVALID_USERNAME: String = "invalid_username"
const ERR_USERNAME_RESERVED: String = "username_reserved"
const ERR_RENAME_COOLDOWN: String = "rename_cooldown"
const ERR_RENAME_BLOCKED: String = "rename_blocked"
const ERR_SAME_USERNAME: String = "same_username"
## Erros que são resposta à troca de nome (a tela de trocar o nome mostra a mensagem do servidor).
const RENAME_ERRORS: Array[String] = [
	ERR_USERNAME_FORBIDDEN, ERR_USERNAME_TAKEN, ERR_INVALID_USERNAME, ERR_USERNAME_RESERVED, ERR_RENAME_COOLDOWN,
	ERR_RENAME_BLOCKED, ERR_SAME_USERNAME,
]

# --- Regras de conta (só para avisar na hora; quem decide é o servidor) ---
## Username: 3 a 16 caracteres, letras sem acento, números e _. Único sem diferenciar maiúsculas,
## mas exibido exatamente como foi digitado.
const USERNAME_MIN_LENGTH: int = 3
const USERNAME_MAX_LENGTH: int = 16
## Senha: 8 a 72 caracteres.
const PASSWORD_MIN_LENGTH: int = 8
const PASSWORD_MAX_LENGTH: int = 72


## Mensagem de erro para o username, ou "" se estiver válido.
static func username_problem(username: String) -> String:
	var regex: RegEx = RegEx.create_from_string("^[A-Za-z0-9_]+$")
	if username.length() < USERNAME_MIN_LENGTH or username.length() > USERNAME_MAX_LENGTH or regex.search(username) == null:
		return I18n.t("login.username_rule", {"min": USERNAME_MIN_LENGTH, "max": USERNAME_MAX_LENGTH})
	return ""


## Começos de nome proibidos, já sem _ e com números parecidos trocados ([method name_variant_key]).
## ATENÇÃO: espelho de mmo-server/src/accounts/names.ts (quem decide é o servidor; aqui só avisa na hora).
const FORBIDDEN_NAME_PREFIXES: Array[String] = ["admin", "suporte", "moderador", "patara", "convidado"]


## Nome em minúsculas, sem _ e com números parecidos com letras trocados (Adm1n → admin), como o servidor compara.
static func name_variant_key(username: String) -> String:
	var lookalike: Dictionary[String, String] = {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t"}
	var key: String = ""
	for character: String in username.strip_edges().to_lower():
		if character == "_":
			continue
		key += lookalike.get(character, character)
	return key


## true se [param username] é proibido (Admin, GM, Suporte, Moderador, Patara, Convidado e variações). [param guest] =
## cadastro do botão de convidado (aceita Convidado_ + números).
static func is_forbidden_username(username: String, guest: bool = false) -> bool:
	var name: String = username.strip_edges()
	if guest and RegEx.create_from_string("^(?i)convidado_[0-9]+$").search(name) != null:
		return false
	var plain: String = name.to_lower().replace("_", "")
	if RegEx.create_from_string("^gm[0-9]*$").search(plain) != null:
		return true
	var key: String = name_variant_key(name)
	for prefix: String in FORBIDDEN_NAME_PREFIXES:
		if key.begins_with(prefix):
			return true
	return false


## Mensagem de erro para o e-mail, ou "" se estiver válido.
static func email_problem(email: String) -> String:
	var regex: RegEx = RegEx.create_from_string("^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$")
	return "" if regex.search(email) != null else I18n.t("login.invalid_email")


## Mensagem de erro para a senha, ou "" se estiver válida.
static func password_problem(password: String) -> String:
	if password.length() < PASSWORD_MIN_LENGTH or password.length() > PASSWORD_MAX_LENGTH:
		return I18n.t("login.password_rule", {"min": PASSWORD_MIN_LENGTH, "max": PASSWORD_MAX_LENGTH})
	return ""


## Monta o texto de uma mensagem para enviar.
## full_precision: os números vão com todos os dígitos, para o servidor simular com o MESMO
## double que o cliente usou na predição.
static func encode(type: String, data: Dictionary) -> String:
	return JSON.stringify({"type": type, "data": data}, "", true, true)


## Decodifica uma mensagem recebida. Retorna { "type": String, "data": Dictionary },
## ou um Dictionary vazio se o texto não estiver no formato do protocolo.
static func decode(text: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		return {}
	var message: Dictionary = parsed
	var type: Variant = message.get("type")
	var data: Variant = message.get("data")
	if not type is String or not data is Dictionary:
		return {}
	return message


## Lê um número de [param data]; retorna [param fallback] se faltar ou não for número.
## (JSON no Godot entrega todo número como float.)
static func read_float(data: Dictionary, key: String, fallback: float = 0.0) -> float:
	var value: Variant = data.get(key)
	if value is float or value is int:
		var number: float = value
		return number
	return fallback


## Lê um inteiro de [param data] (JSON entrega float); retorna [param fallback] se não for número inteiro.
static func read_int(data: Dictionary, key: String, fallback: int = 0) -> int:
	var value: Variant = data.get(key)
	if value is int:
		var whole: int = value
		return whole
	if value is float:
		var number: float = value
		if number == floorf(number):
			return int(number)
	return fallback


## Lê uma String de [param data]; retorna "" se faltar ou tiver outro tipo.
static func read_string(data: Dictionary, key: String) -> String:
	var value: Variant = data.get(key)
	if value is String:
		var text: String = value
		return text
	return ""


## Lê um Dictionary de [param data]; retorna {} se faltar ou tiver outro tipo.
static func read_dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	if value is Dictionary:
		var dict: Dictionary = value
		return dict
	return {}


## Lê uma lista de objetos de [param data], descartando o que não for Dictionary.
static func read_dict_array(data: Dictionary, key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var value: Variant = data.get(key)
	if not value is Array:
		return result
	var items: Array = value
	for item: Variant in items:
		if item is Dictionary:
			var dict: Dictionary = item
			result.append(dict)
	return result


## true se [param data] é um PlayerSnapshot válido: { id: String, x, y, z, rotY: number }.
static func is_player_snapshot(data: Dictionary) -> bool:
	if read_string(data, "id").is_empty():
		return false
	for key: String in ["x", "y", "z", "rotY"]:
		var value: Variant = data.get(key)
		if not (value is float or value is int):
			return false
	return true
