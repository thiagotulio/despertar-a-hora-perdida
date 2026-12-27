class_name FinalVerdadeiro
## Capitulo secreto "A Hora Perdida", para quem sobe sem cair: [fala do reflexo, resposta do heroi, final verdadeiro].
## Ninguem gravou voz para estes textos, entao a tela fica muda.

const NARRA := "O sino calou. A hora que sumiu ainda está aqui, e tem o seu rosto."
const ALEM := "Há algo além para quem subir sem cair."

const TEXTOS := {
	"seo": ["Sobrou uma carta na sua bolsa, Ha-jun. É para você, e você nunca abre o que é seu.",
		"Vivo na porta dos outros, tá bom. Mas se a carta é minha, você assina o recebimento.",
		"A carta dizia só: tire uma folga. Ha-jun lê duas vezes, guarda no bolso e desliga o celular até o meio-dia. Nenhuma encomenda morre por isso. Uma reclama."],
	"yoon": ["O barco chegou porque alguém gritou do cais, Seo-ah. Lembra quem vinha a bordo?",
		"Se você sabe, baixe a lança e conte. Se não sabe, saia da frente da minha luz.",
		"No barco vinha o velho faroleiro, que ensinou Seo-ah a contar degraus. Ele reclama da lente suja, sobe os duzentos sem parar e pede café. Ela deixa o farol aceso o dia todo."],
	"do": ["Há um relógio na sua gaveta, parado há anos. Você passa por ele e finge não ouvir.",
		"Ele não está quebrado. Eu é que não quis dar corda. São coisas diferentes.",
		"Kyung-min dá corda no relógio parado desde que a oficina ficou quieta demais. O tique volta. Ele acerta três segundos de atraso, abre a porta e chama os vizinhos para o chá."],
	"park": ["Eu lembro cada soco daquela hora. Você só ficou com as ataduras. O campeão sou eu.",
		"Campeão é quem levanta no dia seguinte. Pode vir, nunca recusei um treino comigo.",
		"O reflexo devolve o último round: Tae-ho não venceu sozinho, a rua inteira gritava da janela. Ele faz sopa para o bairro todo e põe na conta do cinturão que ainda não ganhou."],
	"cheol": ["Sua melhor espada não é a do sino. É a que você quebrou para não vender.",
		"Calúnia! Eu nunca deixei de vender nada. Tá, uma vez. E me saiu caríssimo.",
		"Os pedaços estavam no fundo da forja. Cheol-min os derrete numa chaleira para o velho que o ensinou a bater ferro. É a única obra de graça. O carvão ele cobra à parte."],
	"elia": ["Desta vez o mundo não caiu, majestade. O que faz uma rainha sem nada para salvar?",
		"Aprende. Fui criança duas vezes e nas duas tive pressa. Afaste-se, tenho a tarde livre.",
		"Sem coroa a defender, Elia passa a manhã num castelo de blocos, torto e pequeno. Ninguém morre quando ele cai. Ela ri, monta de novo e decreta feriado para um súdito de pelúcia."],
	"theo": ["Tantas casas entregues, senhor Graham, e a sua nunca saiu do papel. Eu guardei o papel.",
		"Está na fase dois! Sempre esteve na fase dois. Segure a trena que eu te mostro.",
		"Theo acha o rabisco de uma casinha com varanda, anterior ao primeiro contrato. O orçamento estoura, o prazo também. Ele se multa, recorre, ganha de si mesmo e sobe a primeira telha."],
	"nara": ["Todas as sombras obedecem, menos uma: eu. Quem vigia você quando as outras dormem?",
		"Nunca precisei, era o que eu dizia. Venha para o lado de cá e pergunte de novo.",
		"A última sombra não obedece: senta ao lado dela. Nara, que nunca dividiu o silêncio, deixa. Antes do sol, cento e treze sombras fazem a vigia em volta, e ela dorme no meio."],
	"gato": ["Olhe para mim: esguio, temido em todo o céu. E você trocou isto por uma almofada.",
		"Por uma almofada excelente. E você, magro desse jeito, está claramente passando fome.",
		"Um sachê basta, e o reflexo se deita. Agora são dois trovões gordos brigando pelo mesmo lugar no telhado. Chove a cada briga. Bolota chama isso de paz."],
	"mae": ["A taverna abriu, mestra. Está sóbria o bastante para ver quem falta na mesa?",
		"Falta quem pagava a primeira jarra. Por isso eu sirvo duas. Chegue para lá, espelho.",
		"A segunda taça é do antigo mestre, que lhe deixou o templo, o telhado furado e a dívida. Mae-hwa bebe as duas, em homenagem. De manhã, ensina a última flor sem tropeçar."],
	"nano": ["Cópia antiga restaurada: você antes da voz na cabeça. Aqui dentro faz um silêncio lindo.",
		"Senti por quatro segundos. Aí ela perguntou se eu estava bem. Ela nunca pergunta.",
		"A IA apaga a cópia sem pedir confirmação e jura que foi falha do sistema. Mu-gyeol não reclama. À noite, ela baixa o volume e conta as piadas de mil anos da seita, rindo sozinha."],
	"rosa": ["Sou a Rosalind que seguiu o roteiro. Morri elegante e o salão chorou. Que inveja, não?",
		"Chorada num capítulo, esquecida no outro? Querida, prefiro jantar. Ajeite o vestido.",
		"A vilã obediente entrega a página seguinte, em branco. Rosalind não anota fim, aviso nem plano. Serve chá para duas e, à meia-noite e um, brinda a tudo que o autor não previu."],
	"ryu": ["Câmera desligada, Ryu-jin. Sem chat, sem curtida. Sobra alguém quando ninguém vê?",
		"Sobra um cara devendo aluguel que prefere apanhar com plateia. Sem ela dói igual, viu?",
		"Ryu-jin luta a hora inteira sem gravar. Ao notar, entra em pânico e liga a câmera para contar. Assistem doze, os de sempre. Um é a mãe, que pergunta se ele jantou. Ele responde."],
	"casulo": ["O vizinho que mais reclama mora aí dentro: eu. Anote a minha queixa, seu Bon-sik, se tiver coragem.",
		"Anoto em duas vias. Mas diga logo o que incomoda, que queixa guardada vira mofo.",
		"Bon-sik escuta a metade monstro até amanhecer: ela só queria uma cadeira perto da janela. Ele põe duas no hall. O braço continua verde, e o elevador, por coerência, quebrado."],
	"dami": ["Você vendeu de tudo, até o nome. Eu sou o que restou sem preço. Quanto valho?",
		"Depende, tem certificado? Não? Então fica comigo. Essa peça eu não passo adiante.",
		"No forro da bolsa há uma pedrinha sem valor, da primeira escavação de Da-mi. Ela escreve o anúncio, apaga, devolve a pedra à terra e marca o lugar, caso um dia valorize."],
	"sori": ["Largue a corda e ninguém cala o portal. Eles dormem. Só nós duas sabemos ficar de pé.",
		"Eles aprenderam. Há quarenta noites eu não durmo, e hoje a guarda é deles.",
		"So-ri dorme no chão do campanário. Quem subiu até ela se reveza na vigia, com sopa, mudas de planta e discussão. A cidade vive acordada a hora perdida, e ela nem percebe."],
}


## Le do save so o que presta: {id de lutador: true}.
static func le(x: Variant) -> Dictionary:
	var r := {}
	if x is Dictionary:
		for k in x:
			var v: Variant = x[k]
			if k is String and TEXTOS.has(k) and v is bool and v:
				r[k] = true
	return r
