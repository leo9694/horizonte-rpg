extends Node3D

var rng := RandomNumberGenerator.new()

func _ready():
	rng.seed = 1707
	var hills := []
	var trees := []
	for ring in 2:
		for i in 80:
			var angle := TAU * (i + rng.randf()) / 80
			var distance := 165.0 + ring*58 + rng.randf_range(-9,9)
			var height := rng.randf_range(8,23) + ring * rng.randf_range(4,34)
			var center := Vector3(sin(angle)*distance,height*0.5-2,cos(angle)*distance)
			hills.append(Transform3D(Basis(Vector3.UP,angle).scaled(Vector3(53,height,49)),center))
	for i in 1600:
		var edge := Vector3(rng.randf_range(-109,109),0,rng.randf_range(102,114)).rotated(Vector3.UP,PI*0.5*(i%4))
		var h := rng.randf_range(2,10)
		for layer in 3:
			var width := h*(0.25-layer*0.045)
			trees.append(Transform3D(Basis.from_scale(Vector3(width,h*0.6,width)),edge+Vector3.UP*h*(0.28+layer*0.2)))
	place(cone(8),hills,Color("364c60"))
	place(cone(6),trees,Color("103732"))
	var grass := []
	for i in 24000:
		var pos := Vector3(rng.randf_range(-100,100),0,rng.randf_range(-100,100))
		var size := rng.randf_range(0.04,0.145)
		grass.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3.ONE*size),pos))
	var tuft := SurfaceTool.new()
	tuft.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var x := (i-3)*0.16
		var z := rng.randf_range(-0.5,0.5)
		tuft.set_normal(Vector3.UP)
		tuft.add_vertex(Vector3(x-0.13,0,z))
		tuft.add_vertex(Vector3(x*1.75+0.17,rng.randf_range(0.45,1.0),z+0.15))
		tuft.add_vertex(Vector3(x+0.13,0,z))
	place(tuft.commit(),grass,Color("849f44"))

func cone(sides):
	var shape := CylinderMesh.new()
	shape.top_radius = 0
	shape.bottom_radius = 1
	shape.height = 1
	shape.rings = 0
	shape.cap_bottom = false
	shape.radial_segments = sides
	return shape

func place(mesh,transforms,color):
	var node := MultiMeshInstance3D.new()
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = mesh
	batch.instance_count = transforms.size()
	for i in transforms.size():
		batch.set_instance_transform(i,transforms[i])
	node.multimesh = batch
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	if mesh is ArrayMesh:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("638338")
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)



