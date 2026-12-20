extends Node3D
# A separate display loaf keeps the player's order and progress untouched.
func build(g):
	var eye=Camera3D.new()
	add_child(eye)
	eye.position=Vector3(-7.3,6.6,10.05)
	eye.look_at(Vector3(-1.3,.52,-.65))
	eye.fov=22.
	eye.current=true
	g.prepare_shape(0)
	var display=g.node(self,Vector3(-1.35,g.PIECE_H,0))
	display.rotation.y=.19
	var cuts=[31,46,61,76,180]
	for i in cuts.size()-1:
		var slice=g.part(cuts[i],cuts[i+1],display)
		slice.left.show()
		slice.right.show()
		slice.obj.position.x=[0.,.61,1.10,1.54][i]
		slice.obj.rotation.z=[1.49,.89,.41,0.][i]
		slice.obj.rotation.y=[-.11,.05,.01,0.][i]
		slice.shell.set_instance_shader_parameter("cut_limits",Vector2(0,5 if i==3 else (cuts[i+1]-cuts[i])*g.U))
	g.ao(self,8.,6.1,Vector3(.32,.016,0),.9)
	var rand=RandomNumberGenerator.new()
	rand.seed=247
	for i in 65:
		var r=rand.randf_range(.009,.034)
		var pos=Vector3(rand.randf_range(-2.2,1.1),r*.6,rand.randf_range(1.6,2.52))
		var chip=g.box(self,Vector3(1.6,1.,.88)*r,pos,g.matter[i%5])
		chip.rotation=Vector3(rand.randf(),rand.randf()*6,rand.randf())
		chip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
