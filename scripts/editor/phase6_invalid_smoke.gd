extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	var service := root.get_node("ShakeService")
	var previous_mode: int = service.mode
	service.mode = 2
	service.remaining = 0.0
	service.shake(1.0, 1.0)
	if service.remaining != 0.0:
		_fail("La opción sin vibración no desactiva el servicio")
		return
	service.mode = 1
	service.shake(1.0, 0.2)
	if service.strength > 0.31:
		_fail("La vibración reducida no limita la intensidad")
		return
	service.mode = 0
	editor.call("_start_drive")
	if editor.get("race_mode") or not editor.get("invalid_message").visible:
		_fail("La carrera inválida no mostró el motivo")
		return
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	var track := editor.get("track") as TrackData
	var count_before := track.pieces.size()
	editor.call("_on_piece_selected", TrackPieceData.Kind.START)
	editor.call("_place_piece", Vector2i(11, 8))
	if track.pieces.size() != count_before or not (editor.get("status_label") as Label).text.contains("salida"):
		_fail("Se aceptó una segunda salida o faltó el mensaje")
		return
	service.mode = previous_mode
	print("OK: servicio de shake, accesibilidad y acciones inválidas")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
