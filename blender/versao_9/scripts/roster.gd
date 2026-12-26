class_name Roster
## Lutadores, arenas e historia. Tudo original: a cidade perde uma hora por noite, a cada badalada
## de um campanario que ninguem ve.

const BOSS := 9
const CHAPTERS := 4  # rivais na historia antes da chefe

const LIST := [
	{
		"id": "seo", "name": "SEO HA-JUN", "title": "O Mensageiro dos Ecos", "rank": "ENTREGADOR NOTURNO",
		"style": "daggers", "color": Color(0.25, 1.0, 0.65), "hp": 960.0, "speed": 5.4, "power": 0.93,
		"special": "Atalho", "special2": "Cartas Expressas", "special2_desc": "Arremessa três cartas em leque.", "ult": "Cem Ecos", "stats": [4, 5, 2],
		"desc": "Corre pela cidade de madrugada entregando cartas. De tanto cruzar os mesmos becos, deixou ecos de si mesmo por toda parte, e eles aprenderam a lutar.",
		"special_desc": "Corta caminho e aparece do outro lado do rival.",
		"ult_desc": "Cinco ecos dele mesmo chegam correndo e atacam juntos.",
	},
	{
		"id": "yoon", "name": "YOON SEO-AH", "title": "A Faroleira da Maré", "rank": "GUARDIÃ DO FAROL",
		"style": "spear", "color": Color(0.3, 0.8, 1.0), "hp": 1070.0, "speed": 5.0, "power": 1.07,
		"special": "Orbe da Maré", "special2": "Gêiser", "special2_desc": "A maré estoura debaixo do rival.", "ult": "Facho do Farol", "stats": [3, 3, 5],
		"desc": "Cuida sozinha do último farol da costa. O mar obedece à sua lança desde a noite em que a luz se apagou e ela a reacendeu com as mãos.",
		"special_desc": "Dispara uma esfera de maré pela arena.",
		"ult_desc": "O facho do farol atravessa a tela inteira.",
	},
	{
		"id": "do", "name": "DO KYUNG-MIN", "title": "O Relojoeiro", "rank": "MESTRE DE OFÍCIO",
		"style": "sword", "color": Color(1.0, 0.75, 0.3), "hp": 1000.0, "speed": 4.6, "power": 1.0,
		"special": "Corte do Ponteiro", "special2": "Ponto Parado", "special2_desc": "Um relógio trava quem estiver à frente.", "ult": "Meia-Noite em Ponto", "stats": [5, 3, 4],
		"desc": "Conserta relógios há três gerações. Percebeu antes de todos que a cidade estava perdendo horas, e forjou uma espada com o ponteiro da torre velha.",
		"special_desc": "Uma onda dourada corta o chão em linha reta.",
		"ult_desc": "Ponteiros gigantes caem do céu, um a cada batida.",
	},
	{
		"id": "park", "name": "PARK TAE-HO", "title": "O Punho do Bairro", "rank": "BOXEADOR AMADOR",
		"style": "fists", "color": Color(1.0, 0.3, 0.25), "hp": 1160.0, "speed": 6.0, "power": 1.22,
		"special": "Rajada", "special2": "Gancho Ascendente", "special2_desc": "Sobe batendo e aguenta um golpe no caminho.", "ult": "Último Round", "stats": [4, 5, 1],
		"desc": "Treina subindo escadas com botijões de gás nas costas. Nunca ganhou um cinturão, mas o bairro inteiro dorme tranquilo porque ele existe.",
		"special_desc": "Avança soltando uma sequência de socos.",
		"ult_desc": "Investida que prende o rival numa saraivada de golpes.",
	},
	{
		"id": "cheol", "name": "HAN CHEOL-MIN", "title": "O Ferreiro das Dívidas", "rank": "ARTESÃO ÚNICO",
		"style": "greatsword", "color": Color(1.0, 0.42, 0.1), "hp": 1140.0, "speed": 4.5, "power": 1.06,
		"special": "Fornalha", "special2": "Têmpera", "ult": "Obra-Prima", "stats": [5, 2, 4],
		"desc": "Endividado e teimoso, aprendeu a forjar numa hora que não existe. Cada espada dele tem defeito, preço e lenda.",
		"special_desc": "Colunas de fogo correm pelo chão.",
		"special2_desc": "Põe a espada em brasa: 25% mais dano por 7 segundos.",
		"ult_desc": "Lâminas gigantes brotam do chão, uma atrás da outra.",
	},
	{
		"id": "elia", "name": "ELIA VAERIS", "title": "A Rainha Renascida", "rank": "MAGA ELEMENTAL",
		"style": "rapier", "color": Color(0.35, 0.95, 0.95), "hp": 940.0, "speed": 5.0, "power": 0.94,
		"special": "Lança de Gelo", "special2": "Passo do Raio", "ult": "Quatro Coroas", "stats": [3, 5, 4],
		"desc": "Governou outro mundo e recomeçou neste do zero, com todas as lembranças. Desta vez quer proteger alguém, não um trono.",
		"special_desc": "Um dardo de gelo que congela por um instante.",
		"special2_desc": "Vira relâmpago e aparece já golpeando.",
		"ult_desc": "Fogo, gelo, vento e raio caem juntos no rival.",
	},
	{
		"id": "theo", "name": "THEO GRAHAM", "title": "O Engenheiro das Terras", "rank": "HERDEIRO FALIDO",
		"style": "shovel", "color": Color(1.0, 0.85, 0.2), "hp": 1080.0, "speed": 4.8, "power": 1.03,
		"special": "Muro de Arrimo", "special2": "Entulho Vivo", "ult": "Obra Pública", "stats": [3, 3, 5],
		"desc": "Dormiu num canteiro de obras e acordou dono de um feudo cheio de dívidas. Resolve tudo com uma pá, planilhas e um sorriso assustador.",
		"special_desc": "Ergue um muro que bate, barra a passagem e segura projéteis.",
		"special2_desc": "Lança dinamite em arco.",
		"ult_desc": "Uma bola de demolição varre a tela, ida e volta.",
	},
	{
		"id": "nara", "name": "KIM NARA", "title": "A Colhedora de Sombras", "rank": "CAÇADORA SOLITÁRIA",
		"style": "scythe", "color": Color(0.72, 0.35, 1.0), "hp": 1020.0, "speed": 5.3, "power": 1.03,
		"special": "Colheita", "special2": "Sombra Guardiã", "ult": "Ceifadora", "stats": [4, 4, 4],
		"desc": "Era a caçadora mais fraca da cidade. Entrou sozinha no portal da hora perdida e voltou com uma foice, e com companhia.",
		"special_desc": "Uma onda de foice que puxa o rival para perto.",
		"special2_desc": "Uma sombra ataca pelas costas do rival.",
		"ult_desc": "Uma ceifadora gigante corta a arena duas vezes.",
	},
	{
		"id": "gato", "name": "MESTRE BOLOTA", "title": "O Trovão de Estimação", "rank": "GATO DE RUA",
		"style": "claws", "color": Color(0.7, 0.87, 1.0), "hp": 1110.0, "speed": 4.7, "power": 0.97,
		"special": "Bola de Pelo", "special2": "Soneca Estática", "ult": "Forma Verdadeira", "stats": [4, 3, 3],
		"desc": "Foi o guerreiro mais temido do trovão. Hoje é um gato, está gordo, e a culpa é do atum. Nega as três coisas.",
		"special_desc": "Quica pelo chão e chama um raio onde estoura.",
		"special2_desc": "Cochila e recupera vida. Quem encostar leva choque.",
		"ult_desc": "Volta a ser homem por um instante, e a tempestade obedece.",
	},
	{
		"id": "sori", "name": "BAEK SO-RI", "title": "A Sineira", "rank": "GUARDIÃ DO CAMPANÁRIO",
		"style": "bell", "color": Color(1.0, 0.55, 0.2), "hp": 1000.0, "speed": 4.2, "power": 1.0,
		"special": "Badalada", "special2": "Malho Errante", "special2_desc": "Arremessa o malho, que vai longe e volta girando.", "ult": "A Décima Terceira", "stats": [5, 2, 4],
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
	{"id": "forja", "name": "Forja do Vulcão", "desc": "Onde Cheol-min paga as dívidas, espada por espada.", "music": "dungeon"},
	{"id": "coroas", "name": "Academia das Coroas", "desc": "Uma escola de magia flutuando sobre as nuvens.", "music": "belfry"},
	{"id": "obra", "name": "Canteiro do Feudo", "desc": "O castelo de Theo. O prazo venceu ontem.", "music": "workshop"},
	{"id": "sombras", "name": "Trono Vazio", "desc": "O fundo do portal, onde as sombras se ajoelham.", "music": "rooftop"},
	{"id": "telhado", "name": "Telhado dos Gatos", "desc": "O reino de Bolota: almofadas, peixe e trovoada.", "music": "pier"},
]

const HOME := [0, 3, 4, 5, 6, 7, 8, 9, 10, 2]  # arena de cada lutador, usada na historia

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
	"cheol": "Cheol-min forjou a melhor espada da vida numa hora que ninguém lembra. Quer a prova de volta.",
	"elia": "Elia já perdeu um mundo inteiro. Não vai deixar este perder nem uma hora.",
	"theo": "Uma hora a menos por noite é uma hora a menos de obra. Theo fez as contas e ficou furioso.",
	"nara": "As sombras de Nara acordam quando o sino toca. Ela quer saber quem as está chamando.",
	"gato": "O sino toca bem na hora do jantar. Já são quarenta noites sem atum. Alguém vai pagar.",
	"sori": "So-ri desce do campanário. Alguém lá embaixo está acordado, e não deveria.",
}

