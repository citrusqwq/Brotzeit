extends "res://bakery.gd"

enum { CUT, BAG, LABEL, SEAL, MOVE, ENTER, ORDER, IDLE }
const PRICES=[[100,280,600],[150,300,500],[800,500,1200,2500],[500],[500]]
const Rack=preload("res://rack.gd")
var rack
const TWIN_LEVEL=3
const RACK_LEVEL=4
const CUT_SECONDS=[0.,.23,.23,.23,Rack.CUT_TIME]
const LIFT_SECONDS=.18
const DROP_TIME=.48
const NAMES=["精磨刀刃","精品包装","自动切片机","自动套袋机","自动贴标机"]
const TOOLS=["锯齿面包刀","木工手锯","面包武士刀","面包毁灭者"]
const GEAR_COST=[[],[0,150,4500,500],[0,500,500,500]]
const CUT_POWER=[1.0,1.90]
const PULL_START=.32
const CHAIN_TIME=.34
var chain_age=0.
var slash=preload("res://katana.gd").new()
const Achievements=preload("res://achievements.gd")
const ALBUM=13
var medals=Achievements.new()
var owned_tools=[true,false,false,false]
var owned_boards=initial_boards()
var board_id=0

static func initial_boards():
	var owned=[true]
	while owned.size()<BOARDS.size():owned.append(false)
	return owned

var reward_sound=true
const Ticket=preload("res://ticket.gd")
const NEED=Ticket.UNLOCK
var ticket=Ticket.new()
const Arrivals=preload("res://arrivals.gd")
var inbox=Arrivals.new()
var waiting:
	get:return inbox.pending.front() if inbox.pending.size() else null
var serial=0
const WAREHOUSE=5
const BRIEF=6
const VICTORY=7
const PUB=8
const STATS=9
const HOME=10
const FINALE=11
const GEAR=12
const SETTINGS_FILE="user://language.cfg"
var preferences=ConfigFile.new()
const German=preload("res://de.gd")
var german=false
var title_scene
var has_save=false
var confirm_new=false
var pub
var pub_best=0
var pub_drinks=0
var toast_serving={}
var pub_serving={}
var depot
var dispenser
var brush
var intro_time=0.0
const Supply=preload("res://supply.gd")
var supply=Supply.new()
var checkpoint=0.0
var batch_id=0
var batch_notice:
	get:return localize("#%04d 已备齐，去仓库叫车发货")%batch_id
var notice_age=0.0
var savefile="user://orders-eur.cfg"
var drawer_open=false
var drawer_amount=0.0
var receipt_age=0.0
var machine_running=false
var picked_tag=-1
# The ink and the corresponding sound share one timeline.
const MARK_AT=[0.060,0.17,0.28,0.39]
const STAMP_AT=0.56
const AUTO_PREP=.08
const AUTO_GATHER=.18
const AUTO_WRAP=.22
const TEAR_END=0.30
const MOVE_TIME=0.78
var stamped=0.0
var tool=0
var labeling=false
const FEED_TIME=.36
var tag_flight=0.
var peeling=false
var axis=0
var axis_sample=Vector2.ZERO
var key_target=0.0
var next_odd=Ticket.FIRST_ODD
var found=Ticket.discoveries()
var saved_state=ORDER
var saved_progress=0.0
var saved_z=0.0
var saved_drawn=0.0
var saved_bag_ready=false
var saved_mm=0
var misdrop=0.0
var state=ORDER
var phase=0.0
var money=0 # euro cents
const FLAKES_PER_CENT=10
var gold_remainder=0
var gold_gain=0
var gold_time=0.
var orders=0
var levels=[0,0,0,0,0]
var motor=false
var robot=false
var playing=false
var carrying=false
var menu=0
var cutn=0
var drag_z=0.0
var shavings=[] # airborne only
var chip_mesh=BoxMesh.new()
var crumbs
var progress=0.0
var drawn=0.0
var bag_ready=false
var bag_age=0.0
var raised=0.0
var lastx=0.0
var packet
var bagmesh
var pieces=[]
var group
var thickness=12
var selection=-1
var hatch
var receipts
var jars
var motortime=0.0
var grain_clock=0.0
var stroke_dist=0.0
var notes=[]
var ui
var sfx
var music=preload("res://music.gd").new()
var cursor=Vector2.ZERO
var testmode=false
var saved_pieces=[]
var mirror_bag:Node3D
var shell_shadow


func fit_window():
	if DisplayServer.get_name()=="headless":return
	var usable=DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen())
	var units=mini(144,floori(minf(usable.size.x*0.76/16.0,usable.size.y*0.82/10.0)))
	var target=Vector2i(16*units,10*units)
	DisplayServer.window_set_size(target)
	DisplayServer.window_set_position(usable.position+(usable.size-target)/2)
	if testmode:print("DESKTOP ",usable," WINDOW ",DisplayServer.window_get_size()," MODE ",DisplayServer.window_get_mode())

# Only downsample the 3D world on dense displays. Keep text and input at native resolution.
func fit_render_scale():
	var vp=get_viewport()
	var pixels=vp.size.x*vp.size.y
	if pixels>0:vp.scaling_3d_scale=clampf(sqrt(1728.*1080./pixels),.25,1.)

func _ready():
	testmode=OS.has_feature("editor") and ("--check" in OS.get_cmdline_user_args() or "--verify" in OS.get_cmdline_user_args())
	fit_window()
	get_viewport().size_changed.connect(fit_render_scale)
	fit_render_scale()
	create_space()
	rack=Rack.new()
	add_child(rack)
	rack.build(self)
	crumbs=preload("res://crumbs.gd").new()
	add_child(crumbs)
	crumbs.build(self)
	hatch=preload("res://hatch.gd").new()
	add_child(hatch)
	hatch.build(self)
	receipts=preload("res://receipts.gd").new()
	add_child(receipts)
	receipts.build(self)
	jars=preload("res://jars.gd").new()
	add_child(jars)
	jars.build(self)
	dispenser=preload("res://dispenser.gd").new()
	add_child(dispenser)
	dispenser.build(self)
	brush=preload("res://brush.gd").new()
	add_child(brush)
	brush.build(self)
	sfx=preload("res://sound.gd").new()
	add_child(sfx)
	add_child(music)
	var stage=CanvasLayer.new()
	add_child(stage)
	ui=preload("res://ui.gd").new()
	ui.game=self
	stage.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if testmode:
		savefile="user://test-%s.cfg"%OS.get_process_id()
		supply.started=true
		set_language("--de" in OS.get_cmdline_user_args())
		if "--home" in OS.get_cmdline_user_args():
			supply.started=false
			enter_home()
			var tester=load("res://verify.gd").new()
			add_child(tester)
			tester.start(self)
			return
	elif get_tree().current_scene==self:
		medals.load_profile(Achievements.PROFILE)
		preferences.load(SETTINGS_FILE)
		set_language(preferences.get_value("display","de",OS.get_locale_language()=="de"))
		load_audio_preferences()
		has_save=FileAccess.file_exists(savefile) or FileAccess.file_exists("user://orders-v1.cfg")
		enter_home()
		return
	else:
		restore()
		music.muted=sfx.muted
		music.cue(true)
	load_loaf()
	show_pending()
	if testmode:
		sfx.muted=true
		var qa=load("res://verify.gd").new()
		add_child(qa)
		qa.start(self)

func localize(source):
	return German.TEXT.get(source,source) if german else source

func set_language(de,remember=false):
	german=de
	ui.use_fonts()
	get_window().title="Brotzeit · "+localize("杀面包模拟器")
	ui.queue_redraw()
	if remember:
		preferences.set_value("display","de",de)
		save_preferences()

func save_preferences():
	if not testmode and get_tree().current_scene==self:
		preferences.save(SETTINGS_FILE)

func load_audio_preferences():
	music.enabled=preferences.get_value("audio","music",true)
	# Respect a previously muted run before playing the first menu note.
	if not preferences.has_section_key("audio","muted"):
		var data=ConfigFile.new()
		var file=savefile if FileAccess.file_exists(savefile) else "user://orders-v1.cfg"
		if FileAccess.file_exists(file) and data.load(file)==OK:
			var shop=data.get_value("bakery","shop",[])
			if shop.size()==11:preferences.set_value("audio","muted",shop[8])
	sfx.muted=preferences.get_value("audio","muted",false)
	music.muted=sfx.muted

