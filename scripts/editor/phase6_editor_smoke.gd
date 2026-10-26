extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	if editor.get("piece_buttons").size() != 10 or editor.get("bottom_bar") == null:
		_fail("La barra no contiene las diez tarjetas")
		return
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	var track := editor.get("track") as TrackData
	var first_piece := track.pieces[0]
	var old_count := track.pieces.size()
	editor.call("_on_piece_selected", 6)
	if editor.get("selected_kind") != -1 or editor.get("ghost").visible:
		_fail("La tarjeta Borrar no activa el modo de borrado")
		return
	editor.call("_erase_piece", first_piece.cell)
	if track.pieces.size() != old_count - 1:
		_fail("El modo Borrar no quitó la pieza")
		return
	var other := track.pieces[0]
	var view := TrackPieceView.new()
	root.add_child(view)
	view.setup(other)
	if view.body.get_child_count() < 3:
		_fail("La pieza no tiene marcas visibles")
		return
	print("OK: barra, borrado y detalles de pista")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
