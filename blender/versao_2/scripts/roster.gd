class_name Roster
## Lutadores originais, inspirados nos arquetipos dos manhwas da ultima decada
## (caçador que despertou, escalador da torre, leitor do apocalipse, rei das ruas).

const LIST := [
	{
		"id": "seo", "name": "SEO HA-JUN", "title": "O Caçador das Sombras", "rank": "RANK E → S",
		"style": "daggers", "color": Color(0.62, 0.35, 1.0), "hp": 950.0, "speed": 5.4, "power": 1.0,
		"special": "Passo Sombrio", "ult": "Legião das Sombras", "stats": [4, 5, 2],
		"desc": "O caçador mais fraco do mundo sobreviveu a uma masmorra dupla e despertou sozinho. Agora as sombras dos derrotados obedecem a ele.",
		"special_desc": "Some nas sombras e reaparece nas costas do rival.",
		"ult_desc": "Sombras de guerreiros caídos sobem do chão e atacam.",
	},
	{
		"id": "yoon", "name": "YOON SEO-AH", "title": "A Escaladora da Torre", "rank": "REGULAR",
		"style": "spear", "color": Color(0.3, 0.8, 1.0), "hp": 1000.0, "speed": 4.6, "power": 0.95,
		"special": "Orbe da Maré", "ult": "Lança Celeste", "stats": [3, 3, 5],
		"desc": "Entrou na Torre atrás de uma promessa. Molda a maré de energia que enche cada andar e luta de longe com a lança.",
		"special_desc": "Dispara uma esfera de maré pelo chão da arena.",
		"ult_desc": "Um raio de maré atravessa a tela inteira.",
	},
	{
		"id": "do", "name": "DO KYUNG-MIN", "title": "O Leitor do Fim", "rank": "LEITOR",
		"style": "sword", "color": Color(1.0, 0.8, 0.3), "hp": 1050.0, "speed": 4.4, "power": 1.1,
		"special": "Corte do Enredo", "ult": "Quarta Parede", "stats": [5, 3, 4],
		"desc": "O único leitor que chegou ao último capítulo. Sabe como cada luta termina e, quando não gosta do final, reescreve.",
		"special_desc": "Uma onda dourada corta o chão em linha reta.",
		"ult_desc": "As constelações jogam espadas de luz do céu.",
	},
	{
		"id": "park", "name": "PARK TAE-HO", "title": "O Rei das Ruas", "rank": "LENDA DO COLÉGIO",
		"style": "fists", "color": Color(1.0, 0.3, 0.25), "hp": 1000.0, "speed": 5.8, "power": 1.05,
		"special": "Rajada", "ult": "Instinto Desperto", "stats": [4, 5, 1],
		"desc": "Apanhou a vida inteira no colégio. Um dia acordou copiando qualquer golpe que visse, e as ruas ganharam um rei.",
		"special_desc": "Avança soltando uma sequência de socos.",
		"ult_desc": "Investida que prende o rival numa saraivada de golpes.",
	},
]

const STAGES := [
	{"id": "rooftop", "name": "Terraço de Seul", "desc": "Um portal azul se abriu sobre a cidade."},
	{"id": "dungeon", "name": "Masmorra Vermelha", "desc": "Portal de rank S. Ninguém voltou de lá."},
]
