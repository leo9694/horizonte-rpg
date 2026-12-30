# Testes de efeitos no Godot 4.7.2

Amostra local com Intel UHD Graphics, OpenGL Compatibility, 1280 × 720 e VSync desativado.
A simulação avançou a 1/60 s por quadro. Medimos o intervalo de relógio entre quadros.
Cada linha inclui o mundo e o personagem. As magias foram disparadas com potência 16×.
A linha da aura cobre os primeiros 112 quadros da carga. Os 25 testes de dano de cada
modo usam um alvo de vida ilimitada e conferem a quantidade de acertos e o dano total.

| Cena | Pico de chamadas antes → depois | Mediana em ms antes → depois | P95 em ms antes → depois |
|---|---:|---:|---:|
| Repouso | 42 → 42 | 4,76 → 5,59 | 22,10 → 21,68 |
| Canalização | 94 → 56 | 6,23 → 5,53 | 21,87 → 20,93 |
| Fogo | 296 → 104 | 8,12 → 6,25 | 15,30 → 19,68 |
| Gelo | 276 → 130 | 8,00 → 6,27 | 13,75 → 16,16 |
| Feixe | 131 → 64 | 5,35 → 5,39 | 21,04 → 19,96 |
| Trovão | 258 → 58 | 7,05 → 5,60 | 17,83 → 20,47 |
| Pulso | 152 → 61 | 5,97 → 5,68 | 19,49 → 20,59 |

O P95 é o tempo abaixo do qual ficaram aproximadamente 95% dos quadros.
A contagem de chamadas diminuiu em todos os efeitos. Os tempos variam com a carga
da máquina. Houve quadros acima do orçamento de 16,67 ms para 60 FPS. A medição
inclui a simplificação da geometria distante das árvores e montanhas.
O modo leve pode ser testado com F3.

## Reproduzir

Na pasta do projeto, passe os seguintes argumentos ao executável do Godot.

- Medição gráfica com `--disable-vsync --fixed-fps 60 --resolution 1280x720 -s tools/bench_fx.gd`
- Dano com `--headless --fixed-fps 60 -s tools/test_charge.gd`
- Para o modo leve, acrescente `-- --light` ao final dos dois comandos anteriores.
- Controles com `--fixed-fps 60 --resolution 960x540 -s tools/test_controls.gd`
- Capturas com `--fixed-fps 60 --resolution 960x540 -s tools/preview_fx.gd`

## Capturas do jogo

![Canalização](aura.png)
![Fogo](fogo.png)
![Gelo](gelo.png)
![Feixe](feixe.png)
![Trovão](trovao.png)
![Pulso](pulso.png)
