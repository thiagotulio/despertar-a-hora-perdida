class_name Comando
extends RefCounted
## Quem decide os botoes de um lutador sem gente: a CPU (FighterAI) e os roteiros dos testes.


## Botoes deste passo, no mesmo formato de Controle.luta.
func get_input(_f: Fighter, _g: Jogo, _dt: float) -> Dictionary:
	return {}
