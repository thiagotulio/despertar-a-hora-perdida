extends RefCounted
## Os quatro desafios proprios de cada lutador, do mais facil ao mais dificil; o primeiro usa o golpe de assinatura.
## Os campos estao explicados em desafios.gd. ferramentas/testa_provas.gd confere que a demonstracao completa todos.

const LISTA := {
	"seo": [
		{"name":"Vai e Volta","seq":["back","fwd"],"tip":"Trás + {heavy} corta e salta para trás. Aperte {heavy} de novo para voltar rasgando."},
		{"name":"Entrega Expressa","seq":["light1","back","special2"],"tip":"Do fraco para o corte, e as cartas saem com {down} + {special}."},
		{"name":"Destinatário Ausente","seq":["light1","light2","back","fwd"],"tip":"Dois fracos, corta, some e volta com {heavy}."},
		{"name":"Cem Ecos na Porta","seq":["light1","light2","light3","back","special","ult"],"tip":"Três fracos, trás + {heavy}, habilidade e suprema, sem respirar."},
	],
	"yoon": [
		{"name":"Devolvido ao Remetente","seq":["back"],"tip":"O boneco atira. Gire o cajado (trás + {heavy}) quando a seta chegar perto.","boneco":"atira","req":"devolveu","d":3.6},
		{"name":"Maré que Sobe","seq":["special2","light1","light2","light3"],"tip":"O gêiser ({down} + {special}) levanta o rival. Espere cair e emende os fracos."},
		{"name":"Farol Aceso","seq":["light1","light2","light3","back","ult"],"tip":"Três fracos, a roda do cajado e o facho."},
		{"name":"Ressaca do Século","seq":["light1","light2","light3","fwd","special","ult"],"tip":"Frente + {heavy} no terceiro fraco, depois o orbe e a suprema."},
	],
	"do": [
		{"name":"Meio Segundo Antes","seq":["back"],"tip":"Espere o golpe do boneco e aperte trás + {heavy}: a espada apara e devolve.","boneco":"ataca","req":"aparou"},
		{"name":"Ponteiro Parado","seq":["back","special2"],"tip":"O corte da postura emenda no relógio: {down} + {special}."},
		{"name":"Hora Remendada","seq":["light1","light2","light3","special2","light1"],"tip":"O relógio trava o rival. Bata de novo com o fraco."},
		{"name":"Doze Badaladas","seq":["light1","light2","light3","fwd","special","ult"],"tip":"Frente + {heavy}, corte do ponteiro e Meia-Noite em Ponto."},
	],
	"park": [
		{"name":"Esquiva de Escada","seq":["back"],"tip":"Quando o boneco armar o golpe, trás + {heavy}: desvie e volte com o cruzado.","boneco":"ataca","req":"desviou"},
		{"name":"Um Dois Sobe","seq":["light1","light2","special2"],"tip":"Dois fracos e o gancho ascendente ({down} + {special})."},
		{"name":"Varrendo o Bairro","seq":["light1","light2","low","special","ult"],"tip":"Rasteira no lugar do terceiro fraco, rajada e Último Round."},
		{"name":"Décimo Segundo Assalto","seq":["light1","light2","light3","heavy","air","air2","air3","special","ult"],"tip":"Suba batendo e, ao descer, rajada e suprema."},
	],
	"cheol": [
		{"name":"Ferro no Fogo","seq":["back"],"tip":"Aguente o golpe do boneco no preparo: trás + {heavy} quando ele atacar.","boneco":"ataca","req":"aguentou"},
		{"name":"Bigorna e Brasa","seq":["back","special"],"tip":"A martelada abre caminho para a fornalha."},
		{"name":"Juros e Correção","seq":["light1","light2","light3","back","special"],"tip":"Três fracos, Aço Quente e fogo pelo chão."},
		{"name":"Dívida Quitada","seq":["light1","light2","light3","heavy","air","air2","air3","ult"],"tip":"Combo no chão, no ar e a Obra-Prima para fechar."},
	],
	"elia": [
		{"name":"Piso Escorregadio","seq":["back"],"tip":"Trás + {heavy} deixa gelo no chão. Espere o boneco pisar nele.","boneco":"avanca","req":"gelo","d":2.8},
		{"name":"Corte e Relâmpago","seq":["light1","back","special2"],"tip":"Do gelo ao raio: {down} + {special} no fim."},
		{"name":"Duas Coroas","seq":["light1","light2","light3","special","special2"],"tip":"Lança de gelo e, com o rival preso, o passo do raio."},
		{"name":"Tempestade Real","seq":["light1","light2","light3","heavy","air","air2","air3","special2"],"tip":"Suba com o forte e desça feita relâmpago."},
	],
	"theo": [
		{"name":"Ordem de Despejo","seq":["light1","back"],"tip":"A pazada (trás + {heavy}) joga o rival longe. Na parede, ele quica."},
		{"name":"Demolição Controlada","seq":["heavy","special2","light1"],"tip":"Forte, dinamite ({down} + {special}) e um fraco em quem caiu nela."},
		{"name":"Pavio Curto","seq":["special2","light1","light2","light3"],"tip":"Solte a dinamite e prepare os fracos para quando ela estourar."},
		{"name":"Cronograma Estourado","seq":["light1","light2","light3","special2","light1"],"tip":"Três fracos, dinamite e mais um fraco, dentro do prazo."},
	],
	"nara": [
		{"name":"Troca de Turno","seq":["back"],"tip":"Trás + {heavy} engancha o rival e o joga para trás dela."},
		{"name":"Sombra nas Costas","seq":["special2","heavy"],"tip":"A sombra ({down} + {special}) segura o rival para o seu forte."},
		{"name":"Caçada em Dupla","seq":["special2","heavy","air","air2","air3"],"tip":"Sombra, forte e {up} para terminar no ar."},
		{"name":"Colheita da Meia-Noite","seq":["light1","light2","light3","special","light1","light2","light3"],"tip":"A foice puxa de volta: recomece os fracos."},
	],
	"gato": [
		{"name":"Era Só Brincadeira","seq":["back"],"tip":"Finte primeiro: trás + {heavy} e continue segurando trás. Depois acerte o bote de verdade.","req":"fintou","d":2.2},
		{"name":"Cuspiu o Problema","seq":["heavy","special"],"tip":"Forte e bola de pelo. Simples e nojento."},
		{"name":"Barriga de Trovão","seq":["light1","light2","light3","back"],"tip":"Três fracos e o bote de barriga."},
		{"name":"Seis Patadas de Atum","seq":["light1","light2","light3","light1","light2","light3"],"tip":"Espere o terceiro golpe acabar e comece tudo de novo."},
	],
	"mae": [
		{"name":"Perdão, Tropecei","seq":["back"],"tip":"O boneco só defende. Trás + {heavy} passa por ele e corta pelas costas.","boneco":"defende"},
		{"name":"Retorno Desastrado","seq":["back","light1","light2","light3"],"tip":"Tropece até as costas dele e emende os fracos."},
		{"name":"Gafe Monumental","seq":["light1","light2","light3","special","ult"],"tip":"Três fracos, habilidade e suprema."},
		{"name":"Vexame em Cadeia","seq":["light1","light2","light3","fwd","special","ult"],"tip":"Frente + {heavy} no meio do caminho, sem perder a compostura."},
	],
	"nano": [
		{"name":"Venha Cá","seq":["back","special"],"tip":"O punho de metal (trás + {heavy}) puxa o rival. Aproveite com a habilidade.","d":1.8},
		{"name":"Cabo de Aço","seq":["light1","light2","light3","back","special2"],"tip":"Três fracos, puxa e {down} + {special}."},
		{"name":"Campo Magnético","seq":["light1","special2","light1","light2","light3"],"tip":"Use a segunda habilidade no primeiro fraco e siga batendo."},
		{"name":"Sobrecarga Total","seq":["light1","light2","light3","heavy","air","air2","air3","ult"],"tip":"Chão, ar e a suprema na descida."},
	],
	"rosa": [
		{"name":"Adeus com Flecha","seq":["back"],"tip":"Trás + {heavy} salta para longe e atira uma seta curta.","d":2.2},
		{"name":"Cortesia Afiada","seq":["light1","special2"],"tip":"Um fraco e a segunda habilidade: {down} + {special}."},
		{"name":"Reverência Baixa","seq":["light1","light2","low","special2"],"tip":"Rasteira no lugar do terceiro fraco, e logo a habilidade."},
		{"name":"Grande Despedida","seq":["light1","light2","light3","fwd","special","ult"],"tip":"Frente + {heavy}, habilidade e suprema. Saia aplaudida."},
	],
	"ryu": [
		{"name":"Parte Um, Dois e Três","seq":["back","back2","back3"],"tip":"Trás + {heavy}, depois {heavy} mais duas vezes. A terceira parte derruba."},
		{"name":"Gostou? Deixe o Like","seq":["light1","back","special"],"tip":"Um fraco, a primeira parte do vídeo e a habilidade."},
		{"name":"Transmissão Ao Vivo","seq":["back","back2","back3","special"],"tip":"As três partes e, sem cortar o vídeo, a habilidade."},
		{"name":"Maratona sem Cortes","seq":["light1","light2","light3","back","back2","back3"],"tip":"Três fracos e as três partes do vídeo."},
	],
	"casulo": [
		{"name":"Abraço sem Aviso","seq":["back"],"tip":"O boneco só defende. Trás + {heavy} passa pela defesa.","boneco":"defende"},
		{"name":"Aperto Prolongado","seq":["back","special2"],"tip":"Do abraço direto para {down} + {special}."},
		{"name":"Tapete de Boas-Vindas","seq":["light1","light2","low","special2"],"tip":"Rasteira no terceiro tempo e segunda habilidade."},
		{"name":"Reunião de Condomínio","seq":["light1","light2","light3","fwd","special","ult"],"tip":"Ninguém sai antes da suprema."},
	],
	"dami": [
		{"name":"Dedos Ligeiros","seq":["back"],"tip":"Trás + {heavy}: o chicote rouba mana do boneco e ela recua."},
		{"name":"Carteira Vazia","seq":["light1","back","special"],"tip":"Fraco, roubo e habilidade."},
		{"name":"Troco Devolvido","seq":["light1","light2","light3","back","special"],"tip":"Três fracos, roubo de mana e habilidade."},
		{"name":"Limpa Completa","seq":["light1","light2","light3","heavy","light1","light2","light3"],"tip":"Depois do forte, recomece os fracos com o rival ainda no ar."},
	],
	"sori": [
		{"name":"Sino Rachado","seq":["back","light1"],"tip":"O boneco só defende. Segure trás até carregar, quebre a defesa e bata com o fraco.","boneco":"defende","req":"quebrou"},
		{"name":"Malho e Volta","seq":["heavy","special2"],"tip":"Forte e o malho arremessado: {down} + {special}."},
		{"name":"Eco no Campanário","seq":["special2","heavy","air","air2","air3"],"tip":"O malho vai, o forte levanta e você sobe junto."},
		{"name":"A Hora Impossível","seq":["light1","light2","light3","heavy","air","air2","air3","light1"],"tip":"Desça dos aéreos e ainda acerte mais um fraco."},
	],
}
