# Fontes científicas — ECOS DO SILÊNCIO

Regra do projeto: **todo fato apresentado no jogo vem de fontes NASA (páginas de missão,
NSSDC/JPL, Apollo Lunar Surface Journal)**. O texto de "narrativa" dos dossiês é uma
fala dramatizada em primeira pessoa — está rotulado na interface como ficção/ambientação
e nunca contém fatos exclusivos: os fatos vivem nos campos `purpose`, `operation`,
`discoveries`, `end_of_mission`, `current_state` e `curiosities`.

Distâncias entre equipamentos nos locais foram **comprimidas para jogabilidade**
(e.g. Apollo 12 pousou a ~163 m da Surveyor 3; no jogo ficam a poucos metros).
Isso é decisão de design, não afirmação histórica.

## Lua

| Item | Fatos usados | Fonte |
|------|--------------|-------|
| Apollo 11 (LM Eagle, EASEP, PSEP, LRRR, bandeira, câmera TV) | pouso 20/07/1969; 21h36 na superfície; EVA 2h31; 21,5 kg; estágio de descida abandonado | [Apollo program](https://www.nasa.gov/the-apollo-program/), [NSSDC Apollo 11](https://nssdc.gsfc.nasa.gov/planetary/lunar/apollo_11.html), [ALSJ A11](https://history.nasa.gov/alsj/a11/a11.html) |
| Apollo 12 (LM Intrepid, ALSEP) | pouso 19/11/1969 em Oceanus Procellarum; 2 EVAs (7h45); 34,4 kg; pouso a ~163 m da Surveyor 3; 2 raios no Saturn V na decolagem | [ALSJ A12](https://history.nasa.gov/alsj/a12/a12.html) |
| Surveyor 3 | pousou 20/04/1967; quicou 2× (reativação do motor por reflexão do radar); ~6.300 imagens; última transmissão 04/05/1967; câmera de TV e pá **removidas pela Apollo 12 em nov/1969** e trazidas à Terra (câmera hoje no Smithsonian); sobrevivência de microrganismos é resultado **contestado** | [NSSDC Surveyor 3 (1967-035A)](https://nssdc.gsfc.nasa.gov/nmc/spacecraft/display.action?id=1967-035A), [ALSJ A12](https://history.nasa.gov/alsj/a12/a12.html) |
| Apollo 15 (LM Falcon, LRV-1, ALSEP, LRRR) | pouso 30/07/1971 Hadley-Apennine; 3 EVAs (18h33); LRV 27,9 km; 77 kg; Genesis Rock; experimento martelo+pena (Galileu) | [ALSJ A15](https://history.nasa.gov/alsj/a15/a15.html) |
| Apollo 16 (LM Orion, LRV-2, ALSEP) | pouso 21/04/1972 Descartes (única missão em terras altas); LRV 26,6 km; 95,7 kg; origem por impacto (não vulcânica); foto da família de Duke deixada no solo | [ALSJ A16](https://history.nasa.gov/alsj/a16/a16.html) |
| Apollo 17 (LM Challenger, LRV-3, ALSEP) | pouso 11/12/1972 Taurus-Littrow; decolagem noturna (07/12/1972); LRV 35,7 km (recorde, ~18 km/h); solo laranja na cratera Shorty; 110,5 kg; Cernan último humano na Lua (14/12/1972) | [ALSJ A17](https://history.nasa.gov/alsj/a17/a17.html) |
| LRV (genérico) | ~210 kg; 4 rodas de malha com chevrons de titânio, 1 motor de 0,25 hp por roda; dobra no LM; câmera TV comandada da Terra; 3 unidades (A15/16/17), todas abandonadas ~100 m do LM | [ALSJ](https://history.nasa.gov/alsj/), [NASA Apollo program](https://www.nasa.gov/the-apollo-program/) |
| ALSEP | 5 estações (A12/14/15/16/17) + EASEP (A11); RTG SNAP-27 (Pu-238, ~63 W el.); ~12.000 eventos sísmicos; sem campo magnético global; **desligadas em 30/09/1977 por corte de orçamento** (não por falha) | [ALSJ](https://history.nasa.gov/alsj/), [NASA Apollo program](https://www.nasa.gov/the-apollo-program/) |

Física do jogo: gravidade lunar 1,62 m/s² (NASAfacts), sem atmosfera relevante
(céu negro com estrelas), sombras duras.

## Marte

| Item | Fatos usados | Fonte |
|------|--------------|-------|
| Mars Pathfinder + Sojourner | pouso 04/07/1997 em Ares Vallis (airbags); primeiro rover em Marte; ~83 dias de operação do lander | [NSSDC Pathfinder](https://nssdc.gsfc.nasa.gov/planetary/mars_pathfinder.html) |
| Viking 1 | lançamento 20/08/1975; pouso 20/07/1976 Chryse Planitia (adiado do 4 de julho); 3 experimentos de biologia + GC-MS; resultado de "liberação marcada" positivo inicial sem orgânicos — inconclusivo; silêncio em 13/11/1982 após comando com erro humano; batizada Thomas Mutch Memorial Station | [NSSDC Viking 1 Lander (1975-075C)](https://nssdc.gsfc.nasa.gov/nmc/spacecraft/display.action?id=1975-075C), [JPL Viking 1](https://mars.nasa.gov/programmissions/missions/past/viking1/) |
| Viking 2 | pouso 03/09/1976 Utopia Planitia; geada de água fotografada (1979); fim em 11/04/1980 (falha no carregador); sismômetro: 1 evento candidato em toda a missão | [NSSDC Viking 2 Lander (1975-112C)](https://nssdc.gsfc.nasa.gov/nmc/spacecraft/display.action?id=1975-112C), [JPL Viking 2](https://mars.nasa.gov/programmissions/missions/past/viking2/) |
| Spirit (MER-A) | pouso 04/01/2004 Gusev (airbags); projeto 90 sóis/600 m; 7,73 km; sílica em Home Plate (fontes termais), carbonatos em Comanche; roda dianteira travada (2006); presa em "Troy" (2009); última transmissão 22/03/2010; fim declarado 25/05/2011 | [Mars Rovers](https://mars.nasa.gov/mer/), [NSSDC Spirit (2003-027A)](https://nssdc.gsfc.nasa.gov/nmc/spacecraft/display.action?id=2003-027A) |
| Opportunity (MER-B) | pouso 25/01/2004 Meridiani; 5.111 sóis (~14,5 anos); 45,16 km (recorde por anos); blueberries de hematóita, jarosita, gipsita em Endeavour; maratona 42,195 km (2015); tempestade global 2018; última transmissão 10/06/2018; fim declarado 13/02/2019 | [Mars Rovers](https://mars.nasa.gov/mer/), [NSSDC Opportunity (2003-032A)](https://nssdc.gsfc.nasa.gov/nmc/spacecraft/display.action?id=2003-032A) |
| Phoenix | pouso 25/05/2008 Vastitas Borealis (paraquedas + retrofoguetes, primeiro desde as Viking); gelo de água exposto que sublimou (prova visual); percloratos e CaCO3; neve observada por lidar; última transmissão 02/11/2008 (~2 meses além do projeto) | [NSSDC Phoenix (2007-034A)](https://nssdc.gsfc.nasa.gov/nmc/spacecraft/display.action?id=2007-034A), [NASA Phoenix](https://science.nasa.gov/mission/phoenix/) |
| InSight | pouso 26/11/2018 Elysium Planitia; >1.300 marsquakes; maior M4,7 em 05/05/2022; núcleo líquido r~1.830 km; HP3 "toupeira" não penetrou (500+ golpes, abandonada 2021); última transmissão 15/12/2022, fim declarado 21/12/2022 | [NASA InSight](https://mars.nasa.gov/insight/), [NSSDC InSight (2018-042A)](https://nssdc.gsfc.nasa.gov/nmc/spacecraft/display.action?id=2018-042A) |
| Ingenuity | 1,8 kg; rotores contrarrotativos 1,2 m a ~2.400 rpm; primeiro voo motorizado em outro planeta 19/04/2021 (39 s, 3,9 m); 72 voos, ~17 km, ~128 min; tecido do Wright Flyer de 1903 a bordo; lâminas danificadas no pouso do voo 72 (**18/01/2024**); fim anunciado 25/01/2024; restinga batizada Valinor Hills | [Mars Helicopter](https://mars.nasa.gov/mars2020/mission/helicopter/), [NSSDC Mars 2020 (2020-065A)](https://nssdc.gsfc.nasa.gov/nmc/spacecraft/display.action?id=2020-065A) |

Física do jogo: gravidade marciana 3,71 m/s²; céu rosado (espalhamento de poeira),
névoa fina, sol ~40% do tamanho visto da Terra.

## Modelos

Os modelos 3D são **representações estilizadas de baixa contagem de polígonos**
geradas proceduralmente. Proporções-chave foram respeitadas (LM ~7 m de altura;
LRV 2,3 m de bitola; MER ~1,6 m de comprimento; Ingenuity 0,49 m de corpo), mas
nenhum modelo é réplica técnica. Nenhum equipamento é exibido operando: todos
aparecem no estado em que foram deixados — isso inclui:

- Surveyor 3 **sem** câmera de TV e **sem** pá (removidas pela Apollo 12);
- LRVs parados sem ocupantes, com baterias esgotadas;
- ALSEP como estrutura estática (desligada desde 1977);
- Ingenuity com lâmina de rotor danificada (pouso final, 18/01/2024).

## Atualização

Quando um fato for adicionado/corrigido, atualize o dossiê em `godot/data/missions/`
e registre a fonte nesta tabela. Fatos só de fontes NASA/JPL/NSSDC/ALSJ.