func toggle_audio(only_music=false):
	if only_music:
		music.enabled=not music.enabled
		preferences.set_value("audio","music",music.enabled)
	else:
		sfx.muted=not sfx.muted
		music.muted=sfx.muted
		preferences.set_value("audio","muted",sfx.muted)
	music.sync()
	save_preferences()
	ui.queue_redraw()

func enter_home():
	open_menu(HOME)
	confirm_new=false
	state=ORDER
	sync_tool(0)
	title_scene=preload("res://title.gd").new(self)
	get_viewport().disable_3d=true
	music.cue(false)

func play_game(fresh=false):
	if menu!=HOME:return
	music.cue(true)
	get_viewport().disable_3d=false
	title_scene=null
	open_menu(0)
	if has_save:restore()
	else:medals.restore(self,{})
	if fresh:
		# Import any legacy milestones before replacing the old run.
		reset_game()
		return
	load_loaf()
	show_pending()

func new_ticket(delivery,qty):
	var slip=Ticket.new()
	serial=maxi(serial,orders)+1
	var mixed=false
	if delivery:
		mixed=not supply.is_final_order(qty) and supply.bulk_intro and (supply.batches==1 or rng.randf()<0.58)
	else:
		mixed=orders==14 or rng.randf()<0.55
	# Receipt IDs can skip when somebody cancels. Unlocks depend on deliveries.
	var count=supply.shipped
	var odd=orders>=next_odd and ticket.item<4
	for other in inbox.pending:
		if other.item>=4:odd=false
	slip.issue(count,count if odd else count+1,found,rng,qty,delivery,mixed,board_id==CHRISTMAS)
	slip.available=slip.bread_count()
	slip.number=serial
	if delivery:
		slip.letter=supply.is_final_order(qty) or not supply.bulk_intro
		supply.bulk_intro=true
		if not slip.letter:slip.patience=180.0
	elif supply.shipped>=14:slip.patience=105.0
	return slip

func counter_ticket():
	var qty=supply.retail_size(orders,next_odd,rng)
	inbox.defer_counter(rng)
	return new_ticket(false,qty)

func pending_delivery():
	if ticket.wholesale and not ticket.complete():return ticket
	for slip in inbox.pending:
		if slip.wholesale:return slip
	return null

func can_swap():
	return waiting and (state==ORDER or (state in [ENTER,CUT] and cutn==0 and progress==0 and not auto_cut()))

func clear_loaf():
	mirror_bag=null
	if group:group.queue_free()
	if shell_shadow:shell_shadow.queue_free()
	group=null
	shell_shadow=null

func swap_tickets(index=0):
	if not can_swap() or index<0 or index>=inbox.pending.size():return
	clear_loaf()
	var previous=ticket
	ticket=inbox.pending.pop_at(index)
	inbox.pending.push_front(previous)
	wait_for_item()
	show_pending()
	save()

func story_due():
	if pending_delivery():return false
	return supply.first_supply_due() or supply.invitation_ready()

func next_ticket():
	if story_due():
		return new_ticket(true,supply.order_size(rng))
	if waiting:return inbox.pending.pop_front()
	if serial==0 or supply.shipped<Arrivals.OPENING or inbox.counter_in<=0:return counter_ticket()
	return Ticket.new()

func issue_ticket():
	var same_slip=ticket.number>0 and not ticket.complete()
	if ticket.rejected:
		ticket.retry()
	elif same_slip:
		ticket.prepare_next()
	else:
		if ticket.wholesale:inbox.defer_freight(rng)
		ticket=next_ticket()
	wait_for_item()
	if same_slip:receipt_age=1.0
	show_pending()
	save()

func tick_orders(dt):
	var gone=inbox.tick(dt)
	var changed=not gone.is_empty()
	if state not in [SEAL,MOVE,IDLE] and ticket.expired(dt):
		gone.append(ticket)
		clear_loaf()
		ticket=Ticket.new()
		wait_for_item()
		changed=true
	supply.cancelled_orders+=gone.size()
	if changed:medals.track(24,supply.cancelled_orders)
	for old in gone:
		if old.wholesale:inbox.defer_freight(rng)
		nudge((localize("门店") if old.wholesale else localize("顾客"))+localize("取消了 #%04d")%old.number)
	# During the opening, print the next ticket on handoff without stacking tickets.
	if state==IDLE and (story_due() or waiting or supply.shipped<Arrivals.OPENING):
		issue_ticket()
		return
	if supply.shipped>=Arrivals.OPENING and inbox.pending.size()<Arrivals.CAPACITY:
		var incoming
		if supply.bulk_intro and inbox.freight_in<=0 and not ticket.wholesale and not pending_delivery() and not story_due():
			var qty=supply.order_size(rng)
			if qty>0:
				incoming=new_ticket(true,qty)
				inbox.defer_freight(rng)
		# Keep the introductory unlocks in order. New varieties print only once available.
		var ready=supply.shipped>=14 or (not waiting and (ticket.complete() or supply.shipped not in [7,9,11]))
		if not incoming and inbox.counter_in<=0 and ready:
			incoming=counter_ticket()
		if incoming:
			changed=true
			if state==IDLE:
				ticket=incoming
				wait_for_item()
				show_pending()
			else:
				inbox.pending.append(incoming)
				sfx.play("receipt",1.14,-16,true)
	if changed:
		ui.hitboxes.clear()
		save()

func advertise():
	var cost=inbox.cost()
	if cost<0:return
	if money<cost:
		nudge(localize("还差 ")+euros(cost-money))
		return
	money-=cost
	inbox.upgrade()
	sfx.play("ding",1.15)
	save()

func show_pending():
	if supply.status==Supply.SIGNED:open_menu(VICTORY)
	elif supply.status in [Supply.TOAST,Supply.CREDITS]:open_menu(FINALE)
	elif not supply.started or ticket.letter:open_menu(BRIEF)

func accept_letter():
	if menu==VICTORY:
		supply.status=Supply.TOAST
		open_menu(FINALE)
		save()
		return
	elif menu==FINALE and supply.status==Supply.CREDITS:
		supply.status=Supply.ARCHIVED
		pub.restore_serving(pub_serving)
		inbox.defer_freight(rng)
		notice_age=0.0
	elif menu==BRIEF:
		supply.started=true
		ticket.letter=false
	else:return
	open_menu(0)
	save()

func wait_for_item():
	medals.machine_used=false
	medals.track(26,ticket.changes)
	mirror_bag=null
	bag_ready=false
	dispenser.sync()
	state=ORDER if ticket.number else IDLE
	ui.hitboxes.clear()
	group=null
	shell_shadow=null
	packet=null
	bagmesh=null
	pieces=[]
	selection=-1
	phase=0.0;receipt_age=0.0;stamped=0.0
	progress=0.0;drawn=0.0;cutn=0;raised=0.0;drag_z=0.0
	playing=false;carrying=false;peeling=false;key_target=0;misdrop=0
	picked_tag=-1;machine_running=false
	drawer_open=ticket.needs_choice();drawer_amount=0.0
	match_ticket_width()
	sync_tool(0)

func load_loaf():
	dispenser.sync()
	if saved_state==IDLE and not ticket.number:
		wait_for_item()
		return
	if not ticket.number or saved_state in [SEAL,MOVE]:
		issue_ticket()
		return
	if saved_state==ORDER or selection<0:
		wait_for_item()
		return
	begin(selection,saved_state==ENTER,saved_mm)
	receipt_age=1.0
	if not saved_pieces.is_empty():
		for it in pieces:it.obj.queue_free()
		pieces=[]
		var start=0
		for width in saved_pieces:
			var it=part(start,start+width,group)
			it.left.show()
			it.right.show()
			pieces.append(it)
			start+=width
		cutn=pieces.size()
		build_tail(thickness)
	if saved_state==BAG and state==BAG:
		drawn=saved_drawn
		bag_ready=saved_bag_ready
		if bag_ready:bag_age=1.
	if saved_state==LABEL and state==BAG:
		drawn=1.0;state=LABEL;phase=0.6
		packet[1].show()
		group.position.x=start_x-0.64
		group.rotation.y=0.23
	if state==CUT and not katana():
		progress=saved_progress
		drag_z=saved_z
	match_ticket_width()
	set_pieces(0.0,true)
	sync_tool(0)

