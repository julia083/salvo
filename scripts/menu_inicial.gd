extends Control

## Nomes dos nós dos botões (ajuste se os seus forem diferentes)
@export var nome_btn_jogar: String = "btn_jogar"
@export var nome_btn_tutorial: String = "btn_tutorial"
@export var nome_btn_sair: String = "btn_sair"
## Nome de um painel opcional com o texto do tutorial
@export var nome_painel_tutorial: String = "PainelTutorial"

var painel_tutorial: Control = null

func _ready() -> void:
	# O menu continua funcionando mesmo com o jogo pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	_conectar_botao(nome_btn_jogar, _on_btn_jogar_pressed)
	_conectar_botao(nome_btn_tutorial, _on_btn_tutorial_pressed)
	_conectar_botao(nome_btn_sair, _on_btn_sair_pressed)

	painel_tutorial = find_child(nome_painel_tutorial, true, false) as Control
	if painel_tutorial:
		painel_tutorial.visible = false

func _conectar_botao(nome: String, funcao: Callable) -> void:
	var botao := find_child(nome, true, false) as BaseButton
	if botao:
		botao.pressed.connect(funcao)
	else:
		push_warning("Menu: botão '%s' não encontrado." % nome)

func _on_btn_jogar_pressed() -> void:
	get_tree().paused = false
	# Se o jogador captura o mouse, descomente a linha abaixo:
	# Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	var pai := get_parent()
	if pai is CanvasLayer:
		pai.queue_free()
	else:
		queue_free()

func _on_btn_tutorial_pressed() -> void:
	if painel_tutorial:
		painel_tutorial.visible = not painel_tutorial.visible

func _on_btn_sair_pressed() -> void:
	get_tree().quit()
