class_name MountainBackdrop
extends Node3D

const GRID := 96
const CELL_SIZE := 1.35
const ORIGIN := Vector2(-55.0, -50.0)
const SKIRT_HEIGHT := -4.0
const PEAK_LIMIT := 9.0

var noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var cloud_root: Node3D
var panorama_root: Node3D
var panorama_camera: Camera3D
var cloud_phase := 0.0
var triangle_count := GRID * GRID * 2
var platform_origin := Vector2i.ZERO
var platform_width := TrackData.BASE_WIDTH
var platform_height := TrackData.BASE_HEIGHT

func set_platform_size(origin: Vector2i, width: int, height: int) -> void:
	if platform_origin == origin and platform_width == width and platform_height == height:
		return
	platform_origin = origin
	platform_width = width
	platform_height = height
	if not is_node_ready():
		return
	_build_terrain()

func attach_to_camera(camera: Camera3D) -> void:
	panorama_camera = camera
	panorama_root = Node3D.new()
	panorama_root.name = "Cordilleras de fondo"
	camera.add_child(panorama_root)
	for layer in range(2):
		var ridge := MeshInstance3D.new()
		ridge.name = "Cordillera %d" % (layer + 1)
		ridge.mesh = _panorama_mesh(layer)
		ridge.position.z = -190.0 + float(layer) * 5.0
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.vertex_color_use_as_albedo = true
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.disable_fog = true
		ridge.material_override = material
		panorama_root.add_child(ridge)
	_update_panorama_scale()

func _panorama_mesh(layer: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for i in range(49):
		var x := -0.55 + float(i) * 1.10 / 48.0
		var peak := 0.17 + 0.055 * sin(x * 18.0 + float(layer) * 2.3) + 0.025 * sin(x * 51.0 + float(layer))
		peak += 0.055 * smoothstep(0.18, 0.50, absf(x))
		if layer == 1:
			peak -= 0.07
		vertices.append(Vector3(x, peak, 0.0))
		vertices.append(Vector3(x, -0.55, 0.0))
		colors.append(Color("78829e") if layer == 0 else Color("36445e"))
		colors.append(Color("272f4b") if layer == 0 else Color("18243b"))
		if i > 0:
			var base := i * 2
			indices.append_array(PackedInt32Array([base - 2, base - 1, base, base - 1, base + 1, base]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func _update_panorama_scale() -> void:
	if panorama_camera == null or panorama_root == null:
		return
	var viewport_size := panorama_camera.get_viewport().get_visible_rect().size
	var aspect := viewport_size.x / maxf(viewport_size.y, 1.0)
	panorama_root.scale = Vector3(panorama_camera.size * aspect, panorama_camera.size, 1.0)

func _ready() -> void:
	noise.seed = 1701
	noise.frequency = 0.025
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 3
	detail_noise.seed = 9127
	detail_noise.frequency = 0.095
	detail_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	detail_noise.fractal_octaves = 2
	_build_sky()
	_build_terrain()
	_build_clouds()

func _build_sky() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("0a102c")
	sky_material.sky_horizon_color = Color("22204a")
	sky_material.ground_horizon_color = Color("201c47")
	sky_material.ground_bottom_color = Color("0d1230")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.sky = sky
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	atmosphere.fog_enabled = true
	atmosphere.fog_light_color = Color("211c48")
	atmosphere.fog_density = 0.005
	var world := WorldEnvironment.new()
	world.environment = atmosphere
	add_child(world)

func _build_terrain() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var heights := PackedFloat32Array()
	heights.resize((GRID + 1) * (GRID + 1))
	for z in range(GRID + 1):
		for x in range(GRID + 1):
			heights[z * (GRID + 1) + x] = _height_at(ORIGIN.x + x * CELL_SIZE, ORIGIN.y + z * CELL_SIZE)
	for z in range(GRID):
		for x in range(GRID):
			var x0 := ORIGIN.x + x * CELL_SIZE
			var x1 := x0 + CELL_SIZE
			var z0 := ORIGIN.y + z * CELL_SIZE
			var z1 := z0 + CELL_SIZE
			var row := z * (GRID + 1)
			var next_row := (z + 1) * (GRID + 1)
			var a := Vector3(x0, heights[row + x], z0)
			var b := Vector3(x1, heights[row + x + 1], z0)
			var c := Vector3(x0, heights[next_row + x], z1)
			var d := Vector3(x1, heights[next_row + x + 1], z1)
			_append_triangle(vertices, normals, colors, a, c, b)
			_append_triangle(vertices, normals, colors, b, c, d)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain := get_node_or_null("Montañas") as MeshInstance3D
	if terrain == null:
		terrain = MeshInstance3D.new()
		terrain.name = "Montañas"
		add_child(terrain)
	terrain.mesh = terrain_mesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.metallic = 0.0
	terrain.material_override = material

func _height_at(x: float, z: float) -> float:
	var broad := noise.get_noise_2d(x, z)
	var detail := detail_noise.get_noise_2d(x, z)
	var dx := maxf(0.0, maxf(float(platform_origin.x) - x, x - float(platform_origin.x + platform_width)))
	var dz := maxf(0.0, maxf(float(platform_origin.y) - z, z - float(platform_origin.y + platform_height)))
	var distance := Vector2(dx, dz).length()
	# Solo crecen detrás y a los lados vistos desde la cámara isométrica (+X, +Z).
	var behind := maxf(float(platform_origin.x) - x, float(platform_origin.y) - z)
	var exposure := smoothstep(1.0, 4.0, behind)
	var ridge := exp(-pow((distance - 7.0) / 4.0, 2.0))
	var raw_height := -9.0 + ridge * (16.0 + broad * 4.0) + detail * 2.0
	var fade := smoothstep(0.0, 4.0, distance) * exposure
	return minf(PEAK_LIMIT, lerpf(SKIRT_HEIGHT, raw_height, fade))

func _append_triangle(vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var level := (a.y + b.y + c.y) / 3.0
	var rock := smoothstep(-5.0, 2.0, level)
	var snow := smoothstep(4.0, 8.0, level)
	var color := Color("0b1734").lerp(Color("555f78"), rock).lerp(Color("e2edff"), snow)
	for point in [a, b, c]:
		vertices.append(point)
		normals.append(normal)
		colors.append(color)

func _build_clouds() -> void:
	cloud_root = Node3D.new()
	cloud_root.name = "Nubes"
	add_child(cloud_root)
	var random := RandomNumberGenerator.new()
	random.seed = 4391
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	var cloud_material := StandardMaterial3D.new()
	cloud_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloud_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloud_material.albedo_color = Color(0.77, 0.84, 0.96, 0.23)
	cloud_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for i in range(12):
		var cloud := MeshInstance3D.new()
		cloud.mesh = puff
		cloud.material_override = cloud_material
		var x := random.randf_range(-42.0, 52.0)
		var z := random.randf_range(-40.0, 55.0)
		if x > -5.0 and x < 17.0 and z > -5.0 and z < 14.0:
			x += 22.0
		cloud.position = Vector3(x, -2.2, z)
		cloud.scale = Vector3(random.randf_range(2.5, 5.0), 0.16, random.randf_range(1.8, 3.7))
		cloud_root.add_child(cloud)

func _process(delta: float) -> void:
	cloud_phase += delta * 0.08
	cloud_root.position.x = sin(cloud_phase) * 1.5
	_update_panorama_scale()