func save():
	if menu==HOME:return
	if testmode and not "--verify" in OS.get_cmdline_user_args():return
	var data=ConfigFile.new()
	var cuts=[]
	for i in cutn:cuts.append(pieces[i].b-pieces[i].a)
	medals.flush()
	data.set_value("bakery","medals",medals.snapshot())
	data.set_value("bakery","supply",supply.store())
	data.set_value("bakery","receipts",receipts.history)
	data.set_value("bakery","jars",jars.snapshot())
	data.set_value("bakery","chip_extras",crumbs.extras)
	data.set_value("bakery","crumbs",crumbs.mass)
	data.set_value("bakery","gold_counts",crumbs.gold_counts)
	data.set_value("bakery","gold_remainder",gold_remainder)
	data.set_value("bakery","pub_best",pub_best)
	data.set_value("bakery","pub_drinks",pub_drinks)
	# Keep a legacy half-full glass separate from the one-off closing toast.
	var closing=supply.status in [Supply.TOAST,Supply.CREDITS]
	data.set_value("bakery","serving",pub.snapshot() if pub and not closing else pub_serving)
	if closing and pub:data.set_value("bakery","toast",pub.snapshot())
	data.set_value("bakery","dispatch",[serial,ticket.store(),inbox.store()])
	data.set_value("bakery","equipment_version",2)
	data.set_value("bakery","shop",[money,orders,levels,motor,robot,labeling,tool,thickness,sfx.muted,next_odd,found])
	data.set_value("bakery","board_catalog",2)
	data.set_value("bakery","collection",[owned_tools,owned_boards,board_id,reward_sound])
	data.set_value("bakery","ticket",[ticket.number,ticket.item,ticket.width,ticket.labels])
	data.set_value("bakery","bag_ready",state==BAG and bag_ready)
	# Resume an interrupted air combo with its first slices safely on the board.
	var resume_state=CUT if state==ENTER and cutn>0 else state
	data.set_value("bakery","work",[resume_state,selection,cuts,progress,drag_z,drawn,length_mm,machine_running])
	if data.save(savefile)!=OK:nudge(localize("进度保存失败，请检查可用空间"))

func restore():
	var data=ConfigFile.new()
	if FileAccess.file_exists(savefile):
		if data.load(savefile)!=OK:return
	elif testmode or data.load("user://orders-v1.cfg")!=OK:return
	var shop=data.get_value("bakery","shop",[])
	var order=data.get_value("bakery","ticket",[])
	var work=data.get_value("bakery","work",[])
	if shop.size()!=11 or order.size()!=4 or work.size() not in [8,9]:return
	money=shop[0];orders=shop[1];levels=shop[2];motor=shop[3];robot=shop[4]
	if data.get_value("bakery","equipment_version",1)<2:
		# The old third tier only sped up the motor. Preserve double and full cuts.
		levels[2]=[0,1,2,2,TWIN_LEVEL,RACK_LEVEL][levels[2]]
		levels[4]=mini(levels[4],1)
	labeling=shop[5];tool=shop[6];thickness=shop[7]
	sfx.muted=preferences.get_value("audio","muted",shop[8])
	music.muted=sfx.muted
	music.sync()
	next_odd=shop[9];found=Ticket.discoveries(shop[10])
	pub_best=data.get_value("bakery","pub_best",0)
	pub_drinks=data.get_value("bakery","pub_drinks",0)
	pub_serving=data.get_value("bakery","serving",{})
	supply.restore(data.get_value("bakery","supply",{}),orders)
	receipts.restore(data.get_value("bakery","receipts",[]),supply.completed_orders(),supply.batches)
	toast_serving=data.get_value("bakery","toast",{})
	if pub:pub.restore_serving(toast_serving if supply.status==Supply.TOAST else pub_serving)
	clear_crumbs(data.get_value("bakery","crumbs",null),data.get_value("bakery","gold_counts",{}),data.get_value("bakery","chip_extras",{}))
	jars.restore(data.get_value("bakery","jars",{}))
	gold_remainder=data.get_value("bakery","gold_remainder",0)
	if gold_remainder>=FLAKES_PER_CENT:
		var cents=floori(float(gold_remainder)/FLAKES_PER_CENT)
		money+=cents
		supply.record.income+=cents
		gold_remainder%=FLAKES_PER_CENT
	var dispatch=data.get_value("bakery","dispatch",[])
	var collection=data.get_value("bakery","collection",[])
	if collection.size()==4:
		owned_tools=collection[0]
		# Three-slot saves included the retired frame saw. Trade it for
		# the hand saw and return any excess purchase cost only once.
		if owned_tools.size()==3:
			if owned_tools.pop_back():
				money+=550 if owned_tools[1] else 550-GEAR_COST[1][1]
				owned_tools[1]=true
		owned_boards=collection[1]
		board_id=collection[2];reward_sound=collection[3]
		if data.get_value("bakery","board_catalog",1)==1:
			# Retired walnut, mint and slate. Preserve mirror and gold separately.
			var old=owned_boards
			owned_boards=initial_boards()
			for i in range(1,mini(4,old.size())):
				if old[i]:money+=[0,200,400,850][i]
			owned_boards[MIRROR]=old.size()>4 and old[4]
			owned_boards[GOLD_BOARD]=old.size()>5 and old[5]
			board_id={4:MIRROR,5:GOLD_BOARD}.get(board_id,0)
		while owned_boards.size()<BOARDS.size():owned_boards.append(false)
		if board_id>=BOARDS.size() or not owned_boards[board_id]:board_id=0
	else:
		# Older saves purchased hand saws sequentially through upgrade slot zero.
		owned_tools=[true,levels[0]>=1]
		levels[0]=0
		owned_boards=initial_boards()
		board_id=0
	while owned_tools.size()<TOOLS.size():owned_tools.append(false)
	if tool>=TOOLS.size() or not owned_tools[tool]:tool=1 if owned_tools[1] else 0
	select_board(board_id)
	ticket=Ticket.new()
	inbox=Arrivals.new()
	if dispatch.size()==3:
		serial=dispatch[0]
		ticket.restore(dispatch[1])
		inbox.restore(dispatch[2])
	else:
		ticket.number=order[0];ticket.item=order[1];ticket.width=order[2]
		serial=ticket.number
		inbox.defer_counter(rng)
		inbox.defer_freight(rng)
		ticket.lines=[ticket.entry(ticket.item,ticket.width,1)]
		if work[0] in [SEAL,MOVE]:ticket.lines[0].done=1
	saved_state=work[0];selection=work[1];saved_pieces=work[2];saved_progress=work[3]
	saved_z=work[4];saved_drawn=work[5];saved_mm=work[6];machine_running=work[7]
	saved_bag_ready=data.get_value("bakery","bag_ready",saved_drawn>0.)
	if work.size()==9:
		# Never bring unfinished slice earnings into the euro economy.
		var pending=0 if saved_state in [SEAL,MOVE] else work[8]
		money=floori(maxi(0,money-pending)/2.0)

	medals.restore(self,data.get_value("bakery","medals",{}))

func reset_game():
	brush.reset()
	medals.clear_run()
	supply=Supply.new();checkpoint=0.0;notice_age=0.0
	supply.started=testmode
	owned_tools=[true,false,false,false];owned_boards=initial_boards()
	medals.track(12,owned_tools.count(true)+owned_boards.count(true))
	board_id=0;select_board(0)
	levels=[0,0,0,0,0]
	tool=0;labeling=false;next_odd=Ticket.FIRST_ODD;found=Ticket.discoveries()
	peeling=false
	money=0;orders=0;thickness=12
	motor=false;robot=false;menu=0;carrying=false
	inbox=Arrivals.new();serial=0;pub_best=0;pub_drinks=0;pub_serving={};toast_serving={}
	if pub:
		pub.queue_free()
		pub=null
	if group:group.queue_free()
	if shell_shadow:shell_shadow.queue_free()
	clear_crumbs()
	receipts.restore([],0,0)
	jars.restore({})
	gold_remainder=0
	notes.clear()
	ticket=Ticket.new()
	issue_ticket()

func begin(id,slide,resume_mm=0):
	selection=id
	slash.age=slash.FLASH
	slash.air_finish=false
	slash.hold=0.
	if katana():thickness=ticket.width
	stroke_dist=0.0;grain_clock=0.0
	drawer_open=false;drawer_amount=0.0;peeling=false;picked_tag=-1
	prepare_shape(id,resume_mm)
	tag_flight=0.
	state=ENTER if slide else CUT
	phase=0.0;progress=0.0;drawn=0.0;cutn=0;raised=0.0;drag_z=0.0
	playing=false;carrying=false;peeling=false;axis=0;key_target=0;misdrop=0
	group=node(self,Vector3(start_x,PIECE_H,0))
	pieces=[]
	build_tail(thickness)
	packet=bag(group,id)
	bagmesh=packet[0]
	bagmesh.hide()
	shell_shadow=ao(self,span+3.0,W[id]*3.28,Vector3(0.53,0.013,0),0.78)
	if slide:
		group.position.y+=6.8
		group.rotation.z=0.095
		shell_shadow.scale.z=0.22
	set_pieces(0,true)
	sync_tool(0)

