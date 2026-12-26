class_name JeitoCPU
## O jeito de lutar de cada um quando a CPU joga: a personalidade fica aqui, a cabeca em ai.gd. So muda escolhas, nunca vida nem dano.
## est: [ataque, distancia, defesa, manha], de 0 a 1. ataque: procura o corpo a corpo; distancia: usa habilidade de longe;
##   defesa: espera e pune; manha: agarra, recua e finge.
## gosta: distancia em que fica rondando; pulo: chega pelo alto; parede: nao larga quem encurralou; provoca: faz graca com o rival no chao;
## espera: segura a vez para punir o erro; abre: peso de cada comeco de ataque (1 e o normal).
const TABELA := {
	# Entregador: entra correndo, bate e ja saiu
	"seo": {"est": [0.75, 0.2, 0.4, 0.7], "gosta": 2.6, "pulo": 0.12, "parede": 0.2, "provoca": 0.1, "espera": 0.1, "abre": {"fwd": 1.5, "sai": 1.6, "dash": 1.6}},
	# Faroleira: ninguem chega perto do farol; orbe, geiser e ponta de lanca
	"yoon": {"est": [0.2, 0.9, 0.5, 0.2], "gosta": 4.8, "pulo": 0.03, "parede": 0.1, "provoca": 0.0, "espera": 0.25, "abre": {"fwd": 1.5, "sai": 1.4, "throw": 0.6}},
	# Relojoeiro: deixa o rival errar e responde na hora certa
	"do": {"est": [0.5, 0.4, 0.8, 0.3], "gosta": 2.3, "pulo": 0.02, "parede": 0.3, "provoca": 0.0, "espera": 0.6, "abre": {"heavy": 1.4, "guarda": 1.8}},
	# Boxeador: so sabe ir para a frente, e nao solta quem encostou na parede
	"park": {"est": [0.8, 0.0, 0.1, 0.3], "gosta": 1.0, "pulo": 0.05, "parede": 1.0, "provoca": 0.1, "espera": 0.0, "abre": {"light": 1.2, "fwd": 0.7, "sai": 0.3, "guarda": 0.4, "dash": 1.4}},
	# Ferreiro: pesado e teimoso; anda devagar, espera a vez e bate forte
	"cheol": {"est": [0.55, 0.3, 0.7, 0.2], "gosta": 2.2, "pulo": 0.02, "parede": 0.6, "provoca": 0.0, "espera": 0.4, "abre": {"heavy": 2.2, "fwd": 1.4, "light": 0.7, "sai": 0.6}},
	# Rainha maga: castiga de longe e aparece como raio
	"elia": {"est": [0.5, 0.8, 0.3, 0.4], "gosta": 4.0, "pulo": 0.05, "parede": 0.2, "provoca": 0.05, "espera": 0.2, "abre": {"fwd": 1.4, "sai": 1.3}},
	# Engenheiro: ergue o muro, joga entulho e so avanca com a obra segura
	"theo": {"est": [0.55, 0.5, 0.85, 0.4], "gosta": 3.4, "pulo": 0.03, "parede": 0.5, "provoca": 0.05, "espera": 0.35, "abre": {"guarda": 1.6, "throw": 1.4, "heavy": 1.2}},
	# Colhedora: ronda na meia distancia e ataca quando a sombra distrai
	"nara": {"est": [0.6, 0.65, 0.6, 0.6], "gosta": 2.9, "pulo": 0.08, "parede": 0.3, "provoca": 0.0, "espera": 0.15, "abre": {"low": 1.6, "finta": 1.4, "throw": 0.7, "fwd": 1.5}},
	# Gato: provoca, pula, finge que vai, e bate quando voce cansa
	"gato": {"est": [0.4, 0.4, 0.5, 0.9], "gosta": 2.7, "pulo": 0.16, "parede": 0.1, "provoca": 0.8, "espera": 0.3, "abre": {"finta": 1.9, "fwd": 1.4, "low": 1.4, "light": 0.8}},
	# Bebada: cambaleia para a frente e para tras, e agarra quando voce acha que ela caiu
	"mae": {"est": [0.65, 0.2, 0.4, 0.65], "gosta": 1.8, "pulo": 0.08, "parede": 0.4, "provoca": 0.3, "espera": 0.1, "abre": {"throw": 1.4, "fwd": 1.4, "finta": 1.6, "low": 1.3}},
	# Herdeiro com IA: calculista, solta o enxame e vem atras dele
	"nano": {"est": [0.6, 0.6, 0.3, 0.4], "gosta": 2.8, "pulo": 0.04, "parede": 0.6, "provoca": 0.0, "espera": 0.2, "abre": {"fwd": 1.3, "heavy": 1.2, "dash": 1.3}},
	# Vila que leu o final: conversa com a guarda e recusa o convite
	"rosa": {"est": [0.55, 0.4, 0.5, 0.5], "gosta": 2.6, "pulo": 0.03, "parede": 0.3, "provoca": 0.3, "espera": 0.5, "abre": {"guarda": 1.8, "finta": 1.4, "throw": 1.3}},
	# Streamer: tudo pela audiencia; pula, arrisca e faz pose
	"ryu": {"est": [0.65, 0.6, 0.35, 0.6], "gosta": 2.4, "pulo": 0.13, "parede": 0.3, "provoca": 0.7, "espera": 0.0, "abre": {"fwd": 1.5, "heavy": 1.3, "guarda": 0.3, "dash": 1.4}},
	# Zelador: devagar, sempre em frente; quem encostar, agarra
	"casulo": {"est": [0.65, 0.25, 0.35, 0.3], "gosta": 1.6, "pulo": 0.0, "parede": 0.9, "provoca": 0.0, "espera": 0.1, "abre": {"throw": 2.0, "heavy": 1.4, "sai": 0.3, "dash": 0.6}},
	# Ladra: entra pelo alto com o gancho, tira o que quer e some
	"dami": {"est": [0.7, 0.5, 0.6, 0.5], "gosta": 3.0, "pulo": 0.12, "parede": 0.2, "provoca": 0.2, "espera": 0.2, "abre": {"sai": 1.7, "low": 1.3, "fwd": 1.2}},
	# Sineira: nao tem pressa; o sino chega em todo mundo
	"sori": {"est": [0.7, 0.4, 0.6, 0.3], "gosta": 2.4, "pulo": 0.0, "parede": 0.8, "provoca": 0.0, "espera": 0.35, "abre": {"heavy": 1.8, "fwd": 1.4, "sai": 0.5}},
}
const COMUM := {"est": [0.5, 0.4, 0.4, 0.4], "gosta": 2.4, "pulo": 0.05, "parede": 0.3, "provoca": 0.0, "espera": 0.2, "abre": {}}


static func de(id: String) -> Dictionary:
	return TABELA.get(id, COMUM)
