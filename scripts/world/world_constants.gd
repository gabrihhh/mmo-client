class_name WorldConstants
extends RefCounted
## Constantes do mundo compartilhadas entre scripts. Ver mmo-docs [MUN-01..03].

## Metade do lado de cada mapa da grade 3x3 ([MUN-07]: 150 m × 150 m centrado na origem).
## Referência; o limite que VALE é o do servidor, que chega no welcome (Network.zone_half_size).
## ATENÇÃO: manter igual a MAP_HALF em mmo-server/src/zones/world.ts.
const ZONE_HALF_SIZE: float = 75.0

## Altura do personagem, em metros.
const CHARACTER_HEIGHT: float = 1.8
## Raio da cápsula de colisão do personagem, em metros.
const CHARACTER_RADIUS: float = 0.4
