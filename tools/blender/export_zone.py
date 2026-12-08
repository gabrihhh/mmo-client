#!/usr/bin/env python3
"""Leva os dados do mapa do Blender para o jogo ([ART-10]): monstros, acampamentos, zonas de nível e fogueiras.

1. Blender (tools/blender/blender_export_zone.py, lê o arquivo SALVO; pode estar aberto) grava:
   - servidor `src/zones/maps/<zona>.json` (monstros com tipo/nível/alcances/chefe e acampamentos);
   - cliente `assets/zones/<zona>/<zona>_info.json` (zonas de nível e fogueiras, [JOGO-18]).
2. Importa no Godot.

O que se vê, a altura do chão e o mapa do Menu vêm do mapa voxel do mmo-create desde 2026-12-07 ([CRIA-10], [MUN-06]).

Com o servidor no ar (./run.sh), o `tsx watch` recarrega sozinho com os monstros novos.
Depois: rodar o jogo, commit nos dois repos, tools/publish_update.sh android, teste no aparelho e push.

Uso (da pasta mmo-client):
  python3 tools/blender/export_zone.py                       # ../workspace-blender/spawn.blend → map_0_40
  python3 tools/blender/export_zone.py --blend outro.blend --zone outro_mapa
"""
import argparse
import os
import subprocess
import sys

from export_items import blender_cmd, godot_import

CLIENT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SERVER = os.path.normpath(os.path.join(CLIENT, "..", "mmo-server"))
DEFAULT_BLEND = os.path.normpath(os.path.join(CLIENT, "..", "workspace-blender", "spawn.blend"))
INNER = os.path.join(CLIENT, "tools", "blender", "blender_export_zone.py")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--blend", default=DEFAULT_BLEND)
    parser.add_argument("--zone", default="map_0_40")
    args = parser.parse_args()
    blend = os.path.abspath(args.blend)
    if not os.path.exists(blend):
        sys.exit(f"não achei {blend}")
    run = subprocess.run(blender_cmd() + ["-b", blend, "--python", INNER, "--", CLIENT, SERVER, args.zone],
                         capture_output=True, text=True)
    exported = 0
    for line in run.stdout.splitlines():
        if line.startswith(("EXPORTADO", "AVISO", "ERRO")):
            print(line.replace(CLIENT + "/", "").replace(SERVER + "/", "mmo-server/"))
        exported += line.startswith("EXPORTADO")
    if run.returncode != 0 or exported < 2:
        print(run.stderr[-3000:])
        sys.exit("mapa NÃO exportado")
    godot_import()
    print("Dados do mapa no jogo. Rodar o jogo para conferir; publicar: tools/publish_update.sh android")


if __name__ == "__main__":
    main()