func build_tail(width):
	var start_mm=0 if cutn==0 else pieces[cutn-1].b
	while pieces.size()>cutn:pieces.pop_back().obj.queue_free()
	while start_mm<length_mm:
		var b=mini(length_mm,start_mm+width)
		if length_mm-b<5:b=length_mm
		var it=part(start_mm,b,group)
		it.left.visible=start_mm==0 or pieces.size()==cutn
		pieces.append(it)
		start_mm=b
	if cutn>0 and cutn==pieces.size()-1:
		go_bag()

	if type_id<4:
		for i in pieces.size():
			var it=pieces[i]
			it.shell.set_instance_shader_parameter("cut_limits",Vector2(0 if i>0 and i<=cutn else -5,(it.b-it.a)*U if i<cutn else 5.0))

func katana():
	return not motor and tool==KATANA

func can_slash():
	return katana() and state in [ENTER,CUT]

func auto_width():
	return katana() or (motor and levels[2]>=2)

func match_ticket_width():
	if not auto_width() or state not in [ORDER,ENTER,CUT] or thickness==ticket.width:return
	# Finish an already started cut at its original width. Only rebuild uncut bread.
	if state==CUT and progress>0.:return
	thickness=ticket.width
	if state!=ORDER:build_tail(thickness)

func change_width(sign_amount):
	if auto_width():return
	if state in [ORDER,ENTER]:
		thickness=clampi(thickness+sign_amount,8,18)
		if state==ENTER:build_tail(thickness)
		save()
		return
	if state!=CUT or progress>0.005 or raised>0.04 or auto_cut():
		nudge(localize("等这一刀切完，再调厚度") if not auto_cut() else localize("先暂停切片机，再调厚度"))
		return
	var choice=clampi(thickness+sign_amount,8,18)
	if choice==thickness:return
	# Keep space for the final heel; changing the guide cannot cut or earn automatically.
	if length_mm-pieces[cutn].a-choice<5:
		nudge(localize("剩下最后一刀，保留面包边"))
		return
	thickness=choice
	build_tail(thickness)
	save()
	sfx.play("clip",1.3,-13)

func can_choose():
	return ticket.needs_choice() and (state==ORDER or (state==CUT and cutn==0 and progress==0 and not auto_cut()))

func choose(id):
	if not can_choose() or id<0 or id>=ticket.bread_count():return
	if state==CUT and selection!=id:
		ticket.changes+=1
		medals.track(26,ticket.changes)
	if group:group.queue_free()
	if shell_shadow:shell_shadow.queue_free()
	machine_running=false
	begin(id,true)
	if katana():slash.hold=slash.READY_TIME
	save()

func start_motor():
	if state!=CUT or not motor or machine_running:return
	match_ticket_width()
	if state!=CUT:return
	machine_running=true
	ticket.patience=-1
	drawer_open=false
	sync_tool(0)
	save()

func euros(cents):
	return ("%d,%02d €" if german else "€%d.%02d")%[floori(cents/100.0),cents%100]

func price(i):
	if levels[i]>=PRICES[i].size():return -1
	return PRICES[i][levels[i]]
func can_afford_gear():
	for kind in [1,2]:
		var owned=owned_tools if kind==1 else owned_boards
		for i in owned.size():
			if not owned[i] and money>=GEAR_COST[kind][i]:return true
	return false

func get_gear(kind,id):
	if kind not in [1,2] or id<0 or id>=GEAR_COST[kind].size():return
	var owned=owned_tools if kind==1 else owned_boards
	var bought=not owned[id]
	if bought:
		var cost=GEAR_COST[kind][id]
		if money<cost:
			nudge(localize("还差 ")+euros(cost-money))
			return
		money-=cost
		owned[id]=true
		medals.bought(self)
	if kind==1:
		motor=false;machine_running=false
		tool=id
		carrying=false;playing=false;key_target=0
		if can_slash():progress=0.;raised=0.
		match_ticket_width()
		sync_tool(0)
	else:
		board_id=id
		select_board(id)
	if bought:sfx.play("ding",1.15,-7)
	elif kind==2:sfx.land(0,id)
	else:sfx.play("clip",1.1,-13)
	notes=[]
	save()

func buy(i):
	var cost=price(i)
	if cost<0:return
	if money<cost:
		nudge(localize("还差 ")+euros(cost-money))
		return
	money-=cost;levels[i]+=1
	medals.bought(self)
	if i==2:
		motor=true
		machine_running=false
		match_ticket_width()
	if i==3:robot=true
	if i==4:
		labeling=true
		dispenser.sync()
	nudge([localize("手动切深提高至 +%d%%")%(levels[0]*8),localize("包装加成提高至 +%d%%")%(Ticket.PACK_PERCENT*levels[1]),localize("切片机已就位"),localize("自动套袋已开启"),localize("自动选标已开启")][i])
	sfx.play("ding",1.15)
	sync_tool(0)
	save()

func toggle(i):
	if not levels[i]:return
	if i==2:carrying=false;key_target=0;playing=false
	if i==2:
		motor=not motor
		machine_running=false
		if can_slash():progress=0.;raised=0.
		match_ticket_width()
	if i==3:robot=not robot
	if i==4:
		labeling=not labeling
		tag_flight=0.
		dispenser.sync()
	sync_tool(0)
	save()

func auto_cut():return levels[2]>0 and motor and machine_running

func twin_motor():
	return motor and levels[2]==TWIN_LEVEL

func full_rack():
	return motor and levels[2]==RACK_LEVEL

func paired_cut():
	# Never cut the heel. Finish a partially sawn off-size slice on its own.
	return twin_motor() and thickness==ticket.width and cutn+2<pieces.size()

func blade_count():
	if full_rack() and state==CUT:
		# An off-size cut already started by hand must finish on its own.
		return pieces.size()-cutn-1 if thickness==ticket.width else 1
	if can_slash():
		var remaining=pieces.size()-cutn-1
		return ceili(remaining*.5) if cutn==0 and remaining>8 else remaining
	return 2 if paired_cut() else 1

func chainsaw():
	return state==CUT and not motor and tool==CHAINSAW

func stop_chain():
	chain_age=0.
	if is_instance_valid(sfx):sfx.chain_stop()

func drive_rack(dt):
	var before=progress
	progress=minf(1.,progress+dt/Rack.CUT_TIME)
	if before==0. or (before<.32 and progress>=.32) or (before<.60 and progress>=.60):
		sfx.play("motor",.89+.65*progress,-5.,true)
	if before<Rack.CONTACT and progress>=Rack.CONTACT:
		sfx.play("clip",.59,0.,true)
		sfx.play("land0",.82,-9.,true)
	# Spread the shavings over the stroke, not all on the impact frame.
	for tick in 8:
		var mark=.2+tick*.08
		if before<mark and progress>=mark:
			for i in blade_count():
				spawn_crumbs(2,blade_x(i),maxf(.14,cut_height(pieces[cutn+i].b)*(1.-mark/Rack.CONTACT)))
	if progress>=1.:step_cut()

func drive_chain(dt):
	if chain_age==0.:
		sfx.chain_start()
		ticket.patience=-1
		drawer_open=false
	chain_age+=dt
	if chain_age<PULL_START:return
	sfx.chain_run(raised>0)
	if raised>0:return
	var previous=progress
	progress+=dt*(1.+.08*levels[0])/CHAIN_TIME
	# Three bursts per cut, independent of frame rate and trigger taps.
	for mark in [.12,.45,.78]:
		if previous<mark and progress>=mark:
			spawn_crumbs(2,blade_x(),cut_height(pieces[cutn].b)*(1.-mark))
	if progress>=1:step_cut()

func blade_x(offset=0):
	return start_x+pieces[cutn+offset].b*U

func nudge(words):
	notes=[words,1.9]


func seal_time():
	return STAMP_AT+(.72 if ticket.complete() else .52)

func go_bag():
	state=BAG;phase=0.0;drawn=0.0;carrying=false;playing=false;key_target=0.0
	bagmesh.hide()
	bag_ready=false
	bag_age=0.

func needs_bag():
	return state==BAG and phase>=0. and not bag_ready and not robot

func prepare_bag():
	if state!=BAG or bag_ready or phase<0.:return
	bag_ready=true
	if robot:sfx.play("motor",1.33,-16)
	sfx.play("film",1.33 if robot else .91,-5)
	grain_clock=.12
	save()

