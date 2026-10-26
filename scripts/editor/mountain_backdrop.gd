class_name MountainBackdrop
extends Node3D

const GRID := 96
const CELL_SIZE := 1.35
const ORIGIN := Vector2(-55.0, -50.0)

var noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var cloud_root: Node3D
var cloud_phase := 0.0
var triangle_count := GRID * GRID * 2

func _ready() -> void:
	noise.seed = 1701
	noise.frequency = 0.018
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 3
	detail_noise.seed = 9127
	detail_noise.frequency = 0.07
	detail_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	detail_noise.fractal_octaves = 2
	_build_sky()
	_build_terrain()
	_build_clouds()

func _build_sky() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color("111b35")
	sky_material.sky_horizon_color = Color("586985")
	sky_material.ground_horizon_color = Color("51637d")
	sky_material.ground_bottom_color = Color("16233d")
	var sky := Sky.new()
	sky.sky_material = sky_material
	var atmosphere := Environment.new()
	atmosphere.background_mode = Environment.BG_SKY
	atmosphere.sky = sky
	atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	atmosphere.fog_enabled = true
	atmosphere.fog_light_color = Color("728aa4")
	atmosphere.fog_density = 0.018
	var world := WorldEnvironment.new()
	world.environment = atmosphere
	add_child(world)

func _build_terrain() -> void:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for z in range(GRID):
		for x in range(GRID):
			var x0 := ORIGIN.x + x * CELL_SIZE
			var x1 := x0 + CELL_SIZE
			var z0 := ORIGIN.y + z * CELL_SIZE
			var z1 := z0 + CELL_SIZE
			var a := Vector3(x0, _height_at(x0, z0), z0)
			var b := Vector3(x1, _height_at(x1, z0), z0)
			var c := Vector3(x0, _height_at(x0, z1), z1)
			var d := Vector3(x1, _height_at(x1, z1), z1)
			_append_triangle(vertices, normals, colors, a, c, b)
			_append_triangle(vertices, normals, colors, b, c, d)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var terrain_mesh := ArrayMesh.new()
	terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var terrain := MeshInstance3D.new()
	terrain.name = "Montañas"
	terrain.mesh = terrain_mesh
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	material.metallic = 0.0
	terrain.material_override = material
	add_child(terrain)

func _height_at(x: float, z: float) -> float:
	var broad := noise.get_noise_2d(x, z)
	var ridge_wave := sin(x * 0.11 + z * 0.035 + broad * 2.5) * cos(z * 0.10 - x * 0.025 + broad * 1.4)
	var ridge := pow(0.5 + 0.5 * ridge_wave, 1.2)
	var raw_height := -11.5 + ridge * 10.0 + broad * 3.2 + detail_noise.get_noise_2d(x, z) * 1.8
	var dx := maxf(0.0, maxf(-x, x - TrackValidator.WIDTH))
	var dz := maxf(0.0, maxf(-z, z - TrackValidator.HEIGHT))
	var fade := clampf(Vector2(dx, dz).length() / 4.0, 0.0, 1.0)
	fade = fade * fade * (3.0 - 2.0 * fade)
	return minf(-1.25, lerpf(-2.6, raw_height, fade))

func _append_triangle(vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b - a).cross(c - a).normalized()
	var level := (a.y + b.y + c.y) / 3.0
	var rock := smoothstep(-10.5, -4.5, level)
	var snow := smoothstep(-3.0, -1.35, level)
	var color := Color("10213e").lerp(Color("667f99"), rock).lerp(Color("edf5ff"), snow)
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
