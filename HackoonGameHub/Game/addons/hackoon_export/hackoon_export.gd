@tool
extends EditorExportPlugin

## Copia o PostgreSQL portátil para a pasta do executável exportado.
##
## O projeto usa um PostgreSQL embutido (pgsql/linux ou pgsql/pgsql). O PCK do
## Godot não executa binários, então eles precisam ficar no sistema de arquivos,
## ao lado do .exe/.x86_64. Este plugin faz essa cópia automaticamente no fim
## de cada exportação.

const PASTA_ORIGEM := "../pgsql"

var _export_path: String = ""
var _plataforma: String = ""

func _get_name() -> String:
	return "Hackoon DB Export"

func _export_begin(features: PackedStringArray, is_debug: bool, path: String, flags: int) -> void:
	_export_path = path
	_plataforma = ""

	for feature in features:
		var nome := str(feature)

		if nome == "windows":
			_plataforma = "windows"
		elif nome == "linux":
			_plataforma = "linux"

	if _plataforma != "":
		print("[Hackoon DB] Exportação %s detectada. Alvo: %s" % [_plataforma, _export_path])
	else:
		print("[Hackoon DB] Exportação sem PostgreSQL embutido (features: %s)." % str(features))

func _export_end() -> void:
	if _plataforma == "" or _export_path.is_empty():
		return

	var raiz_projeto := ProjectSettings.globalize_path("res://")
	var pasta_origem := "pgsql" if _plataforma == "windows" else "linux"
	var origem := raiz_projeto.path_join(PASTA_ORIGEM).path_join(pasta_origem).simplify_path()

	if not DirAccess.dir_exists_absolute(origem):
		push_error("[Hackoon DB] PostgreSQL não encontrado em: " + origem)
		return

	var destino := _export_path.get_base_dir().path_join("pgsql").path_join(_plataforma)
	print("[Hackoon DB] Copiando PostgreSQL de '%s' para '%s'..." % [origem, destino])

	if not _copiar_diretorio(origem, destino):
		push_error("[Hackoon DB] Falha ao copiar o PostgreSQL para o executável.")
		return

	if _plataforma == "linux":
		_dar_permissao_execucao(destino.path_join("bin"))

	print("[Hackoon DB] PostgreSQL pronto ao lado do executável.")

func _copiar_diretorio(origem: String, destino: String) -> bool:
	var erro := DirAccess.make_dir_recursive_absolute(destino)

	if erro != OK:
		push_error("[Hackoon DB] Não foi possível criar '%s' (erro %d)." % [destino, erro])
		return false

	var dir := DirAccess.open(origem)

	if dir == null:
		push_error("[Hackoon DB] Não foi possível abrir '%s'." % origem)
		return false

	for arquivo in dir.get_files():
		if _ignorar(arquivo):
			continue

		var de := origem.path_join(arquivo)
		var para := destino.path_join(arquivo)
		var erro_copia := DirAccess.copy_absolute(de, para)

		if erro_copia != OK:
			push_error("[Hackoon DB] Falha ao copiar '%s' (erro %d)." % [de, erro_copia])

	for subpasta in dir.get_directories():
		if subpasta == "data" or subpasta == ".git":
			continue

		_copiar_diretorio(origem.path_join(subpasta), destino.path_join(subpasta))

	return true

func _ignorar(arquivo: String) -> bool:
	return arquivo == "postgres.log" \
		or arquivo == "postgres.pid" \
		or arquivo == ".DS_Store" \
		or arquivo.ends_with(".log")

func _dar_permissao_execucao(pasta_bin: String) -> void:
	for arquivo in DirAccess.get_files_at(pasta_bin):
		OS.execute("chmod", ["+x", pasta_bin.path_join(arquivo)])
