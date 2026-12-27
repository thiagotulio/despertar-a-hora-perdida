class_name ContratosLista
## Os 24 contratos, seis por rank. Metas: [medida, ">=" ou "<=", numero] (medidas em Contratos.TEXTO e Contratos.TETO).
## h: lutador fixo ("" = livre, e "cpu" diz quem a automacao usa); r: rivais em sequencia, com a mesma vida; nivel: forca da CPU.
## base: o que cumprir alem de vencer; extra e dificil: segunda e terceira estrela.
## Opcionais: sobrevive (segundos), vida (fracao inicial), vida_r (vida do rival), mana (inicial), regra (Fenda.REGRAS),
## tranca (rival que se fecha na defesa), canto (comeca perto da parede).

const RANKS := [
	["E", "Bicos de iniciante", Color(0.7, 0.8, 0.9)],
	["C", "Serviço de verdade", Color(0.4, 0.75, 1.0)],
	["A", "Adicional de risco", Color(1.0, 0.6, 0.3)],
	["S", "Leia o seguro antes", Color(1.0, 0.82, 0.3)],
]

const LISTA := [
	# ---------------------------------------------------------------- E
	{"id": "e1", "rank": 0, "nome": "Barulho no Terraço", "texto": "Tem um homem gritando com o próprio celular no terraço. O condomínio paga pouco, mas paga em dia.",
		"h": "seo", "r": ["ryu"], "arena": "rooftop", "nivel": 0.35, "base": [], "extra": ["vida", ">=", 40], "dificil": ["vida", ">=", 75]},
	{"id": "e2", "rank": 0, "nome": "Mão Leve", "texto": "O cliente quer o robô inteiro para devolver à loja. Nada de golpe forte, habilidade ou agarrão.",
		"h": "park", "r": ["nano"], "arena": "market", "nivel": 0.35, "vida_r": 0.8, "base": [["pesados", "<=", 0]], "extra": ["vida", ">=", 35], "dificil": ["tempo", "<=", 35]},
	{"id": "e3", "rank": 0, "nome": "Banho no Gato", "texto": "Mestre Bolota está há três meses sem banho. Segure firme. A guilda não cobre arranhões.",
		"h": "cheol", "r": ["gato"], "arena": "telhado", "nivel": 0.35, "base": [["agarroes", ">=", 2]], "extra": ["agarroes", ">=", 3], "dificil": ["agarroes", ">=", 5]},
	{"id": "e4", "rank": 0, "nome": "Piso Recém-Lavado", "texto": "Theo acabou de passar cera na obra. Quem pular paga a segunda demão.",
		"h": "yoon", "r": ["theo"], "arena": "obra", "nivel": 0.4, "base": [["pulos", "<=", 0]], "extra": ["vida", ">=", 40], "dificil": ["tempo", "<=", 30]},
	{"id": "e5", "rank": 0, "nome": "Prova Prática", "texto": "A guilda quer ver um combo antes de assinar a sua carteira. Fraco, fraco, fraco e forte já serve.",
		"h": "", "cpu": "elia", "r": ["mae"], "arena": "ameixeiras", "nivel": 0.35, "base": [["combo", ">=", 4]], "extra": ["combo", ">=", 5], "dificil": ["combo", ">=", 7]},
	{"id": "e6", "rank": 0, "nome": "O Vizinho Não Abre", "texto": "Bon-sik se trancou no bloco B e não atende. Bata até a defesa abrir. Hoje ela está mais fina.",
		"h": "do", "r": ["casulo"], "arena": "condominio", "nivel": 0.45, "regra": "vidro", "tranca": true, "base": [["quebras", ">=", 1]], "extra": ["quebras", ">=", 2], "dificil": ["quebras", ">=", 3]},
	# ---------------------------------------------------------------- C
	{"id": "c1", "rank": 1, "nome": "Emendou o Plantão", "texto": "Nara saiu de um portal e entrou em outro, sem almoço. Você começa com 25% da vida.",
		"h": "nara", "r": ["cheol"], "arena": "forja", "nivel": 0.4, "vida": 0.25, "base": [], "extra": ["desperto", ">=", 1], "dificil": ["vida", ">=", 15]},
	{"id": "c2", "rank": 1, "nome": "Relógio de Ponto", "texto": "Kyung-min cobra por hora, e hoje cobra por Hora Perdida. Defenda no instante exato do golpe.",
		"h": "do", "r": ["seo"], "arena": "workshop", "nivel": 0.55, "base": [["perfeitas", ">=", 1]], "extra": ["perfeitas", ">=", 2], "dificil": ["perfeitas", ">=", 3]},
	{"id": "c3", "rank": 1, "nome": "Teste de Parede", "texto": "O laudo diz que a parede aguenta. Theo quer uma segunda opinião. Use o final do combo no ar.",
		"h": "theo", "r": ["park"], "arena": "market", "nivel": 0.5, "vida_r": 1.3, "canto": true, "base": [["paredes", ">=", 1]], "extra": ["paredes", ">=", 2], "dificil": ["paredes", ">=", 3]},
	{"id": "c4", "rank": 1, "nome": "Dois Pelo Preço de Um", "texto": "O anúncio dizia um rival. Letra miúda é coisa séria. São dois seguidos, e a sua vida não volta.",
		"h": "elia", "r": ["nano", "ryu"], "arena": "estudio", "nivel": 0.45, "vida_r": 0.65, "base": [], "extra": ["vida", ">=", 25], "dificil": ["vida", ">=", 55]},
	{"id": "c5", "rank": 1, "nome": "Interromper É Falta de Educação", "texto": "Rosalind odeia quem fala no meio da leitura. Acerte a rival no meio do golpe dela.",
		"h": "rosa", "r": ["yoon"], "arena": "pier", "nivel": 0.55, "vida_r": 1.2, "base": [["contras", ">=", 1]], "extra": ["contras", ">=", 2], "dificil": ["contras", ">=", 3]},
	{"id": "c6", "rank": 1, "nome": "Sangue Quente", "texto": "A fenda ferveu e todo golpe dói 40% a mais, dos dois lados. O bônus é para quem termina rápido.",
		"h": "", "cpu": "park", "r": ["dami"], "arena": "tumba", "nivel": 0.6, "regra": "sangue", "base": [], "extra": ["tempo", "<=", 35], "dificil": ["tempo", "<=", 20]},
	# ---------------------------------------------------------------- A
	{"id": "a1", "rank": 2, "nome": "Só Mais Trinta Segundos", "texto": "O reforço está preso no trânsito. Nara está no Pesadelo, e você só precisa continuar em pé.",
		"h": "casulo", "r": ["nara"], "arena": "sombras", "nivel": 1.0, "sobrevive": 30, "base": [], "extra": ["vida", ">=", 40], "dificil": ["vida", ">=", 70]},
	{"id": "a2", "rank": 2, "nome": "Greve de Magia", "texto": "O sindicato das magas parou hoje. Elia vai trabalhar mesmo assim, só com o florete.",
		"h": "elia", "r": ["rosa"], "arena": "coroas", "nivel": 0.6, "vida_r": 0.85, "base": [["magias", "<=", 0]], "extra": ["vida", ">=", 30], "dificil": ["vida", ">=", 60]},
	{"id": "a3", "rank": 2, "nome": "Hora do Atum", "texto": "Bolota tem 45 segundos de paciência antes do jantar. Da-mi está com a lata. Resolva.",
		"h": "gato", "r": ["dami"], "arena": "telhado", "nivel": 0.75, "limite": 45, "base": [], "extra": ["combo", ">=", 6], "dificil": ["tempo", "<=", 25]},
	{"id": "a4", "rank": 2, "nome": "Gran Finale", "texto": "Ryu-jin vendeu ingresso para o último golpe. Tem de ser a suprema, senão ele devolve o dinheiro.",
		"h": "ryu", "r": ["park"], "arena": "estudio", "nivel": 0.7, "mana": 50, "base": [["fim_suprema", ">=", 1]], "extra": ["vida", ">=", 30], "dificil": ["combo", ">=", 7]},
	{"id": "a5", "rank": 2, "nome": "Névoa no Museu", "texto": "O ar da tumba tira vida aos poucos, e acertar golpes devolve. Da-mi jura que não quebrou nada.",
		"h": "dami", "r": ["do"], "arena": "tumba", "nivel": 0.8, "regra": "veneno", "base": [], "extra": ["contras", ">=", 2], "dificil": ["vida", ">=", 60]},
	{"id": "a6", "rank": 2, "nome": "A Conta da Jarra", "texto": "Quebraram a jarra dela. Os dois suspeitos vêm um atrás do outro, e ela não vai parar para respirar.",
		"h": "mae", "r": ["gato", "cheol"], "arena": "ameixeiras", "nivel": 0.75, "vida_r": 0.7, "base": [], "extra": ["agarroes", ">=", 2], "dificil": ["vida", ">=", 40]},
	# ---------------------------------------------------------------- S
	{"id": "s1", "rank": 3, "nome": "Quarenta Badaladas", "texto": "A Sineira está no Pesadelo, e você chega com metade da vida. Aguente 40 segundos ou derrube a dona do sino.",
		"h": "", "cpu": "yoon", "r": ["sori"], "arena": "belfry", "nivel": 1.0, "vida": 0.5, "sobrevive": 40, "base": [], "extra": ["vida", ">=", 20], "dificil": ["vida", ">=", 40]},
	{"id": "s2", "rank": 3, "nome": "Assine Aqui", "texto": "A última carta é para a Sineira. Ela não quer assinar, e o elevador está quebrado. Não pule.",
		"h": "seo", "r": ["sori"], "arena": "belfry", "nivel": 0.85, "base": [["pulos", "<=", 0]], "extra": ["perfeitas", ">=", 2], "dificil": ["vida", ">=", 45]},
	{"id": "s3", "rank": 3, "nome": "Fila do Portal", "texto": "Três caçadores furaram a fila. Um de cada vez, sem intervalo e com a mesma vida até o fim.",
		"h": "", "cpu": "nara", "r": ["park", "elia", "nara"], "arena": "sombras", "nivel": 0.85, "vida_r": 0.5, "base": [], "extra": ["vida", ">=", 20], "dificil": ["vida", ">=", 45]},
	{"id": "s4", "rank": 3, "nome": "Último Fio de Vida", "texto": "Tae-ho prometeu descansar. Era mentira. Comece com 25% da vida contra uma Elia no Pesadelo.",
		"h": "park", "r": ["elia"], "arena": "coroas", "nivel": 1.0, "vida": 0.25, "vida_r": 0.6, "base": [], "extra": ["desperto", ">=", 1], "dificil": ["sofridos", "<=", 3]},
	{"id": "s5", "rank": 3, "nome": "Despejo do Bloco B", "texto": "Bon-sik não abre, não sai e não paga. Termine o serviço com um agarrão, para a foto do cartório.",
		"h": "cheol", "r": ["casulo"], "arena": "condominio", "nivel": 0.9, "tranca": true, "base": [["fim_agarrao", ">=", 1]], "extra": ["agarroes", ">=", 4], "dificil": ["vida", ">=", 50]},
	{"id": "s6", "rank": 3, "nome": "A Décima Terceira Hora", "texto": "Os dois despertos, a Sineira no Pesadelo e a cidade inteira dormindo. É para isso que existe o rank S.",
		"h": "", "cpu": "ryu", "r": ["sori"], "arena": "belfry", "nivel": 1.0, "regra": "desperta", "base": [], "extra": ["combo", ">=", 7], "dificil": ["vida", ">=", 50]},
]
