# ECOS DO SILÊNCIO — Exploradores Esquecidos

Simulação 3D educacional dos equipamentos históricos da NASA na **Lua** e em **Marte**.
Você é um astronauta-arqueólogo visitando as naves e sondas que ficaram para trás:
do módulo Eagle da Apollo 11 ao helicóptero Ingenuity com o rotor quebrado.

## O que há de novo (atualização mais recente)

| Recurso | O que muda |
|---|---|
| **Menu inicial espacial** | Cena lunar 3D com Terra, estrelas e rover no lugar da tela preta |
| **Central de comando** | Globos da Lua e de Marte, telas de telemetria ao vivo, letreiros e feixe de projeção |
| **Mesa de missões** | [E] na mesa central abre mapa e objetivos de cada local (Todos / Lua / Marte) |
| **Carro espacial drável** | [E] entra, W/S acelera/freia, A/D dirige, [E] sai em pé ao lado; mais rápido que andar |
| **Animação de chegada** | O explorador se levanta ao pisar na Lua ou em Marte |
| **Sem bolas na borda** | Parede invisível sutil antes do limite do mapa; nada de cair no vazio |
| **Equipamentos com E** | Todos os 27 equipamentos dos 13 locais abrem o dossiê corretamente |
| **Ícone e atalho de app** | Ícone do foguete lunar + lançador na área de trabalho |

## Conteúdo

- **13 locais exploráveis** em primeira pessoa (7 lunares, 6 marcianos)
- **19 dossiês educacionais** com fatos de fontes NASA e narrativa dramatizada separada
- **Gravidade real** de cada mundo: 1,62 m/s² na Lua, 3,71 m/s² em Marte
- **Nada de combate ou sobrevivência** — exploração, leitura e registro
- Modelos 3D estilizados gerados proceduralmente (Blender), equipamentos no estado real em que foram deixados (Surveyor 3 sem câmera e sem pá; Ingenuity com lâmina danificada; ALSEP desligado desde 1977)

## Como rodar

Requisitos: Godot 4.7 (binário local, ex. `~/Downloads/Godot/Godot_v4.7.2-stable_linux.x86_64`).

```bash
cd ecos-do-silencio/godot
~/Downloads/Godot/Godot_v4.7.2-stable_linux.x86_64 --path .
```

Ou use o atalho `ecos-do-silencio.desktop` criado na área de trabalho.

## Controles

| Tecla | Ação |
|---|---|
| WASD | mover |
| Mouse | olhar |
| E | interagir com equipamento / entrar e sair do carro espacial |
| M | mapa |
| TAB | diário da expedição |
| ESPAÇO | saltar |
| ESC | pausa |

## Fluxo

1. **Menu** → Iniciar Expedição
2. **Centro de Operações** (hub) → console da Lua, console de Marte ou mapa
3. Explore cada local, aproxime-se dos equipamentos e pressione **E** para abrir o dossiê
4. Na mesa central ([E]), veja mapas, fotos e objetivos de cada local

## Estrutura

- `godot/` — projeto Godot (cenas, scripts, modelos, dados)
- `blender/scripts/` — scripts geradores dos modelos 3D
- `docs/` — fontes científicas, status de implementação, arquitetura

## Fontes

Dados baseados em fontes oficiais da NASA: nssdc.gsfc.nasa.gov, history.nasa.gov/alsj, nasa.gov, mars.nasa.gov, jpl.nasa.gov. Veja `docs/scientific_sources.md`.

> Simulação educacional. Não é um jogo de combate nem de sobrevivência.
