extends CanvasLayer

@onready var placar: RichTextLabel = $Placar
@onready var overlay_vitoria: ColorRect = $OverlayVitoria
@onready var tela_vitoria: Control = $TelaVitoria
@onready var mensagem_vitoria: Label = $TelaVitoria/Conteudo/Mensagem
@onready var botao_reiniciar: Button = $TelaVitoria/Conteudo/Botoes/Reiniciar
@onready var botao_encerrar: Button = $TelaVitoria/Conteudo/Botoes/Encerrar
var audio_vitoria: AudioStreamPlayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if is_instance_valid(tela_vitoria):
		tela_vitoria.process_mode = Node.PROCESS_MODE_ALWAYS
	if is_instance_valid(overlay_vitoria):
		overlay_vitoria.process_mode = Node.PROCESS_MODE_ALWAYS
	audio_vitoria = AudioStreamPlayer.new()
	audio_vitoria.name = "AudioVitoria"
	audio_vitoria.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(audio_vitoria)
	if is_instance_valid(botao_reiniciar):
		botao_reiniciar.pressed.connect(_reiniciar_partida)
	if is_instance_valid(botao_encerrar):
		botao_encerrar.pressed.connect(_encerrar_partida)
	var gerenciador := get_parent().get_node_or_null("bandeira")
	if not gerenciador:
		return
	gerenciador.connect("placar_atualizado", _atualizar_placar)
	gerenciador.connect("vitoria_declarada", _mostrar_vitoria)
	_atualizar_placar(
		int(gerenciador.get("pontuacao_vermelha")),
		int(gerenciador.get("pontuacao_azul"))
	)

func _atualizar_placar(pontuacao_vermelha: int, pontuacao_azul: int) -> void:
	placar.text = "[center][font_size=26][b][color=#ff5555]VERMELHO: %d[/color]    [color=#6699ff]AZUL: %d[/color][/b][/font_size][/center]" % [pontuacao_vermelha, pontuacao_azul]

func _mostrar_vitoria(equipe_vencedora: String) -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if is_instance_valid(mensagem_vitoria):
		mensagem_vitoria.text = "VITÓRIA DA EQUIPE %s" % equipe_vencedora
	if equipe_vencedora == "VERMELHA":
		audio_vitoria.stream = load("res://sounds/AudioComemoracao.ogg")
	else:
		audio_vitoria.stream = load("res://sounds/ÁudioPraQuandoPerder.ogg")
	audio_vitoria.play()
	if is_instance_valid(tela_vitoria):
		tela_vitoria.visible = true
	if is_instance_valid(overlay_vitoria):
		overlay_vitoria.visible = true
	if is_instance_valid(botao_reiniciar):
		botao_reiniciar.grab_focus()

func _reiniciar_partida() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _encerrar_partida() -> void:
	get_tree().quit()