func step_cut(quiet=false):
	if motor:medals.machine_used=true
	var blades=blade_count()
	lastx=blade_x()
	progress=0.0
	raised=1.0
	for i in blades:
		if not quiet:
			if can_slash():spawn_crumbs(6,blade_x(),group.position.y+H[type_id]*.42)
			else:spawn_crumbs(2 if full_rack() else 12,blade_x(),.28)
		separate_slice()
		if can_slash():
			var slice=pieces[cutn-1]
			var u=float(i)/blades
			slice.delay=.095*(u if slash.direction.x>=0 else 1.-u)
			slice.speed=2.2
		elif full_rack():
			var it=pieces[cutn-1]
			it.delay=.24*i/maxi(1,blades-1)
			it.speed=1.44
	var in_flight=cutn==pieces.size()-1 and can_slash() and state==ENTER and phase<DROP_TIME
	if not quiet and reward_sound:
		if in_flight:sfx.play("air_finish",1.,-7.,true)
		else:sfx.reward(cutn,auto_cut(),board_id==CHRISTMAS)
	key_target=0.0
	if type_id<Ticket.UNLOCK.size():
		supply.record.slices+=blades+int(cutn==pieces.size()-1)
	if cutn==pieces.size()-1:
		if not quiet:jars.unswept+=jars.LOAF
		var remaining=DROP_TIME-phase if in_flight else 0.
		slash.air_finish=in_flight
		if not quiet:
			if in_flight:supply.air_cuts+=1
			medals.sliced(self,in_flight)
		if state==ENTER and not in_flight:set_drop_pose(0.,0.)
		go_bag()
		if in_flight:phase=-remaining
		elif full_rack():phase=-Rack.SETTLE
	else:match_ticket_width()
	if not quiet:save()

func separate_slice():
	var old=pieces[cutn]
	old.right.show()
	old.fall=old.obj.rotation.z
	old.speed=0.84
	cutn+=1
	pieces[cutn].left.show()
	if type_id<4:
		old.shell.set_instance_shader_parameter("cut_limits",Vector2(0 if old.a>0 else -5,(old.b-old.a)*U))
		pieces[cutn].shell.set_instance_shader_parameter("cut_limits",Vector2(0,5))

func saw(travel):
	if state!=CUT or raised>0.0 or motor or chainsaw() or katana():return
	drawer_open=false
	# Only blade displacement cuts. The travel stop remains in place across mouse releases.
	var prev=drag_z
	drag_z=clampf(drag_z+travel/112.0,-0.5,0.5)
	var dist=absf(drag_z-prev)
	if dist<0.00001:return
	ticket.patience=-1
	var hard=progress<0.16 or progress>0.88
	var depth=cut_height(pieces[cutn].b)/H[type_id]
	var resistance=[4.25,4.0,4.6,5.1,3.8,5.8,4.0,3.55,4.45,6.1,3.55,3.05][type_id]*(0.84+0.16*depth)
	# Integrate through crust boundaries even when the OS coalesces mouse motion.
	var work=dist*CUT_POWER[tool]*(1.0+0.08*levels[0])/resistance
	var layers=[[.16,1.62],[.88,.90],[1.,1.36]]
	# Glaze, crumb, hollow core, then the lower wall and glaze.
	if type_id==BAUM:layers=[[.055,2.1],[.32,.96],[.67,.33],[.945,.96],[1.,1.7]]
	for layer in layers:
		if progress>=layer[0]:continue
		var need=(layer[0]-progress)*layer[1]
		if work<need:
			progress+=work/layer[1]
			break
		progress=layer[0]
		work-=need
	if grain_clock < -0.07:stroke_dist=0.0
	stroke_dist+=dist
	if grain_clock<=0 and stroke_dist>0.012:
		sfx.stroke(tool,type_id,hard,travel>0,stroke_dist,drag_z,progress)
		stroke_dist=0.0
		for i in blade_count():
			spawn_crumbs(3 if hard else 1,blade_x(i),cut_height(pieces[cutn+i].b)*(1.0-progress))
		grain_clock=0.060
	if progress>=1:step_cut()

func pull(distance):
	if state!=BAG or not bag_ready or distance==0:return
	drawn=clampf(drawn+distance/(480.0*length_mm/DEFAULT_MM),0,1)
	if not robot and grain_clock<=0:
		sfx.play("film",1.0,-5)
		grain_clock=0.082
	if drawn>=0.997:
		drawn=1.0;state=LABEL;phase=0;carrying=false;playing=false
		packet[1].show()
		sfx.play("clip",0.9,-1)
		save()

func tag_center():
	var angle=0.665 if type_id==0 else 0.585
	return camera.unproject_position(bagmesh.to_global(tag_point(type_id,0.50,angle)))

func tag_delta(at):
	return (at-tag_center())/Vector2(131*length_mm/DEFAULT_MM,83 if type_id<4 else 62)

func tag_available(id):
	return id==ticket.item if ticket.special() else id in dispenser.stock

func auto_label():
	return labeling and levels[4]>0

func feed_label(dt):
	if phase<.5 or not auto_label():return
	if tag_flight==0.:
		if not ticket.special():dispenser.take(ticket.item)
		sfx.play("motor",1.56,-15)
	tag_flight+=dt
	if tag_flight>=FEED_TIME:
		picked_tag=ticket.item
		peeling=true
		drop_tag(tag_center(),true)
		tag_flight=0.

func pick_tag(id):
	if state!=LABEL or auto_label() or peeling or not tag_available(id):return
	if ticket.special() and phase<.42:return
	picked_tag=id
	peeling=true
	if not ticket.special():dispenser.take(id)
	misdrop=0
	if ticket.special():sfx.play("film",1.33,-7)
	else:sfx.play("tear",1.83,-11,true)

func holiday_bonus(id):
	return board_id==CHRISTMAS and id in Ticket.FESTIVE

func drop_tag(at,automatic=false):
	if state!=LABEL or not peeling or not tag_available(picked_tag):return
	peeling=false
	if not ticket.special() and not automatic and dispenser.roll_at(at)>=0:
		picked_tag=-1
		return
	var d=tag_delta(at)
	if d.length()>1.0:
		misdrop=1.1
		picked_tag=-1
		sfx.play("film",1.15,-16)
		return
	var centered=d.length()<0.31
	make_sticker(bagmesh,type_id,d*Vector2(0.14,0.24),picked_tag)
	# Judge the measured cut intervals, excluding the uncut end piece.
	var widths=[]
	for i in cutn:widths.append(pieces[i].b-pieces[i].a)
	ticket.grade(type_id,widths,picked_tag,centered,automatic,levels[1])
	if holiday_bonus(ticket.item) and type_id==ticket.item:ticket.payout*=2
	ticket.patience=-1
	if supply.use_line(ticket):ticket.lines[ticket.row].slices=pieces.size()
	money+=supply.accept(ticket,board_id==MIRROR and rng.randi_range(0,1)==1)
	if not ticket.rejected:
		if ticket.complete():
			orders+=1
			if not ticket.wholesale:receipts.file(false)
		if type_id>=4:
			found[type_id-4]+=1
			next_odd=orders+(rng.randi_range(5,7) if supply.bulk_intro else rng.randi_range(2,4))
	medals.packed(self,automatic)
	state=SEAL;phase=0;stamped=0.0;misdrop=0
	machine_running=false
	if ticket.rejected:nudge(localize("品种、厚度和标签需与订单一致"))
	elif ticket.complete() and orders in NEED:nudge(localize("新品解锁  ·  ")+DE[NEED.find(orders)])
	elif type_id>=4 and found.count(0)==0 and found[type_id-4]==1:nudge(localize("意外来料图鉴集齐了！"))
	save()

func expand_line():
	var cost=supply.price()
	if cost<0 or not supply.bulk_intro:return
	if not supply.batches:
		nudge(localize("先交付第一笔供货单"))
		return
	if money<cost:
		nudge(localize("还差 ")+euros(cost-money))
		return
	money-=cost
	supply.level+=1
	medals.bought(self)
	if supply.level==1:supply.automatic=true
	sfx.play("ding",1.14,-7)
	save()

func loading_id():
	return ticket.number if state in [SEAL,MOVE] else -1

func notify_pickup(id):
	batch_id=id
	notice_age=4.
	sfx.play("ding",1.0,-10,true)

