extends Node

var terrain: Terrain3D
@export var minimumPointCount : int = 4
@export var maximumPointCount : int = 8

func _ready() -> void:
	terrain = await create_terrain()

func create_terrain() -> Terrain3D:
	# Create a terrain
	var terrain := Terrain3D.new()
	terrain.name = "Terrain3D"
	add_child(terrain, true)

	# Set material and assets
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

	# Enable the next line and `Debug/Visible Collision Shapes` to see collision
	#terrain.collision.mode = Terrain3DCollision.DYNAMIC_EDITOR            
