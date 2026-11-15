# Status de implementação — ECOS DO SILÊNCIO

Última atualização: ETAPA 3 concluída (expansão de equipamentos e locais).

Resumo rápido: **13 locais exploráveis (7 lunares, 6 marcianos), 19 dossiês educacionais,
77/77 testes de fumaça passando.**

## ETAPA 1 — Inspeção e fundações — ✔ CONCLUÍDA

| Criado/gerado | Testado | Resultado |
|---|---|---|
| Estrutura do projeto Godot 4.7 (`gl_compatibility`), pipeline Blender→GLB | import headless, carregamento de GLB | OK |
| Biblioteca de geração `blender/scripts/lib/common.py` | primitivas, UV, export | OK |

## ETAPA 2 — MVP — ✔ CONCLUÍDA (commit `7e5735b`)

| Criado/gerado | Testado | Resultado |
|---|---|---|
| Menu principal, hub (Centro de Operações), jogador 1ª pessoa | smoke tests 22/22 | PASS |
| Apollo 11 (LM Eagle, EASEP, PSEP, LRRR, bandeira, câmera TV) | cena, interação, física | PASS |
| Mars Pathfinder (base + Sojourner) | cena, interação, física | PASS |
| Terrenos lunar/marciano, estrelas, gravidades 1,62/3,71 m/s² | movimento e pulo | PASS |
| 7 dossiês (apollo11_* e pathfinder/sojourner) | carregamento MissionDB | PASS |

Bugs corrigidos nesta etapa: ordem de faces no UV do `box` (faces reais são
`[x-,x+,y-,y+,z-,z+]`), estrelas precisando de `albedo_texture` em material unshaded,
textura de terreno escurecida, rochas suavizadas, bias de sombra, assentamento de
equipamentos por raycast, ordem do botão CONTINUAR no menu.

## ETAPA 3 — Expansão de equipamentos e locais — ✔ CONCLUÍDA (commit `135b858`)

**Modelos gerados (8 GLB novos):**

| Modelo | Observação de precisão | Validado visualmente |
|---|---|---|
| `surveyor3.glb` | **sem** câmera de TV e **sem** pá — mastro vazio com base e cabo (removidos pela Apollo 12) | ✔ |
| `apollo_lrv.glb` | rodas de malha com chevrons, T-handle, GCTA, HGA guarda-chuva, palete traseiro | ✔ (A15/16/17) |
| `alsep_station.glb` | estação central + RTG com aletas + HGA guarda-chuva + sismômetro + magnetômetro + cabos | ✔ |
| `viking_lander.glb` | corpo hexagonal, asas solares, braço coletor, 2 câmeras em mastro | ✔ (V1 e V2) |
| `mer_rover.glb` | 6 rodas rocker-bogie, mastro do Pancam, braço IDD, painéis em asas | ✔ (Spirit e Opportunity) |
| `phoenix.glb` | 2 painéis horizontais grandes, braço com pá tocando o solo, mastro meteorológico, TEGA | ✔ |
| `insight.glb` | 2 painéis circulares, SEIS com domo + escudo de vento + cabo, HP3 no solo, braço com garra | ✔ |
| `ingenuity.glb` | 2 rotores contrarrotativos com **lâmina danificada** (ponta quebrada e dobrada), 4 pernas, painel | ✔ |

**Variantes de terreno (3 pares GLB novos):** `moon_b` (seed 12, terras altas ×1,35,
mais rochas), `mars_b` (seed 76, planície lisa), `mars_c` (seed 88, dunas acentuadas,
tom mais claro). Parametrizáveis por `ECOS_SEED`/`ECOS_SUF`/`ECOS_STYLE`.

**Locais novos (11 cenas finas):** apollo12_surveyor3, apollo15, apollo16, apollo17,
viking1, viking2, spirit, opportunity, phoenix, insight, ingenuity.

**Dossiês novos (16):** apollo12_lm, surveyor3, apollo15_lm, apollo16_lm, apollo17_lm,
lrv_apollo15/16/17, alsep, viking1, viking2, spirit, opportunity, phoenix, insight,
ingenuity — todos com fatos de fontes NASA registrados em `docs/scientific_sources.md`.

**Correções de precisão no sites.json:** `apollo11_psep` → `alsep_station` nos locais
Apollo 12/15/16/17; LRRR **removido** da Apollo 17 (refletores laser foram apenas
Apollo 11, 14 e 15); chave `terrain` nos 6 locais com variante.

**Testes:** suíte estendida automaticamente para os 13 sites — **77/77 PASS**
(`/tmp/opencode/test_run6.log`, TEST_EXIT=0): carregamento, jogador, interativos,
terreno, apoio no solo, gravidades e física de movimento/pulo.

**Screenshots de validação (xvfb):** hub, apollo11, apollo12_surveyor3, apollo15,
apollo16, apollo17, pathfinder, viking1, viking2, spirit, opportunity, phoenix,
insight, ingenuity — todos com equipamentos assentados e identificação visual correta.

## Pendente / ETAPA 4+ (polimento)

- [ ] Áudio: passos, vento marciano ambiente, "beep" de interface
- [ ] Pegadas do jogador no regolito (decalques)
- [ ] Terra no céu lunar (esfera iluminada correta na direção do Sol)
- [ ] Partículas de poeira ao andar (Marte) e moagem do LRV
- [ ] Menu do hub listando os 13 locais com descrição (hoje: consoles lua/marte + mapa)
- [ ] Sombra de contato melhorada para equipamentos pequenos (Ingenuity)
- [ ] Texto final da expedição (resumo no diário)

## Defeitos conhecidos aceitos

- Padrão "quilt" (moiré) sutil no terreno em distâncias médias — aceito no MVP,
  reduzido com ruído fino de 5 oitavas.
- Importador do Godot clareia levemente albedo/emissão — compensado nos tons.
- Ingenuity pode ficar parcialmente oculto por dunas em ângulos baixos (site tem
  12 m de spawn; a caminhada revela o equipamento).
