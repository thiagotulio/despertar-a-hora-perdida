class_name Roster
## Lutadores, arenas e historia. Tudo original: a cidade perde uma hora por noite, a cada badalada
## de um campanario que ninguem ve.

const BOSS := 4

const LIST := [
	{
		"id": "seo", "name": "SEO HA-JUN", "title": "O Mensageiro dos Ecos", "rank": "ENTREGADOR NOTURNO",
		"style": "daggers", "color": Color(0.25, 1.0, 0.65), "hp": 980.0, "speed": 5.4, "power": 1.07,
		"special": "Atalho", "ult": "Cem Ecos", "stats": [4, 5, 2],
		"desc": "Corre pela cidade de madrugada entregando cartas. De tanto cruzar os mesmos becos, deixou ecos de si mesmo por toda parte, e eles aprenderam a lutar.",
		"special_desc": "Corta caminho e aparece do outro lado do rival.",
		"ult_desc": "Cinco ecos dele mesmo chegam correndo e atacam juntos.",
	},
	{
		"id": "yoon", "name": "YOON SEO-AH", "title": "A Faroleira da Maré", "rank": "GUARDIÃ DO FAROL",
		"style": "spear", "color": Color(0.3, 0.8, 1.0), "hp": 1130.0, "speed": 5.0, "power": 1.2,
		"special": "Orbe da Maré", "ult": "Facho do Farol", "stats": [3, 3, 5],
		"desc": "Cuida sozinha do último farol da costa. O mar obedece à sua lança desde a noite em que a luz se apagou e ela a reacendeu com as mãos.",
		"special_desc": "Dispara uma esfera de maré pela arena.",
		"ult_desc": "O facho do farol atravessa a tela inteira.",
	},
	{
		"id": "do", "name": "DO KYUNG-MIN", "title": "O Relojoeiro", "rank": "MESTRE DE OFÍCIO",
		"style": "sword", "color": Color(1.0, 0.75, 0.3), "hp": 990.0, "speed": 4.5, "power": 0.97,
		"special": "Corte do Ponteiro", "ult": "Meia-Noite em Ponto", "stats": [5, 3, 4],
		"desc": "Conserta relógios há três gerações. Percebeu antes de todos que a cidade estava perdendo horas, e forjou uma espada com o ponteiro da torre velha.",
		"special_desc": "Uma onda dourada corta o chão em linha reta.",
		"ult_desc": "Ponteiros gigantes caem do céu, um a cada batida.",
	},
	{
		"id": "park", "name": "PARK TAE-HO", "title": "O Punho do Bairro", "rank": "BOXEADOR AMADOR",
		"style": "fists", "color": Color(1.0, 0.3, 0.25), "hp": 1100.0, "speed": 6.0, "power": 1.17,
		"special": "Rajada", "ult": "Último Round", "stats": [4, 5, 1],
		"desc": "Treina subindo escadas com botijões de gás nas costas. Nunca ganhou um cinturão, mas o bairro inteiro dorme tranquilo porque ele existe.",
		"special_desc": "Avança soltando uma sequência de socos.",
		"ult_desc": "Investida que prende o rival numa saraivada de golpes.",
	},
	{
		"id": "sori", "name": "BAEK SO-RI", "title": "A Sineira", "rank": "GUARDIÃ DO CAMPANÁRIO",
		"style": "bell", "color": Color(1.0, 0.55, 0.2), "hp": 1000.0, "speed": 4.2, "power": 1.0,
		"special": "Badalada", "ult": "A Décima Terceira", "stats": [5, 2, 4],
		"desc": "Toca o sino do campanário acima das nuvens. Cada badalada apaga uma hora da cidade, e ela jura que tem um bom motivo.",
		"special_desc": "Bate o sino no chão: a onda corre para os dois lados. Pule!",
		"ult_desc": "Um sino gigante cai sobre o rival e solta três ondas.",
	},
]

