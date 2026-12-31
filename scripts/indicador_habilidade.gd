extends PanelContainer

const ICONE_ESCUDO: Texture2D = preload("res://addons/icons_habilidades/escudoicon.png")
const ICONE_DASH: Texture2D = preload("res://addons/icons_habilidades/raioicon.png")
const ICONE_GRANADA: Texture2D = preload("res://addons/icons_habilidades/granadaicon.png")

@onready var icone: TextureRect = $Margem/Conteudo/Icone
@onready var nome: Label = $Margem/Conteudo/Texto/Nome
@onready var estado: Label = $Margem/Conteudo/Texto/Estado

var habilidade_personagem: Node = null

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = not get_tree().paused
	var jogador := get_tree().root.find_child("jogador_principal", true, false)
	if is_instance_valid(jogador):
		habilidade_personagem = jogador.get_node_or_null("Habilidades")
		if habilidade_personagem and habilidade_personagem.has_signal("recarga_alterada"):
			habilidade_personagem.recarga_alterada.connect(_atualizar_estado)
	SelecaoHabilidade.habilidade_alterada.connect(_atualizar_habilidade)
	_atualizar_habilidade(SelecaoHabilidade.habilidade_id)
	_atualizar_estado(
		bool(habilidade_personagem.get("em_recarga")) if habilidade_personagem else false,
		float(habilidade_personagem.get("tempo_restante")) if habilidade_personagem else 0.0
	)

func _process(_delta: float) -> void:
	var deve_aparecer := not get_tree().paused
	if visible != deve_aparecer:
		visible = deve_aparecer
	if visible and is_instance_valid(habilidade_personagem) and bool(habilidade_personagem.get("em_recarga")):
		estado.text = "CARREGANDO %.1fs" % float(habilidade_personagem.get("tempo_restante"))

func _atualizar_habilidade(id: String) -> void:
	match id:
		"escudo":
			icone.texture = ICONE_ESCUDO
			nome.text = "ESCUDO"
		"dash":
			icone.texture = ICONE_DASH
			nome.text = "DASH"
		"granada":
			icone.texture = ICONE_GRANADA
			nome.text = "GRANADA"
		_:
			icone.texture = ICONE_ESCUDO
			nome.text = "HABILIDADE"

func _atualizar_estado(em_recarga: bool, tempo: float) -> void:
	estado.modulate = Color(0.45, 0.12, 0.18, 1.0)
	estado.text = "CARREGANDO %.1fs" % tempo if em_recarga else "DISPONÍVEL"