## Fala de provocacao de cada rival e resposta de cada heroi.
const TAUNT := {
	"seo": "Você também ouviu o sino? Então é mais rápido do que parece. Prove.",
	"yoon": "Ninguém passa por mim sem dizer para onde vai. É assim que se cuida de um farol.",
	"do": "Você está atrasado. Uma hora exata, para ser preciso.",
	"park": "Opa. Se quer subir, vai ter que me acompanhar três rounds. Ou dois.",
	"cheol": "Boa arma. Quer vender? Não? Então vou ter que testar.",
	"elia": "Já lutei guerras piores antes de aprender a andar. Pela segunda vez.",
	"theo": "Área em obras. Capacete obrigatório, e você está sem o seu.",
	"nara": "Fique atrás da linha. As minhas sombras não sabem brincar.",
	"gato": "Humano. Você está na minha almofada. Todas as almofadas são minhas.",
	"sori": "Volte a dormir. O que mora do outro lado do portal acorda quando a cidade acorda.",
}
const REPLY := {
	"seo": "Tenho uma entrega. Só saio daqui com a assinatura.",
	"yoon": "A maré já virou. Saia da frente ou venha junto.",
	"do": "Tudo que quebra tem conserto. Você só precisa parar quieto.",
	"park": "Beleza. Vou pegar leve. Mentira, não vou.",
	"cheol": "Isto aqui é item único. Não encoste na lâmina, custa caro.",
	"elia": "Seja rápido. Tenho alguém me esperando em casa.",
	"theo": "Vamos ao cronograma: eu ganho, você assina, todo mundo almoça.",
	"nara": "Sombras, ao trabalho.",
	"gato": "Não sou gordo. É pelo. E trovão acumulado.",
	"sori": "Silêncio. Ainda não é a sua hora.",
}
const ENDING := {
	"seo": "Ha-jun encontra o endereço: era o próprio campanário. A carta pedia a So-ri que descansasse. Ela assina o recibo, e o sino fica mudo até de manhã.",
	"yoon": "Seo-ah acende o farol no alto do campanário. A luz mostra o que mora no portal, e também o barco, que chega inteiro ao porto.",
	"do": "Kyung-min não quebra o sino: acerta. Agora ele toca na hora certa, e cada badalada devolve uma hora em vez de levar.",
	"park": "Tae-ho lembra. Naquela hora ele lutou contra o que saiu do portal, sozinho, e ganhou. Ele ri, enfaixa as mãos e chama So-ri para o time.",
	"cheol": "No alto do campanário está a espada dele, usada como badalo. Cheol-min a deixa lá, cobra o aluguel e quita a primeira dívida.",
	"elia": "Elia fecha o portal com as quatro coroas. Pela primeira vez em duas vidas, ela dorme até tarde.",
	"theo": "Theo reforma o campanário: elevador, isolamento acústico e uma cláusula que proíbe tocar depois das dez. So-ri assina.",
	"nara": "O que mora do outro lado do portal se ajoelha diante de Nara. A cidade ganha a hora de volta, e uma guardiã que não dorme.",
	"gato": "Bolota toma o campanário e dorme dentro do sino. Ninguém mais consegue tocá-lo. A cidade está salva, e ele exige o pagamento em sachês.",
	"sori": "So-ri desce, vence todos e entende: a cidade acordada sabe se defender. Pela primeira vez, ela solta a corda do sino.",
}


static func story_foes(hero: int) -> Array:
	var foes := []
	for k in CHAPTERS:  # alterna veteranos e novatos, sem repetir
		var i := (hero + 1 + k * 2) % BOSS
		foes.append(i if i != hero else (i + 1) % BOSS)
	if hero != BOSS:
		foes.append(BOSS)
	return foes

