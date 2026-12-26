class_name Tela
extends RefCounted
## Base das telas de menu. O jogo (main.gd) chama abrir() uma vez e tick() a cada quadro.
## Depois de chamar uma troca de tela (m.go_...), saia do tick com return: esta tela ja foi fechada.

var m: Node       # main.gd
var raiz: Control # desenhe tudo aqui dentro; 1600x900 virtuais (mais largo em telas ultrawide)
var volta: Callable  # para onde ir ao sair; vazio = menu principal


func _init(v := Callable()) -> void:
	volta = v


func abrir() -> void:
	pass


func tick(_delta: float) -> void:
	pass


func fechar() -> void:
	pass


## Esvazia a raiz para desenhar de novo.
func limpa() -> void:
	for c in raiz.get_children():
		raiz.remove_child(c)
		c.queue_free()


func sai() -> void:
	if volta.is_valid():
		volta.call()
	else:
		m.go_mode()
