#!/usr/bin/env bash
# Roda todos os testes do jogo, sem janela e ao mesmo tempo. Sai com erro se algum falhar.
#   GODOT=/caminho/do/godot bash ferramentas/roda_testes.sh [pasta dos registros]
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-godot}"
SAIDA="${1:-$(mktemp -d)}"
mkdir -p "$SAIDA"
command -v "$GODOT" > /dev/null || { echo "Godot nao encontrado. Aponte com GODOT=/caminho/do/godot"; exit 1; }

echo "Importando imagens e sons..."
"$GODOT" --headless --path . --import > "$SAIDA/importa.log" 2>&1

roda() {  # nome, roteiro, opcoes
	local nome=$1 log="$SAIDA/$1.log" rc
	timeout "${LIMITE:-600}" "$GODOT" --headless --audio-driver Dummy --fixed-fps 60 --path . -s "res://ferramentas/$2.gd" -- --perfil "teste_$nome" "${@:3}" > "$log" 2>&1
	rc=$?
	# um erro de script nao derruba o Godot: precisa ser procurado no registro
	if [ $rc -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error" "$log" || ! grep -q "TESTES FIM falhas=0" "$log"; then
		echo "FALHOU  $nome (saida $rc)"
		grep -E "^FALHA|^FUZZ|SCRIPT ERROR|Parse Error" "$log" | sort | uniq -c | head -20
		return 1
	fi
	echo "ok      $nome ($(grep -c '^ok' "$log") provas)"
}

pids=()
roda luta testa_luta & pids+=($!)
roda reforco testa_reforco & pids+=($!)
for k in 0 1 2 3; do roda "mistura$k" testa_mistura --parte $k 4 & pids+=($!); done
roda estilos testa_mistura --so sombra_estilos & pids+=($!)
roda assinatura testa_assinatura & pids+=($!)
roda provas testa_provas & pids+=($!)
roda contratos testa_contratos & pids+=($!)
roda replay testa_replay & pids+=($!)
roda casa testa_casa & pids+=($!)
roda telas testa_telas & pids+=($!)
roda escola testa_escola & pids+=($!)
roda dados testa_dados & pids+=($!)
roda travessia testa_travessia & pids+=($!)
roda fuzz testa_luta --fuzz "${SEMENTE:-500}" "${LUTAS:-8}" & pids+=($!)
for k in 1 2; do roda "macaco$k" testa_macaco --semente "$k" --gestos 4000 & pids+=($!); done
falhou=0
for p in "${pids[@]}"; do wait "$p" || falhou=1; done
exit $falhou
