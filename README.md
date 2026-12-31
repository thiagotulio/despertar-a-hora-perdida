# Despertar: A Hora Perdida

Jogo de luta 2.5D inspirado em manhwas, feito em Godot 4.7.2. São 16 lutadores e 17 arenas, com História, Torre, Fenda do Dia, Torneio, Equipe 3 contra 3, Desafios, Contratos, Sua Sombra, Treino e luta para dois jogadores. Funciona com teclado e com controle de Xbox ou PlayStation.

## Como abrir

1. Instale o [Godot 4.7.2](https://godotengine.org).
2. No Godot, importe `game/project.godot`. A primeira abertura demora, porque ele prepara as imagens e os sons.
3. Aperte F5 para jogar.

No Windows, `game/Jogar.cmd` abre o jogo direto. Se o Godot não estiver no PATH nem em Downloads, defina a variável `GODOT` com o caminho dele.

## Testes

```bash
GODOT=/caminho/do/godot bash game/ferramentas/roda_testes.sh
```

Roda tudo sem janela e sai com erro se algo falhar (no Windows, use o Git Bash). O GitHub roda o mesmo a cada envio.

| Teste | O que confere |
|---|---|
| `testa_luta` | Regras da luta, uma prova por defeito já corrigido |
| `testa_luta --fuzz semente lutas` | Botões ao acaso, à procura de estados travados e lutas sem fim |
| `testa_reforco` | Habilidades reforçadas dos 16 lutadores |
| `testa_mistura` | Torneio, equipe, final verdadeiro, Sua Sombra, roupas, pausa e saída no meio dos golpes |
| `testa_replay` | Replay do nocaute final |
| `testa_contratos` | As 24 missões, estrelas e abertura dos ranks |
| `testa_assinatura` | Golpe de assinatura dos 16: comando, efeito, combo e uso pela CPU |
| `testa_provas` | A demonstração completa os 64 desafios próprios |
| `testa_travessia` | Troca de arena no meio da luta: quando acontece, dano, replay, pausa e saída |
| `testa_casa` | Regras da casa e placar de dois jogadores |
| `testa_escola` | As 7 lições avançadas do tutorial e as 8 básicas |
| `testa_telas` | Telas novas com mouse e com controles simulados |
| `testa_macaco` | Botões, controle e mouse ao acaso pelo jogo inteiro |
| `testa_dados` | Saves estragados, opções erradas e memória |

Ao reorganizar o código, rode `impressao_golpes.gd` antes e depois: se as duas saídas forem iguais, a luta não mudou.

## Código

| Arquivo em `game/scripts` | Papel |
|---|---|
| `main.gd` | Fluxo das telas e dos rounds; junta as partes abaixo |
| `regras.gd`, `golpes_soltos.gd` | Dano, defesa e agarrão; projéteis e colunas |
| `fighter.gd`, `ai.gd`, `golpes.gd` | Lutador, CPU e tabela de golpes |
| `lutadores/` | Habilidades de cada lutador |
| `camera_luta.gd`, `letreiros.gd`, `sons.gd` | Câmera, avisos e som |
| `historia.gd`, `torre.gd`, `fenda.gd`, `torneio.gd`, `equipe.gd`, `contratos.gd`, `sombra.gd`, `treino.gd` | Modos de jogo |
| `assinatura.gd` | Golpe de assinatura (trás + forte) de cada lutador |
| `desafios.gd`, `desafios_proprios.gd` | Oito desafios comuns e quatro próprios por lutador |
| `travessia.gd` | A hora racha: a luta passa para outra arena |
| `regras_casa.gd` | Rounds, tempo e vantagem; placar da sessão |
| `tutorial.gd`, `tutorial_avancado.gd` | Lições jogáveis |
| `licao.gd` | Dica depois da derrota e treino contra o golpe que mais acertou |
| `automacao.gd` | Capturas e testes pela linha de comando |
| `telas/` | Menus |

## Pastas

| Pasta | O que tem |
|---|---|
| `game/` | O jogo: código, sons, imagens e testes (`game/ferramentas`) |
| `arte_2d/` | Desenhos de origem e scripts que montam as imagens |
| `blender/` | Modelos 3D das primeiras versões |
| `capa/` | Capa, logo e ícone |
| `capturas_modelos/` | Fotos do desenvolvimento |

O executável não fica no repositório, por causa do tamanho.

## Créditos

Arte e vozes foram feitas com inteligência artificial. Ferramentas, materiais e licenças estão em [CREDITOS.md](CREDITOS.md).
