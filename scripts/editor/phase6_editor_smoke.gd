extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	var cards: Array[PieceCard] = editor.get("piece_buttons")
	if cards.size() != TrackEditorTools.TOOLBAR.size() or editor.get("bottom_bar") == null:
		_fail("La barra no contiene todas las herramientas del catálogo")
		return
	for i in range(cards.size()):
		var tool := TrackEditorTools.TOOLBAR[i]
		if cards[i].piece_kind != tool.kind or cards[i].shortcut_label != OS.get_keycode_string(tool.key):
			_fail("Tarjeta o atajo incorrecto: " + tool.title)
			return
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	var track := editor.get("track") as TrackData
	var first_piece := track.pieces[0]
	var old_count := track.pieces.size()
	editor.call("_select_tool", TrackEditorTools.ERASE)
	if editor.get("selected_kind") != TrackEditorTools.ERASE or editor.get("ghost").visible:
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
