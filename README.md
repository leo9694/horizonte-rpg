# Horizonte RPG

## Arenas 3×3

Escolha **Arena Plana 3×3** ou **Arena das Garças 3×3** com as setas, W/S,
controle ou mouse. Confirme com Enter, A ou clique. Para trocar de cenário,
volte ao menu pela pausa e inicie outra partida.

### Voo em combate

Segure **E** para decolar e continuar subindo. **F** (X no controle) alterna o voo.
No ar, segure **Espaço ou E** (A) para subir e **Ctrl ou Q** (L3) para descer.
Use WASD ou o analógico esquerdo para voar na direção da câmera. Solte os comandos
para pairar ou pressione **G** para cair. Tocar o chão encerra o voo.
No chão, Espaço continua sendo esquiva e Q continua sendo salto.

Planar e pairar são gratuitos e permitem recuperar estamina. Segure **Shift**
(B) enquanto se move para acelerar. A aceleração consome 20 pontos de
estamina por segundo. Ao esgotar a barra, você volta a planar. Solte e
pressione o acelerador novamente para usar a estamina recuperada.

### Voo com o tempo parado

Em qualquer arena, **F4** congela o combate e mantém a física do personagem.
Use WASD para caminhar. Pressione Espaço ou E para decolar. Ao soltar os
comandos no ar, você paira. O voo mantém a respiração e combina a pose de repouso com o pouso.
Braços, pernas, tornozelos e inclinação são ajustados em tempo real.

| Comando | Ação |
| --- | --- |
| Mouse e roda | Olhar ao redor e ajustar a distância da câmera do herói |
| W, A, S, D | Andar ou voar em relação à câmera |
| Espaço ou E | Decolar e subir |
| Ctrl ou Q | Descer e pousar no contato com o solo |
| G | Desligar a sustentação e cair com a gravidade |
| Shift | Acelerar |
| C | Alternar entre o herói e a câmera livre, sem física |
| Alt | Segurar para usar o cursor e clicar no botão de câmera |
| H | Mostrar ou ocultar as instruções |
| F4 ou Esc | Encerrar a exploração e retomar o combate na posição anterior |

A câmera livre deixa o personagem imóvel, inclusive no ar. Ao voltar para o
herói, a velocidade e o estado de voo são preservados. O modo de exploração
usa colisões do chão e dos combatentes. Na Arena das Garças, também considera
a arquitetura de pedra, as estátuas e o relevo. Plantas, bandeiras, água e
ornamentos finos são decorativos. As colisões extras não alteram as partidas.

Para validar, execute godot --headless --fixed-fps 60 -s tools/test_flight.gd.

Na Arena das Garças, F8 pausa o combate e abre o inspetor. Consulte o
[guia do ambiente procedural](procedural_environment/README.md).


O jogo reúne o menu de Arena, o jogador com dois aliados contra três inimigos,
o renascimento em seis segundos e a coleta automática de habilidades. A partida começa
com cinco magias equipadas. O grimório e a barra de combate geram os ícones a partir
do DNA e da arte de `ui/arcana.png`.

No controle Xbox ou 8BitDo, use View para o grimório, LB/RB para categorias, LT/RT
para elementos e L3 para ordenar. O analógico direito troca a magia de comparação
na horizontal e a página na vertical. A confirma, X favorita e B volta. Em combate,
R3 trava a mira, A pula e B esquiva ou corre. Start abre a pausa.

## Jogar

No Windows x64, clone o repositório e abra **Jogar.cmd**. O primeiro uso requer
internet. O inicializador baixa o Godot 4.7.2 oficial, verifica o SHA-256 e o
extrai em %LOCALAPPDATA%\HorizonteRPG. Não é necessário instalar Python.
Pressione Enter no menu. Em caso de problema com Vulkan, execute
Jogar.cmd --opengl no Prompt de Comando.

Com Godot 4.7.2 instalado, inclusive no Linux e macOS, importe project.godot
e pressione F5. Pelo terminal, execute godot --headless --import e depois godot.

O jogo usa o modelo e os clipes da Universal Animation Library de Quaternius
(CC0, veja assets/UAL-license.txt). assets/animations.gd monta as bibliotecas
em memória e vfx/art.gd cria as texturas. Algumas magias, quedas e esquivas
compartilham gestos. Não é necessário obter os pacotes externos da versão
anterior. Os scripts de conversão antigos são opcionais.

## Verificação

