extends Node3D
# The pass looks through to the front of the shop. Its sill is level with the back rail.
var g

func block(x,y,z,w,h,d,m):
	return g.box(self,Vector3(w,h,d),Vector3(x,y,z),m)

func build(owner):
	g=owner
	var tile=g.mat("3e585e",0.44)
	var grout=g.mat("21343b")
	var wood=g.surface(g.image_part("maple"),"9e623e",0.32)
	var brass=g.mat("cb9040",0.27,0.63)
	var cream=g.mat("ffe7bf")
	var frame=g.mat("492718")
	var lamp=g.mat("ffe4a8")
	lamp.emission_enabled=true
	lamp.emission=Color("ffbe6b")
	lamp.emission_energy_multiplier=1.1
	for side in [-1,1]:
		var edge=2.65+side*4.05
		block(edge+side*7.0,3,-5.77,14,7,0.42,grout)
		for row in 9:
			for col in 12:
				var x=edge+side*(0.62+1.24*col-row%2*.62)
				block(x,0.42+row*.58,-5.52,1.215,.552,.09,tile)
		block(edge,1.78,-5.38,.35,3.54,.76,wood)
		block(edge-side*.22,1.78,-5.32,.12,3.54,.60,frame)
		block(edge,1.78,-4.99,.052,3.54,.026,brass)
	# Warm countertop and the shop's bread bins behind the open bay.
	block(2.65,2.1,-13.5,26,6,.2,cream)
	block(2.65,-0.01,-9.6,20,.36,9,wood)
	block(2.65,3.48,-5.6,8.48,.5,.75,wood)
	block(2.65,3.18,-5.52,7.8,.08,.28,lamp)
	for j in 3:
		block(5,0.49+j*1.21,-11.75,18,.15,1.9,wood)
		block(5,0.48+j*1.21,-10.78,18,.045,.02,brass)
		for k in 12:
			var roll=g.ellipsoid(self,Vector3(.62,.34,.61),Vector3(-1+k*1.17,.82+j*1.21,-11.48),g.matter[(j+k)%3+1])
			roll.rotation.y=0.2*sin(k)
	var light=OmniLight3D.new()
	light.position=Vector3(2.7,2.62,-6.6)
	light.light_energy=3.0
	light.light_color=Color("ffd59d")
	light.omni_range=7.1
	add_child(light)
	g.timber(self,5.63,.85,.18,.09,Vector3(4.01,.32,-4.75),wood)
	block(4.01,.248,-3.892,11.02,.032,.02,brass)
	# Keep the pass clear between the spike and the bell.
	var at=Vector3(4.30,.325,-4.47)
	g.cylinder(self,.43,.09,at+Vector3.UP*.045,frame)
	g.cylinder(self,.38,.04,at+Vector3.UP*.11,brass)
	g.ellipsoid(self,Vector3(.345,.225,.345),at+Vector3.UP*.165,brass)
	g.cylinder(self,.046,.16,at+Vector3.UP*.41,g.dark)
	g.cylinder(self,.105,.04,at+Vector3.UP*.50,brass)

func pass_bag(scene,t):
	var start=Vector3(scene.start_x-.64,scene.PIECE_H,0)
	var end=Vector3(2.6-scene.span*.5,.34,-11.6)
	if scene.ticket.rejected:end=Vector3(-14,0,2.5)
	elif scene.ticket.wholesale:end=Vector3(17,.28,-1.2)
	var across=smoothstep(.04,1.0,t)
	scene.group.position=start.lerp(end,across)
	scene.group.position.y+=(1.68 if scene.ticket.wholesale and not scene.ticket.rejected else .64)*sin(PI*t)
	scene.group.rotation.y=.23*(1-t)