func dispatch_order(id):
	if menu!=WAREHOUSE or id==loading_id():return
	var job=supply.dispatch(id)
	if job.is_empty():return
	receipts.file(true)
	money+=job.value
	medals.delivered(self)
	notice_age=0.
	ui.hitboxes.clear()
	depot.update(0)
	if supply.status==Supply.SIGNED:
		open_menu(VICTORY)
		sfx.play("perfect",1.,-5,true)
	else:
		nudge(localize("#%04d 已发货   +%s")%[id,euros(job.value)])
		sfx.play("ding",1.16,-7,true)
	save()

func produce(dt):
	notice_age=maxf(0.0,notice_age-dt)
	if supply.jobs.is_empty():return
	var finished=supply.advance(dt,loading_id())
	medals.track(22,supply.perfect_chain)
	if not finished.is_empty():notify_pickup(finished.back().id)
	checkpoint+=dt
	if checkpoint>=4.0 or not finished.is_empty():
		checkpoint=0.0
		save()

func spawn_crumbs(count,x,y):
	if chainsaw():count*=3
	for i in count:
		var size=rng.randf_range(0.009,0.035)
		var side=1 if rng.randf()<0.68 else -1
		var pos=Vector3(x-0.02,maxf(0.12,y),side*W[type_id]*rng.randf_range(0.7,1.05))
		var tint=rng.randi_range(0,4) if type_id<4 else type_id+1
		if type_id>=BRICK:tint=SUGAR+1+(type_id-BRICK)
		if type_id==BAUM and i%3:tint=3
		if type_id==STOLLEN:
			size*=.56
			if i%4==0:tint=1
		if board_id==GOLD_BOARD:
			tint=GOLD_FLAKE
			size=maxf(.022,size)
		elif board_id==CHRISTMAS:
			tint=SUGAR
			size=maxf(.019,size)
		var spin=Vector3(rng.randf(),rng.randf(),rng.randf())*3
		var v=Vector3(rng.randf_range(-1.6,0.6),rng.randf_range(0.22,1.8),side*rng.randf_range(0.45,2.28))
		flying_crumb(pos,size,tint,spin,v)

func flying_crumb(pos,size,tint,spin,v,falling=false):
	var m=geo(self,chip_mesh,matter[tint],pos)
	m.scale=Vector3(1.6,1.,.88)*size
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.rotation=spin
	shavings.append({"node":m,"v":v,"r":size,"tint":tint,"falling":falling})

func collect_gold(flakes):
	supply.record.gold+=flakes
	gold_remainder+=flakes
	medals.track(20,floori(float(supply.record.gold)/FLAKES_PER_CENT))
	if gold_remainder<FLAKES_PER_CENT:return
	var cents=floori(float(gold_remainder)/FLAKES_PER_CENT)
	gold_remainder%=FLAKES_PER_CENT
	supply.record.income+=cents
	money+=cents
	if gold_time<=0:
		gold_gain=0
		sfx.play("ding",1.33,-12)
	gold_gain+=cents
	gold_time=1.5

func clear_crumbs(saved=null,saved_gold={},saved_extras={}):
	gold_time=0.
	gold_gain=0
	for chip in shavings:chip.node.queue_free()
	shavings.clear()
	crumbs.restore(saved,saved_gold,saved_extras)

func dust(dt):
	for i in range(shavings.size()-1,-1,-1):
		var a=shavings[i]
		a.v.y-=12.5*dt
		var o=a.node
		o.position+=a.v*dt
		o.rotation.x+=dt*8
		o.rotation.z+=dt*6
		if a.falling:
			if o.position.y<-.32:
				o.queue_free()
				shavings.remove_at(i)
			continue
		if o.position.y<a.r:
			o.position.y=a.r
			a.v*=Vector3(0.58,-0.31,0.58)
			if a.v.y<0.29:
				crumbs.settle(o.position,a.r,a.tint)
				o.queue_free()
				shavings.remove_at(i)
				continue
		if abs(o.position.z)>2.7:o.position.z=sign(o.position.z)*2.7;a.v.z*=-0.42

func gather():
	if state==BAG:return smoothstep(0.,AUTO_GATHER if robot else .27,maxf(bag_age,drawn))
	return 1.0 if state in [LABEL,SEAL,MOVE] else 0.0

func set_pieces(dt,snap=false):
	settled=true
	var t=gather()
	var next=pieces[-1].a*U
	var next_angle=0.0
	var lowest=0.0
	var slide_gap=0.028*t
	var last_blade=cutn+blade_count()-1
	var airborne=(state==ENTER and phase<DROP_TIME) or (state==BAG and phase<0. and slash.air_finish)
	# Open fine seams under the descending knives before the slices tip over.
	var kerf=.012*smoothstep(.22,Rack.CONTACT,progress) if full_rack() else 0.
	for i in range(pieces.size()-1,-1,-1):
		var it=pieces[i]
		var pos=it.a*U
		var node3=it.obj
		if state==CUT and i>=cutn:
			var depth=smoothstep(0.08,1.0,progress) if i<=last_blade else 0.
			pos-=maxi(0,last_blade+1-i)*kerf
			node3.rotation.z=depth*0.044
			if i<pieces.size()-1:it.right.visible=depth>0.005
		if i<cutn:
			# A slice pivots about the lower crust. Its neighbour determines where it can lean.
			var limit=1.525 if i==0 else 1.035*exp(-0.32*(i-1))+0.053
			if snap:it.fall=limit
			if it.get("delay",0.)>0.:it.delay-=dt
			elif airborne:
				# Drift apart in flight. Slices pivot only after touching the board.
				it.fall=minf(limit,it.fall+dt*.22*exp(-i*.26))
			elif it.fall<limit:
				it.speed+=dt*(4.4+16*sin(it.fall))
				it.fall=minf(limit,it.fall+dt*it.speed)
			if it.fall<limit:settled=false
			var angle=it.fall*(1-t)
			var dx=(it.b-it.a)*U
			var contact=cos(angle)+sin(angle)*tan(minf(1.08,next_angle))
			var needed=maxf(1.0,contact)
			pos=next-dx*needed-0.026*minf(1,angle*5)-slide_gap
			node3.rotation.z=angle
			node3.rotation.y=0.031*sin(4*i)*sin(angle)
			node3.position.z=sin(i*2.2+1.6)*(0.065*sin(angle)+0.018*t)
			if airborne or slash.age<slash.FLASH:
				var spread=maxf(.70 if airborne else 0.,sin(PI*minf(1.,slash.age/slash.FLASH)))
				pos-=.066*spread
				node3.position.z+=.105*spread*sin(i*1.72)
			next_angle=angle
			lowest=minf(lowest,pos-sin(angle)*cut_height(it.b))
		else:
			if state==CUT and i>cutn:it.left.visible=i<=last_blade+1 and progress>0.08
			next_angle=0.0
		node3.position.x=pos
		next=pos
	if state!=MOVE and shell_shadow!=null:
		shell_shadow.position.x=group.position.x+(span+lowest)*0.5
		shell_shadow.scale.x=(span-lowest+0.8)/(span+0.8)
	if state in [BAG,LABEL,SEAL]:
		# The sleeve already matches the loaf's cross-section. Only its length unfolds.
		bagmesh.visible=state!=BAG or (bag_ready and t>.7)
		var folded=.14
		var length=span+slide_gap*cutn
		bagmesh.scale=Vector3(lerpf(folded,length/span,drawn),1.,1.)
		bagmesh.position=Vector3(lowest-.02-span*folded*(1.-drawn),0,0)

