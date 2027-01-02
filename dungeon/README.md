# Catacumbas do Vale Perdido

Abra o jogo pelo lançador habitual e escolha o terceiro destino. A cena é `res://dungeon/vale.tscn`. Ela reaproveita o herói, a movimentação, o voo e o grimório temporário das partidas. A dungeon não precisa de modelos, imagens ou texturas de ambiente externos.

## Exploração

- A praça 0 fica ao sul. A saída esquerda leva às criptas e a direita leva à caverna.
- A ponte de pedra une as salas 12 e 28. O templo fica na ilha 30. O Mausoléu das Três Maldições (18) fica ao norte e recebe as rotas 17 e 32.
- M abre e fecha o mapa geral sem pausar a partida. Esc também fecha o mapa. Salas secretas aparecem nos dois mapas após a descoberta.
- F8 abre o painel de exploração e pausa o personagem. Clique em uma sala para viajar ou use F8 para fechar. As áreas em verde representam os pisos previstos. Os obstáculos desenhados sobre os pisos são aproximações das formas físicas das salas já carregadas.
- O painel permite mudar a seed e os parâmetros visuais. Use **Aplicar e reconstruir** para voltar à praça com os parâmetros escolhidos. A seed inicial é 1. As mudanças no painel duram até sair da cena.
- F4 abre a exploração com tempo parado. C alterna a câmera livre e F4 restaura o herói. O painel F8 também tem um botão para entrar diretamente na câmera livre.
- P abre a pausa e permite voltar ao menu. Uma queda abaixo da garganta devolve o personagem à última sala visitada.

## Varkhoss

Entre pela sala 17 ou 32 e avance seis metros no mausoléu. Enter pula a apresentação. Os três braços podem disparar juntos a até 48 m desde a primeira fase. A movimentação acelera e os intervalos entre salvas diminuem a partir de 70% de vida e abaixo de 35%. O círculo colorido marca a mira antes do disparo. Após a vitória, recolha o orbe deixado no chão. Como o grimório da dungeon, a vitória e o saque valem para a expedição atual. Gerar outro mapa inicia outra expedição.

Para testar, abra **F8 → Varkhoss → Ir ao covil**. Abra o painel novamente para trocar as habilidades, visualizar articulações, testar animações ou forçar uma fase. O seletor de nível vale ao gerar o chefe novamente. O botão de reinício preserva o limite de uma recompensa por expedição.

## Arquitetura

| Arquivo | Responsabilidade |
| --- | --- |
| `layout.gd` | Grafo, composição espacial dirigida, sub-seeds, elevações, entradas, curvas e validação |
| `world.gd`, `vale.tscn` | Integração, fila por distância, orçamento de instalação, cache, colisões e câmera |
| `kit.gd` | Primitivas e perfis sobre os lotes de geometria de `procedural_environment/geometry.gd` |
| `relics.gd` | Arquitetura funerária, objetos e escultura |
| `cave.gd`, `lake.gd` | Geologia, hidrografia, flora, pontes naturais e templo |
| `builder.gd` | Salas e conexões, incluindo pontes construídas, passagens e escadas |
| `atmosphere.gd`, `scatter.gd` | Luzes e partículas por proximidade, cascalho em MultiMesh |
| `wash.gdshader`, `contact.gdshader`, `mist.gdshader` | Pigmento, água, emissão, vento, sombras de contato e névoa |
| `debug.gd` | Inspeção, conexões, colisões, navegação, controles de geração e métricas |

As opções de `Layout.DEFAULTS` podem ser sobrescritas no dicionário exportado `layout_options`. O conjunto de posições é finito e dirigido. Os números de salas e ligações dependem da disponibilidade de nós e de conexões compatíveis. Configurações incompatíveis com o espaço livre podem ser rejeitadas. O lago e o invólucro distante usam a escala da composição original.

Para integrar encontros, use `map.find_room(id)` e os campos `encounters`, `reward`, `boss_spawn`, `difficulty` e `sub.encounters`. O mobiliário, os baús e os pontos de descanso são cenográficos. A navegação é validada para o personagem, sem malha de busca de caminhos para IA.

A geração de lotes usa até duas tarefas de trabalho. A criação dos nós e a instalação das malhas acontecem na thread principal. A sala de destino é construída imediatamente ao teletransportar. O orçamento é verificado entre setores e não interrompe uma instalação em andamento. A ocultação combina descarregamento, alcance, frustum da engine e ocultação do lago em interiores fechados. Não há pré-cálculo de visibilidade por portal.

## Verificação

Execute na raiz com Godot 4.7.2. Os scripts visuais gravam em `../.engine/`.

```sh
godot --headless --import
godot --headless -s dungeon/validate.gd
godot --headless --fixed-fps 60 -s tools/test_varkhoss.gd
godot --headless --fixed-fps 60 -s dungeon/traverse.gd -- 1
godot --headless --fixed-fps 60 -s dungeon/walk.gd
godot --windowed --resolution 1280x720 -s dungeon/shots.gd
godot --windowed --resolution 1280x720 -s dungeon/benchmark.gd
```

- `validate.gd` verifica 100 grafos e repete a geração de malhas de quatro setores com e sem decoração.
- `traverse.gd` amostra as conexões com a cápsula de 1,80 m, verifica as entradas por expansão em uma grade de 68 cm e compara as bases de volumes de decoração com os pisos. Não verifica cada vértice de cada adereço.
- `walk.gd` aciona o movimento real do personagem na ponte de pedra, numa passarela e numa conexão com escadas.
- `benchmark.gd` abre o menu, entra na dungeon, gira a câmera por 200 quadros em quatro locais, desloca o herói ao longo da ponte por 370 quadros e verifica o painel, a câmera livre e a regeneração. O tempo inicial começa na regeneração do mapa e não inclui a abertura do Godot ou a primeira importação dos recursos.
