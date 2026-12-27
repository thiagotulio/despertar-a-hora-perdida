class_name Arquivo
## Ler e gravar arquivos do jogo conferindo o resultado: nada falha calado.


## Le um JSON do jogo. Arquivo ausente, estragado ou do tipo errado vira null, com o motivo no registro.
static func json(caminho: String, tipo: int) -> Variant:
	if not FileAccess.file_exists(caminho):
		push_error("Arquivo do jogo nao encontrado: %s" % caminho)
		return null
	var j := JSON.new()
	if j.parse(FileAccess.get_file_as_string(caminho)) != OK:
		push_error("JSON estragado em %s, linha %d: %s" % [caminho, j.get_error_line(), j.get_error_message()])
		return null
	if typeof(j.data) != tipo:
		push_error("JSON de tipo inesperado em %s: %s" % [caminho, type_string(typeof(j.data))])
		return null
	return j.data


## Grava num arquivo novo e so entao troca pelo antigo: se faltar espaco ou luz no meio, o save anterior continua inteiro.
static func grava(cf: ConfigFile, caminho: String) -> bool:
	var novo := caminho + ".novo"
	var erro := cf.save(novo)
	if erro == OK:
		erro = DirAccess.rename_absolute(novo, caminho)
	if erro != OK:
		push_warning("Nao deu para gravar %s: %s" % [caminho, error_string(erro)])
	return erro == OK


## Save que existe mas nao abre: guarda uma copia antes que o jogo grave por cima.
static func abre(cf: ConfigFile, caminho: String) -> bool:
	if not FileAccess.file_exists(caminho):
		return false
	var erro := cf.load(caminho)
	if erro != OK:
		push_warning("Save estragado: %s (%s). Copia em %s.estragado" % [caminho, error_string(erro), caminho])
		DirAccess.copy_absolute(caminho, caminho + ".estragado")
	return erro == OK
