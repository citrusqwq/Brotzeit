extends SceneTree
# Isolated rendering probe. Run in a desktop window, without --headless.
class Trial extends "res://game.gd":
	func restore():
		supply.started=true
		sfx.muted=true
	func save():pass

var g
var frames=0
var vp
var gpu=[]
var cpu=[]
func sample():
	frames+=1
	gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(vp))

func median(a):
	if a.is_empty():return 0.
	a.sort()
	return a[a.size()/2]

func measure(label):
	await create_timer(1.25).timeout
	gpu.clear()
	cpu.clear()
	frames=0
	var t=Time.get_ticks_msec()
	await create_timer(2.).timeout
	print(label," draws/s %.1f  GPU %.2f ms  render CPU %.2f ms  calls %d"%[frames*1000./(Time.get_ticks_msec()-t),median(gpu),median(cpu),Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])

func _initialize():
	run.call_deferred()

func run():
	g=Trial.new()
	root.add_child(g)
	vp=root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	RenderingServer.frame_post_draw.connect(sample)
	print("Window ",root.size," scale ",root.scaling_3d_scale)
	g.enter_home()
	await measure("Home")
	g.play_game()
	g.clear_loaf()
	g.ticket=g.new_ticket(false,1)
	g.ticket.patience=-1
	g.ticket.item=2
	g.ticket.available=4
	g.wait_for_item()
	var build=[]
	var resize=[]
	for i in 9:
		g.clear_loaf()
		g.thickness=12
		var t=Time.get_ticks_usec()
		g.begin(2,false)
		build.append((Time.get_ticks_usec()-t)/1000.)
		await process_frame
		t=Time.get_ticks_usec()
		g.change_width(1)
		resize.append((Time.get_ticks_usec()-t)/1000.)
		await process_frame
	print("Seeded loaf, warm median: begin %.2f ms, resize %.2f ms"%[median(build),median(resize)])
	var clock=g.supply.play_seconds
	await measure("Idle loaf")
	assert(g.supply.play_seconds-clock>=3.)
	g.open_menu(2)
	clock=g.supply.play_seconds
	await measure("Shop")
	assert(g.supply.play_seconds==clock)
	g.open_menu(0)
	g.playing=true
	await measure("Active loaf")
	g.playing=false
	RenderingServer.frame_post_draw.disconnect(sample)
	quit()