Após a importação, rode godot --headless --fixed-fps 60 -s tools/test_arena_match.gd
para testar a Arena. Para medir os tempos de quadro em milissegundos, rode
godot -s tools/medir.gd. A primeira execução pode incluir compilação de shaders.

### Documentação histórica da versão inicial

As instruções de instalação abaixo não se aplicam à Arena atual.

Protótipo de RPG 3D em Godot 4.7.2 com combate em tempo real, seis magias base,
variantes procedurais, fusões e invocações.

![Invocação com carga máxima](testes-vfx/invocacao-carga-maxima.png)

## Como executar

No Windows, abra `Jogar.cmd` para preparar o Godot e iniciar a partida.
Com o Godot 4.7.2 instalado, também é possível abrir `project.godot` e pressionar F5.

O esqueleto do jogador e dos magos é o UAL de Quaternius (CC0).
Os cinco FBX de Human Spellcasting Animations FREE e a biblioteca convertida
`assets/spells/ual_casts.res` ficam em `assets/spells/`. A biblioteca contém
os gestos de Chama, Gelo, Feixe, Trovão e Pulso e três variações para
Invocação (arquivada), Luz e Escuridão. As pernas continuam usando a pose de
locomoção ou voo durante a conjuração.

Para reconstruir a biblioteca após alterar os FBX, execute na raiz do projeto
com o Godot disponível no PATH.

```sh
godot --headless --import
godot --headless -s tools/ual_casts.gd
godot --headless --fixed-fps 60 -s tools/test_ual_casts.gd
```

## Controles

- WASD para andar na direção da câmera. Pressione Shift uma vez para correr e outra para voltar a andar.
- Espaço inicia uma esquiva de 4,6 m na direção de WASD ou para a frente se parado.
  Um segundo toque em até 0,26 s converte a esquiva em salto lateral de 4,2 m.
  A escolhe esquerda e D escolhe direita. Sem direção lateral, o salto vai para a direita.
  Cada rolamento custa 20 dos 100 pontos de stamina da barra verde. Fora da esquiva,
  a barra recupera 30 pontos por segundo. Toque em B com direção ou use Espaço nos
  últimos 0,18 s para emendar outro rolamento. O salto lateral do teclado tem prioridade
  nos primeiros 0,26 s. Esquivar interrompe a canalização.
- Q para saltar. Mova o mouse para olhar e use a roda para aproximar ou afastar.
- Esc libera o cursor. Clique esquerdo na janela para capturar de novo.

A área jogável mede 192 × 192 m. As árvores e montanhas além da borda são decorativas.
A cena world.tscn instancia player.tscn. Selecione Hero para ajustar velocidades,
impulso do salto e sensibilidade da câmera no inspetor.

A licença da UAL está em `assets/UAL-license.txt`.

## Magias

Use os números da fileira superior ou do teclado numérico com Num Lock ativo.
Mire pelo centro da tela. A mira verde indica assistência em um alvo próximo.
É possível andar, correr, saltar e ajustar a direção até o disparo. Uma tecla pressionada
nos últimos 0,23 s do gesto prepara a próxima magia. T cria ou remove três cristais de treino.

| Tecla | Magia | Efeito | Dano | Recarga |
|---|---|---|---|---|
| 1 | Chama | Projétil de fogo | 35 | 1,5 s |
| 2 | Gelo | Projétil rápido | 40 | 1,5 s |
| 3 | Feixe | Atravessa alvos em linha | 60 | 3 s |
| 4 | Trovão | Descarga no chão sob a mira ou o alvo | 75 | 3,5 s |
| 5 | Pulso | Onda em um raio de 6 m | 50 | 4 s |
| 6 | Invocação | Três miniaturas do X Bot | 24 de ataque, 32 de explosão e 36 de cura | 6 s |

## Invocação

O Arcanista usa Raio de luz. O Demolidor corre até o inimigo e explode ao chegar
ou após 3 s de perseguição. O Curandeiro recupera a vida do invocador até o máximo.
Arcanista e Curandeiro agem uma vez e somem 3 s depois. O gesto usa Call1H01_L.
Cada estágio acrescenta um trio à magia original (3, 6, 9, 12, 15) ou uma miniatura
às especializações (1 a 5). A potência total de cada função (×1, ×2, ×4, ×8, ×16)
é dividida entre as miniaturas. A barra de carga mostra a quantidade prevista.
A cor e o padrão do corpo seguem o elemento. Coroas identificam Arcanistas,
espinhos identificam Demolidores e asas com auréola identificam Curandeiros.
O elemento visual de cura ou explosão não acrescenta efeitos de estado.
Use tools/test_summon_charge.gd para testar os grupos e a potência total.

