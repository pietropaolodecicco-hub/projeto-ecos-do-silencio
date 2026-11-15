# Arquitetura — ECOS DO SILÊNCIO

Simulação educacional 3D (Lua e Marte) com equipamentos históricos da NASA, feita em
Godot 4.7 com modelos gerados proceduralmente no Blender 5.2.

## Pipeline de produção

```
blender/scripts/*.py  --(Blender CLI)-->  godot/assets/models/*.glb  --(Godot import)-->  cenas
```

1. **Geração (Blender headless)** — cada script Python constrói a geometria com a
   biblioteca compartilhada `blender/scripts/lib/common.py` (primitivas: `box`, `cyl`,
   `icosphere`, `strut_between`, `make_terrain`, `value_noise_2d`, `Craters`) e exporta
   GLB (`export_format="GLB", use_selection=True, export_apply=True, export_yup=True`).
2. **Import (Godot headless)** — `Godot --headless --path <proj> --import`
   (obrigatório após qualquer `.glb` novo/alterado; o modo de execução não reimporta).
3. **Runtime** — as cenas de local são finas: um `Node3D` com `world_site.gd` + `site_id`;
   todo o resto vem de dados JSON.

Comandos:

```bash
BL=~/Downloads/Blender/blender-5.2.2-linux-x64/blender
GD=~/Downloads/Godot/Godot_v4.7.2-stable_linux.x86_64
GDPROJ=".../ecos-do-silencio/godot"

$BL --background --python blender/scripts/moon_terrain.py      # gera GLB(s)
$GD --headless --path "$GDPROJ" --import                       # reimporta
xvfb-run -a -s "-screen 0 1280x720x24" \
  env ECOS_SCENE="res://scenes/moon/apollo11.tscn" \
      ECOS_SHOT="/tmp/foto.png" ECOS_CAM="0,1.85,16;0,0,0" \
  $GD --path "$GDPROJ" --rendering-driver opengl3 --resolution 1152x648
```

## Estrutura do projeto

```
ecos-do-silencio/
├── blender/scripts/          # geradores (rodam no Blender, não no jogo)
│   ├── lib/common.py         # primitivas, materiais, UV, export GLB, helpers
│   ├── moon_terrain.py       # terreno lunar; variantes via env ECOS_SEED/ECOS_SUF/ECOS_STYLE
│   ├── mars_terrain.py       # terreno marciano; idem ("b"=planície, "c"=dunas)
│   ├── apollo11.py           # LM Eagle, bandeira, câmera TV, PSEP, LRRR
│   ├── pathfinder.py         # Pathfinder + Sojourner
│   ├── moon_equipment.py     # Surveyor 3, LRV, ALSEP
│   ├── mars_equipment.py     # Viking, MER, Phoenix, InSight, Ingenuity
│   └── hub_models.py         # consoles, telas murais, mesa do hub
├── godot/
│   ├── data/missions/        # TODO o conteúdo educacional (JSON, separado do código)
│   │   ├── sites.json        # locais: spawn, sol, terreno, equipamentos + missões
│   │   └── <id>.json         # dossiês: fatos NASA + narrativa (dramatização marcada)
│   ├── assets/models/        # .glb gerados
│   ├── scenes/               # main_menu, hub, moon/*, mars/* (cenas finas)
│   ├── scripts/world/        # world_site.gd, game_manager.gd (autoload Game), mission_db.gd
│   ├── scenes/player/        # primeira pessoa (CharacterBody3D + câmera + raycast de UI)
│   └── tests/test_runner.gd  # suíte de fumaça (ECOS_TEST=1)
├── docs/                     # este diretório
└── tests/                    # plano de teste por etapa
```

## Decisões técnicas

- **Renderer**: `gl_compatibility` (máquinas modestas); sem pós-processamento pesado.
- **Física**: camadas 1=mundo, 2=jogador, 3=interativo (bit 4). Equipamento usa
  `StaticBody3D` + caixa do AABB e `Area3D` no grupo `interactable` com meta `mission`.
- **Gravidade**: 1,62 m/s² (Lua) e 3,71 m/s² (Marte), setadas por site.
- **Assentamento de equipamentos**: após 2 frames de física, `_settle_equipment()`
  faz raycast (máscara 1, excluindo os RIDs dos próprios equipamentos) e apoia o
  AABB do modelo 2 cm abaixo da superfície — evita flutuar/afundar em qualquer terreno.
- **Conversão de eixo**: Blender (x,y,z) → Godot (x, z, -y); exportador já corrige
  y-up, posições de JSON são em espaço Godot.
- **Dados ≠ lógica**: adicionar um local novo é só JSON + cena fina + (opcional) GLB novo.

## Hooks de desenvolvimento (autoload `Game`)

| Variável         | Efeito                                                                 |
|------------------|------------------------------------------------------------------------|
| `ECOS_TEST=1`    | roda `tests/test_runner.gd` headless e sai com exit code               |
| `ECOS_SCENE=<res>`| inicializa direto numa cena (validação visual)                        |
| `ECOS_SHOT=<png>`| salva screenshot após 3,5 s e encerra                                  |
| `ECOS_CAM="x,y,z;rx,ry,rz"` | reposiciona a câmera (rotação em GRAUS; yaw 0 olha para -Z) |
| `ECOS_DEBUG_EQ=1`| imprime posição/AABB de cada equipamento após assentar                 |

## Geração de variantes de terreno

`moon_terrain.py` e `mars_terrain.py` aceitam variáveis de ambiente:

- `ECOS_SEED` — semente do ruído (padrões: Lua 11, Marte 42);
- `ECOS_SUF` — sufixo do arquivo (`_b` → `moon_b_terrain.glb` + `moon_b_rocks.glb`);
- `ECOS_STYLE` — `a` padrão; Lua `b` = terras altas (relevo ×1,35, mais rochas);
  Marte `b` = planície lisa (Utopia), `c` = dunas acentuadas (Meridiani/Jezero).

sites.json referencia a variante com a chave opcional `"terrain": "moon_b"`;
sem a chave, usa `moon`/`mars` padrão.