func sync_tool(dt):
	if chain_age>0. and (not chainsaw() or not (playing or carrying)):stop_chain()
	for i in tools.size():tools[i].visible=i==tool and not motor and state==CUT
	knife=tools[tool]
	machine_base.visible=motor and not full_rack() and state==CUT
	rack.visible=full_rack() and state==CUT
	if rack.visible:
		rack.pose(self)
		return
	if can_slash() or (katana() and state==BAG and slash.age<slash.FLASH):
		slash.pose(self)
		return
	if state!=CUT:return
	var x=blade_x()
	var h=cut_height(pieces[cutn].b)+0.095
	var f=progress
	var y=lerpf(h,0.032,f)
	if raised>0.0:
		var a=1-raised
		x=lerpf(lastx,x,smoothstep(0.5,1.0,a))
		y=lerpf(0.036,h,smoothstep(0,0.72,a))+0.12*sin(PI*a)
	if motor:
		press.position.x=x
		if machine_running:wheel.rotation.x-=dt*13
		# Alternate direction per carriage pass, including after a saved pair.
		var pass_index=cutn>>1 if twin_motor() else cutn
		var slider=lerpf(-2.87,2.87,f)*(1.0 if pass_index%2==0 else -1.0)
		wheel.position=Vector3(0,1.708,slider)
		guard.position=wheel.position
		var paired=paired_cut()
		twin_trim.visible=twin_motor()
		twin_guard.visible=paired
		twin_wheel.visible=paired
		guard.scale.x=.48 if twin_motor() else 1.
		wheel.scale.x=.65 if twin_motor() else 1.
		if paired:
			twin_wheel.rotation.x=wheel.rotation.x
			twin_wheel.position=wheel.position+Vector3.RIGHT*(blade_x(1)-blade_x())
			twin_guard.position=twin_wheel.position
		slide_arm.position.z=(slider-2.08)*0.5
		slide_arm.scale.z=absf(slider+2.08)+0.22
	else:
		knife.position=Vector3(x,y,drag_z)
		knife.rotation.x=-0.018*sin(f*PI)
		knife.rotation.z=-0.023*sin(f*TAU)
		if chainsaw():
			var tug=sin(PI*minf(1.,chain_age/PULL_START))
			specialty.spin(dt if chain_age>=PULL_START else 0.,tug)
			knife.position.z=-.135*tug
			if chain_age>=PULL_START:
				knife.position.y+=.018*sin(chain_age*164.)
				knife.rotation.x+=.006*sin(chain_age*131.)

var wake_time=1.0
var idle_refresh=0.
var settled=false

func static_menu():
	return menu in [HOME,1,2,3,4,STATS,GEAR,ALBUM]

func quiet_bench():
	if menu or wake_time>0. or not notes.is_empty() or not medals.pending.is_empty():return false
	if not shavings.is_empty() or jars.dirty or dispenser.feeding>=0 or gold_time>0. or misdrop>0.:return false
	if frame_limit(true)==60:return false
	if state==ORDER:return ticket.needs_choice() and phase>1.
	return state==IDLE or (settled and state in [CUT,BAG,LABEL])

func _exit_tree():
	OS.low_processor_usage_mode=false

func frame_limit(focused):
	if not focused:return 5 if static_menu() else 10
	if wake_time>0:return 60
	if menu in [PUB,FINALE] and pub.stage in [pub.FLOWING,pub.SETTLING,pub.DRINKING]:return 60
	if menu:return 24
	if jars.timer>0. or jars.shower>0. or receipts.landing>0. or receipts.binding>0.:return 60
	if brush.held or brush.returning>0 or carrying or peeling or playing:return 60
	if state in [ENTER,SEAL,MOVE] or (state!=IDLE and receipt_age<.85):return 60
	if state==CUT and (auto_cut() or raised>0 or key_target!=0 or slash.age<slash.FLASH):return 60
	if state==BAG and (robot or phase<.7 or (bag_ready and bag_age<.27)):return 60
	if state==LABEL and (phase<.6 or tag_flight>0):return 60
	return 24

func _process(delta):
	if testmode:return
	wake_time=maxf(0.,wake_time-delta)
	# Continue simulation at the regular rate, but let Godot skip unchanged frames.
	var low=static_menu() or quiet_bench()
	if OS.low_processor_usage_mode!=low:OS.low_processor_usage_mode=low
	var cap=frame_limit(get_window().has_focus())
	if Engine.max_fps!=cap:Engine.max_fps=cap
	# Keep production and arrivals on the same clock even at the background cap.
	var remaining=minf(delta,.25)
	while remaining>.000001:
		var step=minf(remaining,.05)
		advance(step)
		remaining-=step

func mirror_motion():
	# Share the meshes and keep the copy under the same handoff/cleanup node.
	if not mirror_bag:
		mirror_bag=group.duplicate()
		group.add_child(mirror_bag)
		mirror_bag.transform=Transform3D.IDENTITY
		sfx.play("ding",1.48,-12)
	var spread=smoothstep(.22,.91,stamped)
	var spacing=span+.028*cutn+1.04
	var offset=Vector3(spacing,0,1.62)*spread
	group.position+=group.basis*(Vector3(.68,0,.12)*spread-offset*.5)
	mirror_bag.position=offset+Vector3.UP*.43*sin(PI*spread)
	mirror_bag.scale=Vector3.ONE*maxf(.001,spread)
	if state==SEAL:shell_shadow.scale.x*=1.+.8*spread

func advance(dt):
	if menu in [0,WAREHOUSE,PUB]:music.advance(dt)
	if static_menu() and notes.is_empty():return
	if menu in [0,WAREHOUSE,PUB] and notes.is_empty():medals.tick(dt)
	var idle=not testmode and quiet_bench()
	idle_refresh-=dt
	if not idle or idle_refresh<=0.:
		ui.queue_redraw()
		idle_refresh=.20
	misdrop=maxf(0,misdrop-dt)
	gold_time=maxf(0.,gold_time-dt)
	if not notes.is_empty():
		notes[1]-=dt
		if notes[1]<0:notes=[]
	if menu in [0,WAREHOUSE,PUB]:
		# Follow the order clock from the opening letter to the final dispatch.
		if supply.started and supply.status in [Supply.NOT_STARTED,Supply.RUNNING]:
			supply.play_seconds+=dt
		produce(dt)
		tick_orders(dt)
		# A fresh ticket or a state transition must always wake the board.
		if idle and quiet_bench() and not ui.hitboxes.is_empty():return
		if idle:ui.queue_redraw()
	if menu:
		intro_time+=dt
		if menu in [WAREHOUSE,VICTORY]:depot.update(dt)
		if menu==FINALE:
			if supply.status==Supply.TOAST:pub.update(dt)
			return
		if menu==PUB:
			pub.update(dt)
			if not auto_cut() and state not in [ORDER,BAG,LABEL,SEAL,MOVE]:return
		elif menu!=WAREHOUSE or state not in [SEAL,MOVE]:return
	receipts.advance(dt)
	jars.advance(dt)
	dispenser.advance(dt)
	brush.advance(dt)
	dust(dt)
	if state==IDLE:return
	# Start the printer on the first frame of the receipt slide.
	if receipt_age==0.0 and dt>0.0:sfx.play("receipt",1.0,-7.0,true)
	receipt_age+=dt
	var previous=phase
	if slash.age<slash.FLASH:slash.age+=dt
	if state==ENTER and not katana():slash.hold=0.
	phase+=slash.fall_delta(dt) if state==ENTER else dt
	if state in [SEAL,MOVE]:stamped+=dt
	var opening=drawer_open and not brush.held and can_choose() and receipt_age>0.44
	drawer_amount=move_toward(drawer_amount,1.0 if opening else 0.0,dt*5.4)
	grain_clock-=dt
	motortime-=dt

	if state==ORDER:
		if not brush.held and menu!=PUB and not ticket.needs_choice() and phase>=1.0:
			begin(ticket.item,true)
			save()
		return
	if state==CUT:
		if chainsaw() and (carrying or playing):drive_chain(dt)
		if raised>0:
			raised=maxf(0.0,raised-dt/(0.14 if not auto_cut() else LIFT_SECONDS))
			drag_z*=exp(-dt*12.0)
		elif auto_cut() and full_rack():drive_rack(dt)
		elif auto_cut():
			progress+=dt/CUT_SECONDS[levels[2]]
			if motortime<0:
				motortime=0.28
				sfx.play("motor",0.9+levels[2]*0.1,-13)
			if grain_clock<0:
				grain_clock=0.085
				spawn_crumbs(2,blade_x(),0.12)
				if paired_cut():spawn_crumbs(2,blade_x(1),0.12)
			if progress>=1:step_cut()
		elif key_target!=0:
			var dest=key_target
			saw(clampf(dest-drag_z,-dt*6.4,dt*6.4)*112)
			if abs(drag_z-dest)<0.0001:key_target=0
	elif state==BAG:
		if previous<0. and slash.air_finish:
			# The slices finish the original fall before the bag can open.
			drop_motion(DROP_TIME+previous,DROP_TIME+phase)
		if robot and phase>=AUTO_PREP:prepare_bag()
		if bag_ready:
			bag_age+=dt
			if robot and bag_age>=AUTO_GATHER:pull(480.*dt/AUTO_WRAP)
			elif playing and not robot and bag_age>=.22:pull(510.*dt)
	elif state==LABEL:
		group.position.x=lerpf(start_x,start_x-0.64,smoothstep(0,0.48,phase))
		group.rotation.y=0.23*smoothstep(0,0.50,phase)
		feed_label(dt)
	elif state==SEAL:
		if ticket.mirrored:group.position=Vector3(start_x-.64,PIECE_H,0)
		for i in MARK_AT.size():
			if previous<MARK_AT[i] and phase>=MARK_AT[i]:
				sfx.tally(i,ticket.marks[i])
		if previous<STAMP_AT and phase>=STAMP_AT:
			sfx.play("perfect" if ticket.marks.count(true)==4 else "stamp",1.0,-5.5,true)
		if phase>=seal_time():
			state=MOVE
			phase=0
			if ticket.complete():sfx.play("tear",1.0,-6.0,true)
			else:sfx.play("film",1.1,-13)
	elif state==MOVE:
		var t=smoothstep(0.0,MOVE_TIME,phase)
		hatch.pass_bag(self,t)
		shell_shadow.scale.z=1.0-t
		if phase>=MOVE_TIME:
			if ticket.wholesale and ticket.complete() and ticket.packed()==ticket.qty:
				notify_pickup(ticket.number)
			# Leave MOVE before releasing the animation's two nodes.
			state=ORDER
			clear_loaf()
			issue_ticket()
			return
	elif state==ENTER:
		drop_motion(previous,phase)
		if phase>=.82:
			state=CUT;phase=0
	set_pieces(dt)
	if ticket.mirrored and state in [SEAL,MOVE] and stamped>.22:
		mirror_motion()
	sync_tool(dt)

