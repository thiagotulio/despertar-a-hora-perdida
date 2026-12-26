class_name Encontros
## Conversa antes de cada luta da historia: "heroi_rival": [fala do rival, resposta do heroi].
## A voz de cada fala fica em assets/audio/vozes: <rival>_c_<heroi>.wav e <heroi>_r_<rival>.wav.
## Quem nao tem conversa aqui usa Roster.TAUNT e Roster.REPLY.

const FALAS := {
	"seo_yoon": ["Carteiro, o farol não recebe visitas depois da meia-noite.", "Nem encomenda? Está escrito frágil. Não vou garantir nada."],
	"seo_park": ["Ha-jun! Trouxe minhas luvas novas? Que bom, vamos estrear.", "Trouxe. Mas o frete é cobrado em rounds."],
	"seo_elia": ["No meu reino, mensageiros se curvavam antes de falar.", "No meu bairro, a gente toca a campainha e corre."],
	"seo_nara": ["Os seus ecos fazem barulho. As minhas sombras estão irritadas.", "Diz para elas que eu já estou de saída. Atrás de você."],
	"seo_sori": ["Essa carta não devia existir. Eu apaguei a hora em que ela foi escrita.", "Então assine aqui. É para você."],

	"yoon_do": ["A luz do seu farol pisca meio segundo atrasada. Incomoda.", "Ela pisca quando o mar respira. Ajuste o seu relógio."],
	"yoon_cheol": ["Essa lança tem ferrugem de sal. Deixe comigo, faço um preço.", "É o sal que a mantém acordada. Não toque nela."],
	"yoon_theo": ["Um farol sem elevador? Moça, eu tenho um projeto para você.", "São duzentos degraus. Suba todos e depois conversamos."],
	"yoon_gato": ["Você cheira a peixe. Isso foi um elogio. Entregue o peixe.", "Não há peixe, gatinho. Só tempestade."],
	"yoon_sori": ["Naquela hora veio um barco. Você não devia ter visto.", "Eu vejo todos os barcos. E vou trazer esse para casa."],

	"do_park": ["Seu Do! Aquele relógio que o senhor consertou voltou a parar.", "Você deu um soco nele, Tae-ho. De novo."],
	"do_elia": ["Já vi impérios caírem com mais pontualidade do que o senhor.", "Impérios não têm garantia, majestade. Meus relógios, sim."],
	"do_nara": ["O tempo não alcança as sombras.", "Alcança, menina. Só chega em silêncio."],
	"do_mae": ["Relojoeiro! Que horas a taverna abre?", "Abriria agora. É essa a hora que nos roubaram."],
	"do_sori": ["O senhor consertou este sino uma vez. Lembra?", "Lembro. E ele nunca foi feito para levar as horas embora."],

	"park_cheol": ["Punho não precisa de ferreiro. Você é péssimo para os negócios.", "Me faz uma luva, então! Pago quando ganhar um cinturão."],
	"park_theo": ["Vou demolir a sua academia. Calma, é para fazer uma maior.", "Encosta num tijolo dela e quem vira entulho é você."],
	"park_gato": ["Humano barulhento. Você me acordou subindo a escada com esse botijão.", "Foi mal, Bolota! Te trouxe sopa. Depois da luta, tá?"],
	"park_nano": ["A minha IA calculou a sua chance de vitória. Ela pediu para sentar.", "Pergunta para ela quanto dá se eu não parar de levantar."],
	"park_sori": ["Você lutou sozinho naquela noite. Eu apaguei para você descansar.", "Descansar? Eu só quero saber uma coisa: eu ganhei?"],

	"cheol_elia": ["Sua espada tem alma. Rara, neste mundo. Quanto quer por ela?", "Finalmente alguém com bom gosto! Mas essa não está à venda."],
	"cheol_nara": ["Minha foice não quebra. Não preciso de você.", "Toda lâmina quebra, moça. É assim que eu pago o aluguel."],
	"cheol_mae": ["Ferreiro, você me deve uma espada. Eu lhe devo três jarros.", "Quatro jarros! E a espada você perdeu no jogo!"],
	"cheol_rosa": ["Você está no capítulo nove, querido. Morre numa nota de rodapé.", "Nota de rodapé paga direitos? Então eu fico."],
	"cheol_sori": ["A sua melhor espada toca o sino todas as noites. Obrigada por ela.", "De badalo?! Sabe quanto custa o quilo daquele aço?"],

	"elia_theo": ["Uma rainha! Perfeito. Preciso de alguém que assine o alvará.", "Já demiti ministros mais úteis do que você."],
	"elia_gato": ["Eu também já fui poderoso, majestade. Hoje tenho uma almofada.", "Talvez você tenha escolhido melhor do que eu."],
	"elia_nano": ["Ela diz que você tem duas idades. Eu disse que é falta de educação.", "Ela tem razão. E as duas estão perdendo a paciência."],
	"elia_ryu": ["Chat, temos realeza na live! Majestade, manda um beijo!", "Guarde essa coisa, ou eu a congelo na sua mão."],
	"elia_sori": ["Você já viu um mundo acabar. Devia entender o que eu faço.", "Entendo. Foi com boas intenções que o meu acabou."],

	"theo_nara": ["Você construiu em cima do meu portal.", "Com varanda! Já viu o preço do metro quadrado das sombras?"],
	"theo_mae": ["O telhado do templo tem um furo. Dizem que você conserta.", "Conserto! Em troca do templo. Brincadeira. Mais ou menos."],
	"theo_rosa": ["Eu li o seu contrato inteiro. Até as letrinhas.", "Ninguém nunca leu as letrinhas. Estou com medo e apaixonado."],
	"theo_casulo": ["Obra depois das dez, senhor Graham? O regimento é claro.", "Tenho alvará! Está escrito a lápis, mas é alvará."],
	"theo_sori": ["Cada hora que eu tiro protege as suas paredes.", "Cada hora que você tira me custa quarenta sacos de cimento!"],

	"nara_gato": ["Suas sombras comeram o meu atum.", "Elas não comem. Mas uma delas ficou com vergonha."],
	"nara_nano": ["A IA contou cento e doze sombras. Ela quer saber se tem mais.", "Cento e treze. Olhe para trás."],
	"nara_ryu": ["Caçadora solitária na área! Fala alguma coisa para o chat!", "Desligue."],
	"nara_dami": ["Essa foice é do século doze. Eu tenho um comprador ótimo.", "Ela escolheu a mim. Experimente segurar."],
	"nara_sori": ["O que mora no portal sabe o seu nome, Nara. Eu o mantenho dormindo.", "Então acorde. Ele tem contas a prestar."],

	"gato_mae": ["Gatinho! Venha cá, a tia Mae-hwa tem um bolinho.", "Eu não sou gatinho. O bolinho é de quê?"],
	"gato_rosa": ["Um gato que fala. No livro, você era só um tapete.", "E você era a vilã. Os dois mal escalados."],
	"gato_casulo": ["O condomínio não aceita animais, seu Bolota.", "Eu moro no telhado. Quem não aceita você sou eu."],
	"gato_seo": ["Mestre Bolota? Tenho aqui uma caixa de sachês no seu nome.", "Deixe a caixa. Leve os sachês. Não, espere. Deixe tudo."],
	"gato_sori": ["Você já foi o trovão mais temido do céu. O que aconteceu?", "O atum aconteceu. E você toca esse sino na hora do jantar."],

	"mae_nano": ["A IA diz que você está com três graus de inclinação.", "Diga a ela que quem está torto é o chão."],
	"mae_ryu": ["Mestra, ensina um golpe para o canal! Valendo mil curtidas!", "Primeira lição: segure este jarro. Segunda: não derrube."],
	"mae_dami": ["Esses jarros são da dinastia Joseon. Você bebe neles?", "Claro. Vazios eles não servem para nada."],
	"mae_yoon": ["Você está cambaleando, mestra. O vento está forte hoje.", "Não é o vento, menina. É a terceira jarra."],
	"mae_sori": ["Durma, mestra. Quem dorme não sente falta da hora.", "Moça, você fechou a taverna. Isso não se perdoa."],

	"nano_rosa": ["Uma voz na sua cabeça? Que clichê de romance barato.", "Ela disse que você também é personagem. Eu não disse nada."],
	"nano_casulo": ["O wi-fi do bloco B sumiu desde que você chegou, rapaz.", "Foi ela. Desculpe. Ela disse que a senha era fraca."],
	"nano_seo": ["Pacote para Jin Mu-gyeol: um cabo de três metros.", "Finalmente! Ela pede isso há mil anos."],
	"nano_do": ["Mil anos de tradição, e você obedece a um relógio que fala.", "Ela não é relógio, senhor. Agora ela ficou ofendida."],
	"nano_sori": ["Essa voz na sua cabeça. Ela também ouve o que mora no portal.", "Ela disse que ouve. E que ele tem péssima conexão."],

	"rosa_ryu": ["Uma vilã de verdade! Chat, quem acha que ela perde digita um!", "Querido, quem narra esta cena sou eu."],
	"rosa_dami": ["Esse colar é autêntico. Que pena, eu ia ser sua amiga.", "Toque nele e descubra o que há dentro da sombrinha."],
	"rosa_yoon": ["O mar trouxe um livro com o seu nome. A última página está molhada.", "Ótimo. Que a tinta escorra toda."],
	"rosa_park": ["Dona, eu não luto com quem está de vestido de festa.", "Que cavalheiro. Pena que eu luto com quem está de bermuda."],
	"rosa_sori": ["Eu apaguei a sua meia-noite. De nada.", "Você roubou a minha cena, querida. Devolva a página."],

	"ryu_casulo": ["Senhor Ryu-jin. Sobre o aluguel, e sobre o barulho.", "Seu Bon-sik! Chat, disfarça. Finge que é gravação."],
	"ryu_seo": ["Entrega para o Rei da Transmissão. É uma cobrança.", "Devolve ao remetente! Diz que eu mudei de beco!"],
	"ryu_do": ["Este aparelho está gravando? Está sete segundos atrasado.", "É o atraso da live, mestre! O senhor já apanhou no futuro!"],
	"ryu_cheol": ["Você me deve um suporte de câmera em aço dobrado.", "Paguei em divulgação! Três pessoas perguntaram de você!"],
	"ryu_sori": ["Toda noite eu desligo a sua voz por uma hora. A cidade agradece.", "Então era você! Chat, achamos quem derruba a live!"],

	"casulo_dami": ["Boa noite. Estou só vendo o quadro do hall. E medindo.", "É do condomínio, moça. E está parafusado. No meu braço."],
	"casulo_yoon": ["O senhor carrega um monstro. Ele tem medo do escuro?", "Tem. Por isso eu deixo a luz do corredor acesa."],
	"casulo_park": ["Seu Bon-sik! O elevador continua quebrado?", "Continua. Mas a sua panturrilha está uma beleza, meu filho."],
	"casulo_elia": ["Essa coisa no seu braço já devorou reinos. Eu a reconheço.", "Aqui ela só rega as plantas, senhora. É um recomeço."],
	"casulo_sori": ["Ninguém nunca subiu até aqui para reclamar do barulho.", "Há sempre uma primeira vez. Assine a advertência, por favor."],

	"dami_seo": ["Oh Da-mi? Tenho doze intimações de doze museus para você.", "Ela viajou. Eu sou a irmã gêmea. Bonita a sua bolsa."],
	"dami_do": ["Esse relógio que você vende é meu. Fui eu que fiz.", "Então o senhor pode confirmar que é antigo!"],
	"dami_cheol": ["Uma espada minha apareceu num leilão. Por dez vezes o preço.", "Viu? Eu valorizo o artista. Fico só com noventa por cento."],
	"dami_theo": ["Achei uma tumba na minha obra. Já virou estacionamento.", "Estacionamento?! Isso, sim, é crime contra o patrimônio!"],
	"dami_sori": ["O sino não se rouba. Quem o leva, leva as horas com ele.", "Ótimo argumento de venda. Vou pôr no anúncio."],

	"sori_yoon": ["A sua badalada apaga o meu farol. Por quê?", "Porque a luz chama. E o que vem não é um barco."],
	"sori_park": ["Você desceu da torre? Nossa, está com cara de quem não dorme.", "Há quarenta noites. Deite-se, Tae-ho. Durma por mim."],
	"sori_elia": ["Quem decide sozinha pelo povo acaba sozinha. Eu fui assim.", "E se eu largar a corda, rainha, quem segura o portal?"],
	"sori_nara": ["Ele acordou. Está comigo agora. Pode parar de tocar.", "Se isso fosse verdade, caçadora, eu já teria silêncio."],
}


static func fala_rival(heroi: String, rival: String) -> String:
	return FALAS[heroi + "_" + rival][0] if FALAS.has(heroi + "_" + rival) else Roster.TAUNT[rival]


static func fala_heroi(heroi: String, rival: String) -> String:
	return FALAS[heroi + "_" + rival][1] if FALAS.has(heroi + "_" + rival) else Roster.REPLY[heroi]


## Toca a conversa com a voz de cada um; sem o arquivo proprio, usa a fala geral so se o texto tambem for o geral.
static func toca(v: Vozes, heroi: String, rival: String, abre := false) -> void:
	var l := [[heroi, "motivo"]] if abre else []
	if FALAS.has(heroi + "_" + rival):
		l += [[rival, "c_" + heroi], [heroi, "r_" + rival]]
	else:
		l += [[rival, "prov"], [heroi, "resp"]]
	v.fala(l)
