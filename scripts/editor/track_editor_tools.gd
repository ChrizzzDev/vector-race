class_name TrackEditorTools
extends RefCounted

# Los valores negativos identifican herramientas que no son piezas de carretera.
enum { ERASE = -1, CHECKPOINT = -2, BOOST = -3, OIL = -4, SAND = -5 }

const SURFACE_KINDS := {
	BOOST: SurfaceZoneData.Kind.BOOST,
	OIL: SurfaceZoneData.Kind.OIL,
	SAND: SurfaceZoneData.Kind.SAND,
}

const STRAIGHT := {"kind": TrackPieceData.Kind.STRAIGHT, "title": "Recta", "key": KEY_1}
const STRAIGHT_VARIANTS: Array[Dictionary] = [
	STRAIGHT,
	{"kind": TrackPieceData.Kind.LONG_STRAIGHT, "title": "Recta larga"},
	{"kind": TrackPieceData.Kind.WIDE_STRAIGHT, "title": "Recta ancha"},
	{"kind": TrackPieceData.Kind.WIDTH_TRANSITION, "title": "Transición de ancho"},
]

const TOOLBAR: Array[Dictionary] = [
	STRAIGHT,
	{"kind": TrackPieceData.Kind.CORNER, "title": "Curva 90°", "key": KEY_2},
	{"kind": TrackPieceData.Kind.WIDE_CORNER, "title": "Curva amplia", "key": KEY_3},
	{"kind": TrackPieceData.Kind.S_CURVE, "title": "Curva en S", "key": KEY_S},
	{"kind": TrackPieceData.Kind.START, "title": "Salida", "key": KEY_4},
	{"kind": TrackPieceData.Kind.FINISH, "title": "Meta", "key": KEY_5},
	{"kind": CHECKPOINT, "title": "Checkpoint", "key": KEY_6},
	{"kind": BOOST, "title": "Impulso", "key": KEY_7, "separator_before": true},
	{"kind": OIL, "title": "Aceite", "key": KEY_8},
	{"kind": SAND, "title": "Arena", "key": KEY_9},
	{"kind": ERASE, "title": "Borrar", "key": KEY_0, "separator_before": true},
]
