extends MeshInstance3D

var ribbons:=ImmediateMesh.new()
var elapsed:=0.

func _ready():
	mesh=ribbons
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	material_override=mat
	hide()

# O relógio da partida fica congelado durante a exploração.
func advance(dt:float,velocity:Vector3,strength:float):
	visible=strength>.01
	if not visible:return
	elapsed=fposmod(elapsed+dt,20.)
	var back=-velocity.normalized()
	var right=Vector3.RIGHT.slide(back).normalized()
	if right.length_squared()<.01:right=Vector3.UP.slide(back).normalized()
	var up=back.cross(right)
	var camera=get_viewport().get_camera_3d()
	var eye=to_local(camera.global_position) if camera else Vector3(0,0,4)
	ribbons.clear_surfaces()
	ribbons.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 24:
		var angle=i*2.4
		var radial=right*cos(angle)+up*sin(angle)
		var t=fposmod(elapsed*(1.65+.15*(i%5))+i*.618,1.)
		var radius=.57+.09*(i%6)
		var start=radial*radius+back*(2.45*t-.97)
		var path=(back+radial*.19)*(.72+.34*(i%4))
		var width=path.cross(eye-start).normalized()*(.013+.006*(i%3))
		var alpha=sin(t*PI)*strength
		var mid=start+path*.24
		for side in [-1.,1.]:
			var edge=mid+width*side
			for vertex in [start,edge,mid,mid,edge,start+path]:
				var color=Color(.12,.85,1.,0.)
				if vertex==mid:color=Color(.91,1.,1.,alpha)
				elif vertex==edge:color.a=.34*alpha
				ribbons.surface_set_color(color)
				ribbons.surface_add_vertex(vertex)
	ribbons.surface_end()
