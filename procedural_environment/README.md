# Arena das Garças · Solar Sanctuary

A cena heron_match.tscn herda arena_match.tscn. O nó Scenery usa sanctuary.gd em vez do campo gramado. O terreno visível foi substituído por placas de mármore sobre uma colisão cilíndrica plana. Os seis pontos iniciais, as equipes e os tempos de renascimento vêm da partida original. No campo novo, a IA consulta o raio de 22 m ao planejar recuos e o jogador e os rivais têm suas posições limitadas após o deslocamento. A câmera encurta o braço antes da arquibancada. Não há colisões por flor ou aduela.

## Inspeção durante a partida

| Tecla | Ação |
| --- | --- |
| F8 | Pausar para inspecionar ou retomar o combate |
| V | Alternar panorama, topo, órbita, câmera livre e visão do jogador |
| WASD, Q, E e botão direito | Mover, descer, subir e olhar no modo livre |
| C, F, L | Mostrar limite lógico, aramado quando disponível e camadas de detalhe próxima e distante |
| Tab, B, R | Selecionar componente, fixar sua seed e sortear nova variação do componente desbloqueado |
| N | Trocar a seed global respeitando os bloqueios |
| G | Alternar LOW, MEDIUM e HIGH |
| F5, F6, Home | Gravar em user://solar_sanctuary.tres, recarregar ou restaurar os padrões em memória |
| F7 | Encerrar a partida atual e iniciar uma partida na Arena Plana |

Para tornar a restauração permanente, use Home e depois F5. A geração é síncrona ao entrar pela primeira vez e ao solicitar variações. O cache retém uma versão de cada parte. O painel mede o quadro de inspeção, com combate pausado. O contador de primitivas inclui instâncias e passagens de renderização. O indicador de memória refere-se ao uso de vídeo informado pelo Godot.

## Estrutura e extensão

1. O recurso preset.gd define o preset, o ângulo de arquibancadas, o vento e as sequências pseudoaleatórias independentes. Acrescente uma chave em PARTS para um novo gerador.
2. Crie uma classe que estenda geometry.gd. Monte os lotes com setores, curvas cúbicas, perfis, tubos e superfícies. Use frame para colocar peças locais. Consuma apenas o gerador aleatório entregue ao componente.
3. Em sanctuary.gd, adicione um ramo em batches. Retorne pares de ArrayMesh ou MultiMesh e índice de material. Os índices 0 a 5 correspondem a pedra, metal, tecido, vegetação, água e rocha. Inclua na chave do cache quaisquer novos parâmetros que afetem a malha.
4. Mantenha a geometria de colisão independente da arte. Ao mudar o raio, revise a margem de câmera, o limite de combate, a colisão e a distribuição radial em conjunto.

O piso e o mosaico ficam em sanctuary_floor.gd. architecture.gd produz as arquibancadas e os arcos. herons.gd espelha os perfis das garças. valley.gd gera relevo, flora e quedas de água. Os shaders usam ruído calculado no carregamento. As folhas e flores são instanciadas, com copas agrupadas por setores. O detalhe varia conforme o perfil e a camada de profundidade. O modo L mostra essas camadas, não uma medida de custo da GPU.

## Testes na raiz do projeto

~~~sh
godot --headless --import
godot --headless --fixed-fps 60 -s tools/test_herons.gd
godot --headless --fixed-fps 60 -s tools/test_arena_match.gd
godot --headless --fixed-fps 60 -s tools/test_arena_match.gd -- --garcas
godot -s tools/medir.gd -- --garcas MEDIUM
godot --fixed-fps 60 -s tools/look.gd
~~~

O último comando salva capturas em ../.engine. O benchmark abre uma janela de 1280×720 e mede 6,5 segundos de combate depois de quatro quadros iniciais. Os ataques sorteados variam. Use LOW ou HIGH no lugar de MEDIUM para comparar.