func set_drop_pose(h,tilt):
	group.position.y=PIECE_H+h
	group.rotation.z=tilt
	shell_shadow.scale.z=1.0/(1.0+h*.52)

func drop_motion(before,elapsed):
	if before<.15 and elapsed>=.15:sfx.fall(type_id)
	if before<DROP_TIME and elapsed>=DROP_TIME:sfx.land(type_id,board_id)
	if elapsed<DROP_TIME:
		var f=elapsed/DROP_TIME
		set_drop_pose(6.8*(1.-f*f),.095*(1.-f*f))
	elif state==BAG or elapsed>=.82:set_drop_pose(0.,0.)
	elif elapsed<.71:
		var f=(elapsed-DROP_TIME)/.23
		set_drop_pose(1.32*f*(1.-f),-.045*sin(f*PI))
	else:
		var f=(elapsed-.71)/.11
		set_drop_pose(.23*f*(1.-f),.014*sin(f*PI))

func can_rest():
	return supply.status==Supply.ARCHIVED

func drink_finished():
	pub_drinks+=1
	medals.track(28,pub_drinks)
	if menu==PUB and not supply.jobs.is_empty() and supply.jobs.front().id!=loading_id():medals.award(29)
	if menu==FINALE:
		supply.status=Supply.CREDITS
		intro_time=0.
		ui.hitboxes.clear()
	save()

func open_menu(id):
	if id==PUB and not can_rest():return
	stop_chain()
	brush.reset()
	if pub:
		pub.release()
		pub.hide()
	if depot:depot.hide()
	if id==WAREHOUSE and not supply.bulk_intro:return
	carrying=false
	playing=false
	peeling=false
	key_target=0
	menu=id
	music.paused=id in [1,4,BRIEF]
	music.sync()
	wake_time=1.
	if menu==ALBUM:ui.album_focus()
	intro_time=0.0
	if id in [PUB,FINALE]:
		if not pub:
			pub=preload("res://taproom.gd").new()
			add_child(pub)
			pub.build(self)
			if id==PUB:pub.restore_serving(pub_serving)
		if id==FINALE:pub.restore_serving(toast_serving)
		pub.show()
		pub.cam.current=true
	elif id in [WAREHOUSE,VICTORY]:
		if not depot:
			depot=preload("res://warehouse.gd").new()
			add_child(depot)
			depot.build(self)
		depot.show()
		depot.cam.current=true
		depot.update(0)
	else:camera.current=true
	notes=[]
	ui.hitboxes.clear()
	ui.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		stop_chain()
		if brush:brush.reset()
		if pub:pub.release()
		carrying=false
		playing=false
		peeling=false
		if is_instance_valid(sfx) and serial>0 and not testmode:save()
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(sfx) and serial>0 and not testmode:save()

func flip_size():
	var mode=DisplayServer.window_get_mode()
	if mode==DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _input(e):
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_M:
		toggle_audio()
		return
	if e is InputEventMouse or e is InputEventKey:wake_time=1.0
	if menu==HOME:
		if e is InputEventMouse:
			cursor=e.position
			ui.queue_redraw()
			if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:ui.hit(cursor)
		if e is InputEventKey and e.pressed and not e.echo:
			if e.keycode==KEY_ESCAPE:confirm_new=false;ui.hitboxes.clear();ui.queue_redraw()
			elif e.keycode==KEY_F:flip_size()
			elif e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE] and not confirm_new:play_game()
		return
	if menu==FINALE and supply.status==Supply.CREDITS:
		if e is InputEventMouse:cursor=e.position
		if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:ui.hit(cursor)
		if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:accept_letter()
		return
	if menu in [PUB,FINALE]:
		if e is InputEventKey and not e.echo:
			if menu==PUB and e.pressed and e.keycode in [KEY_ESCAPE,KEY_H]:open_menu(0)
			elif e.keycode==KEY_SPACE:
				if e.pressed:pub.press()
				else:pub.release()
		if e is InputEventMouse:cursor=e.position
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			if not e.pressed:pub.release()
			else:ui.hit(cursor)
		return
	if e is InputEventKey and not e.echo:
		if menu in [BRIEF,VICTORY]:
			if e.pressed and e.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:accept_letter()
			return
		if e.keycode==KEY_SPACE:
			if not menu and can_slash():
				if e.pressed:slash.strike(self,Vector2(-.8,-.6) if cutn else Vector2(.8,-.6))
				return
			if not menu and chainsaw():
				playing=e.pressed
				if not playing and not carrying:stop_chain()
				return
			playing=e.pressed and not menu and state==BAG
			if playing and not robot:prepare_bag()
			if e.pressed and not menu and state==CUT and motor:start_motor()
			if e.pressed and not menu and state==CUT and not motor and raised==0:
				drawer_open=false
				key_target=-0.5 if drag_z>0 else 0.5
			return
		if not e.pressed:return
		if e.keycode==KEY_ESCAPE or e.keycode==KEY_P:open_menu(0 if menu else 1)
		elif e.keycode==KEY_F:flip_size()
		elif e.keycode==KEY_W and supply.bulk_intro and menu in [0,WAREHOUSE]:open_menu(0 if menu else WAREHOUSE)
		elif e.keycode==KEY_TAB:open_menu(0 if menu else 2)
		elif not menu:
			match e.keycode:
				KEY_Q:swap_tickets()
				KEY_H:open_menu(PUB)
				KEY_R:
					if state in [ORDER,CUT,ENTER]:toggle(2)
				KEY_LEFT,KEY_MINUS:change_width(-1)
				KEY_RIGHT,KEY_EQUAL:change_width(1)
				KEY_B:
					if can_choose():drawer_open=not drawer_open
			return
	if e is InputEventMouse:cursor=e.position
	if static_menu() and e is InputEventMouse:ui.queue_redraw()
	if brush.held and e is InputEventMouse:
		if e is InputEventMouseMotion:brush.drag(cursor)
		elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
			brush.release()
		return
	if e is InputEventMouseButton:
		if not menu and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
			if state in [CUT,ENTER,ORDER]:change_width(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
			return
		if e.button_index!=MOUSE_BUTTON_LEFT:return
		if e.pressed:
			if ui.hit(cursor) or menu:return
			if can_slash():
				slash.press(cursor)
				carrying=true
				return
			if brush.press(cursor):return
			if dispenser.roll_at(cursor)>=0:return
			if (state==CUT and not motor) or (state==BAG and bag_ready and not robot):
				drawer_open=false
				carrying=true
				key_target=0
				axis=0
				axis_sample=Vector2.ZERO

		else:
			if peeling and state==LABEL and not menu:drop_tag(cursor)
			if carrying and state in [CUT,BAG]:save()
			if chainsaw() and not playing:stop_chain()
			carrying=false
			peeling=false
	if e is InputEventMouseMotion and carrying and not menu:
		if can_slash():slash.swipe(self,cursor)
		elif state==CUT and not chainsaw():
			var path=e.relative
			if axis==0:
				axis_sample+=path
				if axis_sample.length()<5.0:return
				path=axis_sample
				axis=1 if abs(path.x)>abs(path.y) else 2
			saw(path.x if axis==1 else path.y)
		elif state==BAG:pull(e.relative.x)
