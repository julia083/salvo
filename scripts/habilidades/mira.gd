extends Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atualizar()

func _process(_delta: float) -> void:
	_atualizar()

func _atualizar() -> void:
	visible = not get_tree().paused and SelecaoHabilidade.habilidade_id == "granada"