Cada variante invoca uma especialização. O Arcanista recebe uma magia procedural
de alcance, o Demolidor varia em velocidade, dano e raio, e o Curandeiro varia
em cura. Fusões também lançam uma magia secundária. Os inimigos podem invocar
e deixar essas magias como recompensa. O teste está em tools/test_summon.gd.

## Canalização

Toque na tecla para lançar a magia básica ou segure e solte para carregar.
A potência passa de 1× para 2×, 4×, 8× e 16× a cada segundo completo.
Aos 4 s o disparo é automático. A recarga começa no disparo.
A aura acompanha o personagem e a barra indica tempo e potência.

- Chama e Gelo disparam de 1 a 16 projéteis. A área da explosão do último projétil dobra por nível.
- Feixe dobra o dano e a área da seção transversal a cada nível.
- Trovão e Pulso repetem o ataque de 1 a 16 vezes no local do disparo.

Os cinco clipes completos HumanF de Human Spellcasting Animations FREE estão em
assets/spells. Para recriar assets/spells.res use Godot com --headless -s tools/spells.gd.
Futuros alvos devem pertencer ao grupo magic_targets e implementar take_damage(amount).



## Efeitos e desempenho

F3 alterna entre os efeitos completos e o modo leve. O modo leve diminui o número de
partículas, retira as distorções e luzes de impacto e simplifica os cristais em órbita.
A troca vale para os novos efeitos. Para iniciar no modo leve, ative Reduced Effects no
nó Hero/Spells. Para desativar a vibração do trovão, desmarque Camera Shake em Hero.

As 13 texturas de vfx vieram do pacote Human Spellcasting Animations FREE. O arquivo
vfx/visuals.gd reúne os emissores e materiais. Os shaders controlam os símbolos, os rastros,
a refração, as partículas e a vinheta. O componente aura.gd acompanha a carga. Em
magic_fx.gd cada impacto aplica seu dano independentemente da qualidade gráfica.

Consulte [as medições e capturas](testes-vfx/resultado.md).

## Núcleo Arcano e grimório

O primeiro jogo começa com Chama, Gelo, Feixe, Trovão e Pulso. O Núcleo Arcano
fica em (0, 0) no plano XZ. Cada 50 pontos de dano acumulado criam uma magia.
O progresso excedente é mantido. As recompensas ficam juntas num orbe aos pés do núcleo.

- Passe sobre o orbe para coletar automaticamente todas as magias pendentes.
- Tab abre a coleção pela magia mais recente. Use Anterior e Mais para navegar.
- Esc libera o mouse. Clique numa habilidade da barra para abrir a descrição.
- No grimório, escolha a magia e clique em Equipar na tecla desejada.
  Se ela já estiver em outra tecla, as duas trocam de lugar.
- Tab, Esc ou Fechar devolve o controle à câmera.

## DNA das novas magias

Em cada grupo de cinco drops, quatro são variantes de uma magia e um é uma
fusão, em posição aleatória. O progresso do grupo é salvo mesmo se houver
itens no chão. As cinco originais e os códigos anteriores mantêm os efeitos antigos.

| Animação | Formas possíveis |
|---|---|
| Chama | Orbe de lava, Brasa errante, Bomba de cinzas |
| Gelo | Gota de água, Lança de geada, Bola de neve |
| Feixe | Raio de luz, Jato de água, Arco de plasma |
| Trovão | Queda de meteorito, Chuva de granizo, Descarga elétrica |
| Pulso | Onda de lama, Maré alta, Abalo sísmico |

Cada forma aceita dois efeitos compatíveis. A zona persistente volta a testar quem está no
solo. A combustão acompanha os alvos acertados. Dispersão atinge um raio maior,
reverberação repete o golpe após um intervalo, concentração dá bônus no centro
e salto busca outro alvo que ainda não foi atingido. Esse efeito é aplicado uma vez por
conjuração, no último impacto de uma rajada.

A massa do material e a força aumentam o dano, mas também o custo em tempo.
Aumentar o raio distribui o dano por uma área maior e reduz o dano por alvo, mantendo
os demais genes iguais. A paleta, o formato e os efeitos dependem do material.
A carga máxima leva entre 2 e 4 segundos. Confira os valores individuais no grimório.

