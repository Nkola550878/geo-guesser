extends Node

var terrain: Terrain3D
@export var minimumPointCount : int = 4
@export var maximumPointCount : int = 8

func _ready() -> void:
	terrain = await create_terrain()

func create_terrain() -> Terrain3D:
	
	# Create textures
	var green_gr := Gradient.new()
	green_gr.set_color(0, Color.from_hsv(100./360., .35, .3))
	green_gr.set_color(1, Color.from_hsv(120./360., .4, .37))
	var green_ta: Terrain3DTextureAsset = await create_texture_asset("Grass", green_gr, 1024)
	green_ta.uv_scale = 0.1
	green_ta.detiling_rotation = 0.1

	var brown_gr := Gradient.new()
	brown_gr.set_color(0, Color.from_hsv(30./360., .4, .3))
	brown_gr.set_color(1, Color.from_hsv(30./360., .4, .4))
	var brown_ta: Terrain3DTextureAsset = await create_texture_asset("Dirt", brown_gr, 1024)
	brown_ta.uv_scale = 0.03
	green_ta.detiling_rotation = 0.1
	
	# Create a terrain
	var terrain := Terrain3D.new()
	terrain.name = "Terrain3D"
	add_child(terrain, true)

	# Set material and assets
	terrain.material.world_background = Terrain3DMaterial.NONE
	terrain.material.auto_shader = true
	terrain.material.set_shader_param("auto_slope", 10)
	terrain.material.set_shader_param("blend_sharpness", .975)
	terrain.assets = Terrain3DAssets.new()
	terrain.assets.set_texture(0, green_ta)
	terrain.assets.set_texture(1, brown_ta)
	terrain.material.world_background = Terrain3DMaterial.NONE 

	# Generate height map w/ 32-bit noise and import it with scale
	var noise := FastNoiseLite.new()
	noise.frequency = 0.0005
	var img: Image = Image.create_empty(2048, 2048, false, Image.FORMAT_RF)
	var numberOfPoints = RandomNumberGenerator.new().randi_range(minimumPointCount, maximumPointCount)
	var points = generatePointsOnCircle(numberOfPoints)
	print(points)
	for x in img.get_width():
		for y in img.get_height():
			var height = 0
			if (isInside(points, Vector2(x - 1024, y - 1024))):
				height = 1
			img.set_pixel(x, y, Color(height, height, height));
	terrain.region_size = 1024
	terrain.data.import_images([img, null, null], Vector3(-1024, 0, -1024), 0.0, 150.0)
	return terrain

func isInside(points, point) -> bool:
	for i in range(len(points)):
		var cp1 = crossProduct(points[i] - point, points[(i + 1) % len(points)] - point)
		var cp2 = crossProduct(points[(i + 1) % len(points)] - point, points[(i + 2) % len(points)] - point)            
		if(cp1 * cp2 < 0):
			return false
	return true

func generatePointsOnCircle(n : int) -> Array[Vector2]:
	var points : Array[Vector2] = []
	var angles : Array[float] = []
	var rng := RandomNumberGenerator.new()
	for i in range(n):
		angles.append(rng.randf_range(0, 2 * PI));
	angles.sort()
	for i in range(n):
		points.append(1000 * Vector2(cos(angles[i]), sin(angles[i])))
	return points

func crossProduct(v1 : Vector2, v2 : Vector2) -> float:
	return v1.x * v2.y - v2.x * v1.y
	pass

func create_texture_asset(asset_name: String, gradient: Gradient, texture_size: int = 512) -> Terrain3DTextureAsset:
	# Create noise map
	var fnl := FastNoiseLite.new()
	fnl.frequency = 0.004
	
	# Create albedo noise texture
	var alb_noise_tex := NoiseTexture2D.new()
	alb_noise_tex.width = texture_size
	alb_noise_tex.height = texture_size
	alb_noise_tex.seamless = true
	alb_noise_tex.noise = fnl
	alb_noise_tex.color_ramp = gradient
	await alb_noise_tex.changed
	var alb_noise_img: Image = alb_noise_tex.get_image()

	# Create albedo + height texture
	for x in alb_noise_img.get_width():
		for y in alb_noise_img.get_height():
			var clr: Color = alb_noise_img.get_pixel(x, y)
			clr.a = clr.v # Noise as height
			alb_noise_img.set_pixel(x, y, clr)
	alb_noise_img.generate_mipmaps()
	var albedo := ImageTexture.create_from_image(alb_noise_img)

	# Create normal + rough texture
	var nrm_noise_tex := NoiseTexture2D.new()
	nrm_noise_tex.width = texture_size
	nrm_noise_tex.height = texture_size
	nrm_noise_tex.as_normal_map = true
	nrm_noise_tex.seamless = true
	nrm_noise_tex.noise = fnl
	await nrm_noise_tex.changed
	var nrm_noise_img = nrm_noise_tex.get_image()
	for x in nrm_noise_img.get_width():
		for y in nrm_noise_img.get_height():
			var normal_rgh: Color = nrm_noise_img.get_pixel(x, y)
			normal_rgh.a = 0.8 # Roughness
			nrm_noise_img.set_pixel(x, y, normal_rgh)
	nrm_noise_img.generate_mipmaps()
	var normal := ImageTexture.create_from_image(nrm_noise_img)
	var ta := Terrain3DTextureAsset.new()
	
	ta.name = asset_name
	ta.albedo_texture = albedo
	ta.normal_texture = normal
	return ta

	# Enable the next line and `Debug/Visible Collision Shapes` to see collision
	#terrain.collision.mode = Terrain3DCollision.DYNAMIC_EDITOR            
