class_name Modo
## Modos de jogo (main.game_mode). Os numeros nao mudam: o registro do jogador pode depender deles.

enum {
	CPU,         ## um jogador contra a CPU
	DOIS,        ## dois jogadores
	CPU_CPU,     ## CPU contra CPU
	HISTORIA,
	TREINO,
	DESAFIOS,
	TORRE,
	TUTORIAL,
	TORNEIO,
	FENDA,       ## Fenda do Dia: tres lutas sorteadas pela data
	EQUIPE,      ## equipes de tres contra tres, um round por luta
	CONTRATO,    ## contratos da guilda: lutas curtas com uma condicao (scripts/contratos.gd)
	SOMBRA,      ## contra a propria sombra, que aprendeu o jeito da pessoa (scripts/sombra.gd)
}
