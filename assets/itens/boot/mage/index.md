# Sapatilhas arcanas (`mage_shoes`)

> **Gerado** por `mmo-docs/tools/gerar_catalogo_itens.py` a partir do código (números do servidor,
> `mmo-server/src/items/catalog.ts`). Não editar acima de **Anotações**: mudou o item → rodar o gerador.
> Arquitetura desta pasta: mmo-docs [ART-08]. Catálogo completo: [ITEM-01].

- **Conjunto:** Mago · **Slot:** Pés (pasta `boot/`) · **Vida extra:** +0
- **Descrição:** Sapatilhas de seda que dobram o espaço.
- **No boneco:** malha voxel já presa no esqueleto padrão do corpo, pendurada no esqueleto do personagem ([ART-14]).

## Malhas (uma por corpo)

| Corpo | Arquivo | Situação |
|---|---|---|
| Masculino | `male/boot-mage.glb` | ✅ voxel, feita no mmo-create |
| Feminino | `female/boot-mage.glb` | ✅ voxel, feita no mmo-create |

## Habilidades

Cada habilidade tem a pasta da sua animação própria (`male.glb` e `female.glb`, [ART-08]). Pasta vazia = usa a
animação genérica indicada. Os dois corpos usam os mesmos tempos. Animação em **30 fps**, personagem no lugar
(sem andar: quem move é o jogo). Parado, toca no corpo todo; andando, só tronco e braços (as pernas correm).

### Ataque simples — pasta `animation-attack/`

Este item não tem ataque simples (só a arma tem); pasta reservada.

### Habilidade 1: Teleporte — pasta `animation-skill-1/`

- `blink` · mira área (ponto). Some e reaparece no ponto escolhido.
- Números: **até 14 m** (o ponto escolhido) em 0,1 s · lançamento **instantâneo** · recarga **30 s** · mana **15**.
- Como funciona: Arraste até o ponto e solte (no PC: onde o mouse aponta); leva você até lá, até 14 m. Começa na hora.
- Ao segurar (prévia): círculo no chão no ponto escolhido.
- Os outros veem: só a animação. Animação: `dash` (Meshy; genérica, também em 3 outras).
- Desenho da carta: ✅ `assets/icons/abilities/blink.png`.
- **Tempo da animação (Blender, 30 fps):**
  - **Instantânea:** o efeito acontece no toque (quadro 0); a animação acompanha o efeito, sem preparação.
  - O deslocamento dura **0,1 s = quadro 3** (até 14 m): o movimento do corpo deve caber nisso (o jogo move o personagem; a animação fica no lugar).
  - Recarga 30 s (não repete em seguida): depois do efeito, uma volta curta ao repouso (~0,3–0,6 s) basta.
  - Hoje usa a genérica `dash`: dura 1,8 s (quadro 54), sem momento de golpe (toca na velocidade normal).
  - Toca sempre na velocidade normal (×1): a duração é livre, mas curta (o personagem já pode agir).

## Anotações

(Livre: escreva aqui o que não vem do código — referências, ideias, pendências. O gerador preserva.)