## Efeitos elementais e fusões de variantes

Use T para criar três cristais de treino com 500 PV. Os dois laterais patrulham
a área. O nome e a duração dos efeitos aparecem sobre o alvo. O núcleo é
um objeto de coleta fixo e continua registrando o dano dos ataques.

- Lama, neve, choque e terra reduzem o movimento.
- Fogo causa queimadura a cada meio segundo. Lava também desacelera.
  Meteoritos também deixam o alvo vulnerável.
- Água e Pulso afastam o alvo do conjurador.
- Gelo e granizo imobilizam o alvo e aumentam o dano recebido.
- Luz aumenta o dano recebido. Plasma e cinzas combinam exposição e lentidão.

A intensidade e a duração vêm do DNA. Cada componente afeta cada alvo uma
vez por conjuração. Reaplicar o mesmo elemento conserva a maior intensidade
e a maior duração restante. Entre lentidões ou vulnerabilidades simultâneas,
vale a mais forte. O movimento volta ao normal quando o efeito termina.

Cada nova fusão usa duas variantes compatíveis, com formas, cores, atributos,
efeitos e códigos próprios. O primeiro componente escala até 16× e o segundo
até 4×. A animação é a do primeiro. Fusões anteriores mantêm as formas originais.

Tab abre o grimório. Zerar grimório pede confirmação antes de apagar as magias
coletadas e restaurar as teclas de 1 a 6. O progresso do núcleo e os itens no chão
continuam disponíveis. A operação confirmada é salva imediatamente.

O arquivo local user://spellbook_v1.cfg guarda a coleção. Os testes usam dados
separados. Execute com --headless --fixed-fps 60 -s tools/test_elements.gd para
testar estados e reset, tools/test_variants.gd para a distribuição e os ataques e
tools/test_dna.gd para compatibilidade com os códigos antigos.

## Combate contra os Y Bots

Você e dois aliados azuis enfrentam três magos vermelhos em uma arena contínua.
O combate começa quando você anda ou conjura uma magia. Não há fogo amigo.
R3 seleciona apenas adversários. Ao morrer o alvo, a mira passa para o inimigo vivo mais próximo do jogador. Sem inimigos vivos, a mira fica livre. Os círculos vermelhos avisam onde os ataques
inimigos vão atingir. O grimório pausa a partida até ser fechado.

Cada mago tem 240 PV e duas magias de gestos diferentes, sorteadas entre variantes
e fusões. O mago escolhe entre elas conforme a distância e a recarga.
Ele se aproxima para usar pulsos e mantém distância para feixes e trovões.
A aura e o multiplicador mostram a carga, até ×16. A mira trava pouco antes
do disparo. Se perceber um ataque, ele pode abandonar uma carga inicial e
esquivar após 0,16 a 0,32 s. A esquiva leva de 2,6 a 4 s para recarregar.
O Y Bot usa
as mesmas animações de movimento e conjuração do herói, adaptadas ao seu esqueleto.
O congelamento interrompe a preparação. Os dois lados recebem efeitos elementais.

O herói tem 450 PV e recupera 12 PV por meio segundo após 8 segundos sem dano
e sem efeitos ativos. Cada participante do 3x3 retorna 6 segundos após a própria morte.
A luta continua durante a espera. O herói mantém 3 segundos de proteção ao voltar.

Ao terminar a animação de morte, cada inimigo deixa uma das suas duas magias na posição em que caiu.
Passe a até 1,2 m do orbe para coletar a magia automaticamente. Use Tab para ver a magia com o mesmo DNA,
atributos e efeitos do inimigo. Cada esfera de inimigo dura 60 segundos de jogo. O tempo restante é salvo com
a coleção e aparece sobre a esfera nos 10 segundos finais. O grimório pausa o tempo.
O herói e as IAs executam Dying durante os 6 segundos de espera. A animação local usa assets/Dying.fbx do Mixamo.

Para gerar as bibliotecas do Y Bot passe -- --ybot aos scripts tools/retarget.gd e
tools/spells.gd. Para testar o combate use --headless --fixed-fps 60 -s tools/test_arena.gd
ou tools/test_loot.gd. Os testes usam salvamentos separados.
Use tools/test_ai.gd para testar alcance, esquiva e canalização e tools/test_push.gd
para conferir o deslocamento por impacto a 30, 60 e 120 Hz.
Use tools/test_dash.gd para verificar esquiva, salto lateral e expiração das esferas.
