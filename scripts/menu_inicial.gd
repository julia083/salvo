extends Control

## Nomes dos nós dos botões
@export var nome_btn_jogar: String = "btn_jogar"
@export var nome_btn_tutorial: String = "botao_tutorial"
@export var nome_btn_sair: String = "btn_sair"
## Cena do tutorial jogável interativo
@export_file("*.tscn") var cena_tutorial: String = "res://scenes/tutorial.tscn"
## Nome de um painel opcional com o texto do tutorial
@export var nome_painel_tutorial: String = "PainelTutorial"

var painel_tutorial: Control = null
var botoes_habilidade: Dictionary = {}

func _ready() -> void:
	if get_tree().root.has_meta("pular_menu_inicial") and bool(get_tree().root.get_meta("pular_menu_inicial")):
		get_tree().root.remove_meta("pular_menu_inicial")
		get_tree().paused = false
		_exibir_placar()
		_fechar_menu()
		return

	# O menu continua funcionando mesmo com o jogo pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_conectar_botao(nome_btn_jogar, _on_btn_jogar_pressed)
	_conectar_botao_tutorial()
	_conectar_botao(nome_btn_sair, _on_btn_sair_pressed)
	_configurar_selecao_habilidade()

	painel_tutorial = find_child(nome_painel_tutorial, true, false) as Control
	if painel_tutorial:
		painel_tutorial.visible = false

func _conectar_botao(nome: String, funcao: Callable) -> void:
	var botao := find_child(nome, true, false) as BaseButton
	if botao:
		if not botao.pressed.is_connected(funcao):
			botao.pressed.connect(funcao)
	else:
		push_warning("Menu: botão '%s' não encontrado." % nome)

func _conectar_botao_tutorial() -> void:
	var botao := find_child(nome_btn_tutorial, true, false) as BaseButton
	if not botao and nome_btn_tutorial != "btn_tutorial":
		botao = find_child("btn_tutorial", true, false) as BaseButton
	if not botao and nome_btn_tutorial != "botao_tutorial":
		botao = find_child("botao_tutorial", true, false) as BaseButton

	if botao:
		if not botao.pressed.is_connected(_on_btn_tutorial_pressed):
			botao.pressed.connect(_on_btn_tutorial_pressed)
	else:
		push_warning("Menu: botão de tutorial '%s' não encontrado." % nome_btn_tutorial)

func _fechar_menu() -> void:
	queue_free()

func _exibir_placar() -> void:
	var camada_hud := get_parent()
	if camada_hud is CanvasLayer:
		var placar := camada_hud.get_node_or_null("Placar")
		if placar:
			placar.visible = true

func _on_btn_jogar_pressed() -> void:
	get_tree().paused = false
	_exibir_placar()
	# Se o jogador captura o mouse, descomente a linha abaixo:
	# Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_fechar_menu()

func _configurar_selecao_habilidade() -> void:
	var opcoes := {
		"escudo": "Escudo\nBobby: bloqueia 1 toque",
		"dash": "Dash\nSilver: avanço rápido",
		"granada": "Granada\nLuppy: descongela em área",
	}
	for id in opcoes:
		var botao := find_child("btn_habilidade_" + id, true, false) as Button
		if not botao:
			continue
		botao.text = opcoes[id]
		botoes_habilidade[id] = botao
		var callback := Callable(self, "_selecionar_habilidade").bind(id)
		if not botao.pressed.is_connected(callback):
			botao.pressed.connect(callback)
	_atualizar_botoes_habilidade()

func _selecionar_habilidade(id: String) -> void:
	SelecaoHabilidade.selecionar(id)
	_atualizar_botoes_habilidade()

func _atualizar_botoes_habilidade() -> void:
	for id in botoes_habilidade:
		var botao: Button = botoes_habilidade[id]
		var selecionado: bool = id == SelecaoHabilidade.habilidade_id
		botao.button_pressed = selecionado
		botao.modulate = Color(1.0, 0.92, 0.55) if selecionado else Color(0.78, 0.82, 0.9)

func _on_btn_tutorial_pressed() -> void:
	if ResourceLoader.exists(cena_tutorial):
		get_tree().paused = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file(cena_tutorial)
		return

	if painel_tutorial:
		painel_tutorial.visible = not painel_tutorial.visible

func _on_btn_sair_pressed() -> void:
	get_tree().quit()
