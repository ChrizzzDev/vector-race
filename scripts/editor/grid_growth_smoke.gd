extends SceneTree

func _initialize() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check", editor)

func _check(editor: Node) -> void:
	var track := editor.get("track") as TrackData
	editor.call("_on_piece_selected", TrackPieceData.Kind.WIDE_CORNER)
	editor.call("_place_piece", Vector2i(11, 8))
	if track.grid_width != 14 or track.grid_height != 11 or track.pieces.size() != 1:
		_fail("La curva del borde no expandió la cuadrícula y su margen")
		return
	var ground := editor.get("editor_ground") as MeshInstance3D
	if (ground.mesh as PlaneMesh).size != Vector2(14, 11):
		_fail("El plano visual no siguió el tamaño de la pista")
		return
	var copy := track.duplicate_track()
	if copy.grid_width != 14 or copy.grid_height != 11:
		_fail("La copia para guardar perdió el tamaño de la cuadrícula")
		return
	var edge_track := TrackData.new()
	edge_track.expand_for_piece(TrackPieceData.new(TrackPieceData.Kind.STRAIGHT, Vector2i.ZERO))
	if edge_track.grid_origin != Vector2i(-1, -1) or edge_track.grid_width != 13 or edge_track.grid_height != 10:
		_fail("La cuadrícula no crece hacia la izquierda y arriba")
		return
	edge_track.grid_origin = Vector2i.ZERO
	edge_track.grid_width = TrackData.MAX_WIDTH
	edge_track.grid_height = TrackData.MAX_HEIGHT
	if edge_track.can_fit_piece(TrackPieceData.new(TrackPieceData.Kind.WIDE_CORNER, Vector2i(23, 17))):
		_fail("Se aceptó una pieza que rebasa el límite")
		return
	if not edge_track.can_fit_piece(TrackPieceData.new(TrackPieceData.Kind.STRAIGHT, Vector2i(23, 17))):
		_fail("Se rechazó una pieza que sí cabe en el límite")
		return
	print("OK: expansión, margen, cuatro bordes y límite de 24 × 18")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