const STAGES := [
	{"id": "rooftop", "name": "Terraço de Seul", "desc": "Um portal azul se abriu sobre a cidade."},
	{"id": "dungeon", "name": "Cripta Rubra", "desc": "O que fica embaixo da cidade quando a hora some."},
	{"id": "belfry", "name": "Campanário Celeste", "desc": "Acima das nuvens, onde o sino toca."},
	{"id": "pier", "name": "Cais do Farol", "desc": "A última luz da costa, em noite de tempestade."},
	{"id": "workshop", "name": "Oficina das Horas", "desc": "Mil relógios, e nenhum marca a hora que falta."},
	{"id": "market", "name": "Feira da Madrugada", "desc": "O bairro de Tae-ho: sopa quente e chão molhado."},
]

const HOME := [0, 3, 4, 5, 2]  # arena de cada lutador, usada na historia

const DIFFS := [
	{"name": "FÁCIL", "desc": "A CPU pensa devagar e bate fraco.", "level": 0.25, "dmg": 0.7},
	{"name": "NORMAL", "desc": "Uma luta equilibrada.", "level": 0.6, "dmg": 1.0},
	{"name": "DIFÍCIL", "desc": "A CPU defende, emenda combos e pune erros.", "level": 0.95, "dmg": 1.15},
]

const PROLOGUE := "Toda noite, um sino que ninguém vê toca uma vez, e Seul perde uma hora. Ninguém se lembra. Quase ninguém."

## Por que cada um sobe ate o campanario.
const MOTIVE := {
	"seo": "Ha-jun tem uma carta sem entregar. O endereço ficava na hora que sumiu.",
	"yoon": "Um barco passou pelo farol na hora perdida. Seo-ah precisa saber se ele chegou.",
	"do": "Os relógios de Kyung-min não mentem: falta uma hora. Ele quer de volta.",
	"park": "Tae-ho acordou com as mãos enfaixadas e nenhuma lembrança da luta. Quer saber se ganhou.",
	"sori": "So-ri desce do campanário. Alguém lá embaixo está acordado, e não deveria.",
}

## Fala de provocacao de cada rival e resposta de cada heroi.
const TAUNT := {
	"seo": "Você também ouviu o sino? Então é mais rápido do que parece. Prove.",
	"yoon": "Ninguém passa por mim sem dizer para onde vai. É assim que se cuida de um farol.",
	"do": "Você está atrasado. Uma hora exata, para ser preciso.",
	"park": "Opa. Se quer subir, vai ter que me acompanhar três rounds. Ou dois.",
	"sori": "Volte a dormir. O que mora do outro lado do portal acorda quando a cidade acorda.",
}
const REPLY := {
	"seo": "Tenho uma entrega. Só saio daqui com a assinatura.",
	"yoon": "A maré já virou. Saia da frente ou venha junto.",
	"do": "Tudo que quebra tem conserto. Você só precisa parar quieto.",
	"park": "Beleza. Vou pegar leve. Mentira, não vou.",
	"sori": "Silêncio. Ainda não é a sua hora.",
}
const ENDING := {
	"seo": "Ha-jun encontra o endereço: era o próprio campanário. A carta pedia a So-ri que descansasse. Ela assina o recibo, e o sino fica mudo até de manhã.",
	"yoon": "Seo-ah acende o farol no alto do campanário. A luz mostra o que mora no portal, e também o barco, que chega inteiro ao porto.",
	"do": "Kyung-min não quebra o sino: acerta. Agora ele toca na hora certa, e cada badalada devolve uma hora em vez de levar.",
	"park": "Tae-ho lembra. Naquela hora ele lutou contra o que saiu do portal, sozinho, e ganhou. Ele ri, enfaixa as mãos e chama So-ri para o time.",
	"sori": "So-ri desce, vence todos e entende: a cidade acordada sabe se defender. Pela primeira vez, ela solta a corda do sino.",
}


static func story_foes(hero: int) -> Array:
	var foes := []
	for i in BOSS:
		if i != hero:
			foes.append(i)
	if hero != BOSS:
		foes.append(BOSS)
	return foes

