# ECOS DO SILÊNCIO — Exploradores Esquecidos

Simulação 3D educacional dos equipamentos históricos da NASA na **Lua** e em **Marte**.
Você é um astronauta-arqueólogo visitando as naves e sondas que ficaram para trás:
do módulo Eagle da Apollo 11 ao helicóptero Ingenuity com o rotor quebrado.

- **13 locais exploráveis** em primeira pessoa (7 lunares, 6 marcianos)
- **19 dossiês educacionais** com fatos de fontes NASA e narrativa dramatizada separada
- **Gravidade real** de cada mundo: 1,62 m/s² na Lua, 3,71 m/s² em Marte
- **Nada de combate ou sobrevivência** — exploração, leitura e registro
- Modelos 3D estilizados gerados proceduralmente (Blender), equipamentos no estado
  real em que foram deixados (Surveyor 3 sem câmera e sem pá; Ingenuity com lâmina
  danificada; ALSEP desligado desde 1977)

## Como rodar

Requisitos: Godot 4.7 (binário local, ex. `~/Downloads/Godot/Godot_v4.7.2-stable_linux.x86_64`).

```bash
cd ecos-do-silencio/godot
~/Downloads/Godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

## Controles

| Tecla | Ação |
|---|---|
| WASD | mover |
| Mouse | olhar |
| E | interagir com equipamento |
| M | mapa |
| TAB | diário da expedição |
| ESPAÇO | saltar (baixo no mundo real, mais baixo ainda na Lua) |
| ESC | pausa |

## Fluxo

1. **Menu** → Iniciar Expedição
2. **Centro de Operações** (hub) → console da Lua, console de Marte ou mapa
3. Explore cada local, aproxime-se dos equipamentos e pressione **E** para abrir o dossiê
4. O diário registra os locais visitados e as descobertas

## Locais incluídos

**Lua:** Apollo 11 (Base da Tranquilidade), Apollo 12 + Surveyor 3, Apollo 15
(Hadley-Apennine), Apollo 16 (Descartes), Apollo 17 (Taurus-Littrow)

**Marte:** Pathfinder + Sojourner (Ares Vallis), Viking 1 (Chryse), Viking 2 (Utopia),
Spirit (Gusev), Opportunity (Meridiani), Phoenix (Vastitas Borealis), InSight (Elysium),
Ingenuity (Jezero)

## Para desenvolvedores

- `docs/architecture.md` — pipeline Blender→GLB→Godot, convenções, hooks de teste
- `docs/scientific_sources.md` — tabela de fatos × fontes NASA (regra do projeto)
- `docs/implementation_status.md` — relatório por etapa (criado/gerado/testado/faltando)
- Testes: `ECOS_TEST=1 godot --headless --path .` (77 verificações)
- Screenshots de validação: `ECOS_SCENE=... ECOS_SHOT=... ECOS_CAM=...` (ver docs)
