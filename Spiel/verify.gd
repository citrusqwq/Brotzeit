extends Node
var g
var out=""
var full=false
func shot(id):
	if full:
		# The menu builds its interactive controls during drawing. Allow redraws
		# on headless runs too, without requesting a rendered screenshot.
		if id.begins_with("home"):
			g.ui.queue_redraw()
			for i in 2:await get_tree().process_frame
		return
	g.ui.queue_redraw()
	for i in 3:await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var pic=get_viewport().get_texture().get_image()
	print("SNAP ",id," ",pic.get_size())
	pic.save_jpg(out+id+".jpg",0.94)
func run(t):
	for i in ceili(60*t):
		g.advance(1.0/60)
func stroke(r):
	g.saw(r*510)
	g.advance(1.0/60)
func cut():
	var n=g.cutn
	for i in 12:
		stroke(1 if g.drag_z<=0 else -1)
		if g.cutn>n:break
	assert(g.cutn==n+1)
	run(0.39)
func cut_all():
	for i in 26:
		if g.state!=g.CUT:break
		cut()
	run(0.65)
	assert(g.state==g.BAG)
func mouse(at,pressed):
	var e=InputEventMouseButton.new()
	e.position=at
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=pressed
	g._input(e)
func drag(step):
	var e=InputEventMouseMotion.new()
	e.position=Vector2(697,450)
	e.relative=step
	g._input(e)
func click(p):
	mouse(p,true)
	mouse(p,false)

func click_control(action):
	for target in g.ui.hitboxes:
		if target[1]==action:
			click(target[0].get_center())
			return
	assert(false,"Missing control: "+action)

func hover_at(at):
	var e=InputEventMouseMotion.new()
	e.position=at
	g._input(e)
	run(.16)

func label_at(id):
	return g.ui.LOOSE_TAG.get_center() if g.ticket.special() else g.dispenser.source(id)

func reload_progress():
	if g.group:g.group.queue_free()
	if g.shell_shadow:g.shell_shadow.queue_free()
	g.restore()
	g.load_loaf()

func width_to(w):
	while g.thickness!=w:
		var old=g.thickness
		g.change_width(signi(w-old))
		assert(g.thickness!=old)

func seed_colors():
	var colors=PackedColorArray()
	for piece in g.pieces:
		for child in piece.obj.get_children():
			if child is MultiMeshInstance3D:
				var mesh=child.multimesh
				for i in mesh.instance_count:colors.append(mesh.get_instance_color(i))
	return colors

func check_seeds():
	for id in [1,2]:
		g.begin(id,false)
		var shell=g.pieces[0].shell.mesh
		var film=g.bagmesh.get_child(0).mesh
		var original=seed_colors()
		assert(not original.is_empty())
		for width in [13,12,11,10,9,8,9,10,11,12,13,14,15,16,17,18]:
			g.change_width(signi(width-g.thickness))
			assert(g.thickness==width and seed_colors()==original)
			if width==12:assert(g.pieces[0].shell.mesh==shell)
			assert(g.slice_meshes.size()<=g.SLICE_LIMIT)
			await get_tree().process_frame
		cut()
		g.change_width(-1)
		assert(g.cutn==1 and g.thickness==17 and seed_colors()==original)
		g.reset_game()
		g.begin(id,false)
		assert(g.bagmesh.get_child(0).mesh==film and not g.bagmesh.visible and not g.cutn)
		g.reset_game()
	print("SEEDS PASS: 8-18 mm both seeded loaves keep every seed tint before and after the first cut")

func economy_test():
	# Sample the actual bread mix, with no packaging bonus or equipment spending.
	var source=RandomNumberGenerator.new()
	var until_cutter=[]
	var upgrade_wait=[[],[]]
	var earnings=[]
	for trial in 100:
		source.seed=1000+trial
		var flow=g.Supply.new()
		var wallet=0
		var bought_at=0
		var issued=0
		var special=10
		var seen=g.Ticket.discoveries()
		while flow.retail_orders<g.Supply.RETAIL_GOAL:
			var t=g.Ticket.new()
			var qty=flow.retail_size(issued,special,source)
			t.issue(issued,special,seen,source,qty,false,issued==14 or source.randf()<.55)
			issued+=1
			for i in qty:
				t.grade(t.item,[t.width],t.item,true,false,0)
				var pay=flow.accept(t)
				var base=g.PRICES[2][0]
				if wallet<base and wallet+pay>=base:
					until_cutter.append(flow.shipped)
					bought_at=flow.retail_orders
				for variant in 2:
					var price=base+[800,g.PRICES[2][1]][variant]
					if wallet<price and wallet+pay>=price:
						upgrade_wait[variant].append(flow.retail_orders-bought_at)
				wallet+=pay
				if t.item>=4:
					seen[t.item-4]+=1
					special=issued+source.randi_range(2,4)
				if not t.complete():t.prepare_next()
		assert(flow.retail_orders==35 and flow.shipped>=35)
		earnings.append(wallet)
	for waits in upgrade_wait:
		waits.sort()
		assert(waits.size()==100)
	print("CUTTER: median additional retail orders for level two ", (upgrade_wait[0][49]+upgrade_wait[0][50])*.5," -> ",(upgrade_wait[1][49]+upgrade_wait[1][50])*.5)
	until_cutter.sort()
	earnings.sort()
	assert(until_cutter.size()==100 and until_cutter[-1]<=20)
	print("ECONOMY PASS: first cutter at ",until_cutter[0],"-",until_cutter[-1]," bags (median ",until_cutter[50],"); median after 35 retail orders ",g.euros(earnings[50]))

# Run from the actual standalone preview, including its intentionally empty history.
func preview_line(scene):
	g=scene
	g.set_process(false)
	g.sfx.muted=true
	full=DisplayServer.get_name()=="headless"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):out=arg.substr(4)
	var ok=await check_line()
	if ok:print("LINE PREVIEW PASS: two samples, thirteen automatic bags, counter restored, paid once")
	get_tree().quit(0 if ok else 1)

func preview_break(scene):
	g=scene
	g.set_process(false)
	g.sfx.muted=true
	full=DisplayServer.get_name()=="headless"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):out=arg.substr(4)
	var ok=await check_break()
	if ok:print("BREAK PREVIEW PASS: idle, 3-bag customer after 12s, blue queue at 22s, switching, cancellation")
	get_tree().quit(0 if ok else 1)

func check_break():
	assert(g.state==g.IDLE and g.supply.shipped==135 and not g.ticket.number)
	run(1)
	await shot("break-preview")
	g.open_menu(g.PUB)
	assert(g.menu==g.PUB)
	run(10)
	assert(not g.ticket.number)
	run(2)
	assert(not g.ticket.wholesale and g.ticket.qty==3 and not g.waiting)
	run(10)
	assert(g.waiting.wholesale and g.inbox.pending.size()==1)
	g.open_menu(0)
	run(1)
	await shot("break-pair")
	if full:g.swap_tickets()
	else:click_control("swap")
	assert(g.ticket.wholesale and not g.waiting.wholesale)
	run(.85)
	await shot("break-freight")
	g.waiting.patience=.1
	run(.2)
	assert(not g.waiting and g.ticket.wholesale)
	return true

func collect_batch():
	var id=g.supply.ready.front().id
	if full:g.dispatch_order(id)
	else:click_control("dispatch")
	var paid=g.money
	g.dispatch_order(id)
	assert(g.money==paid and g.supply.last.id==id)

func check_line():
	assert(g.supply.batches==1 and g.supply.last.is_empty())
	assert(g.ticket.wholesale and g.ticket.lines.size()==2 and g.ticket.qty==15)
	var id=g.ticket.number
	var counter=g.waiting.number
	var balance=g.money
	var total=0
	for i in 2:
		run(.85)
		assert(g.state==g.ORDER and g.ticket.row==i and g.ticket.number==id)
		await shot("line-choose%d"%i)
		if full:g.choose(g.ticket.item)
		else:click(g.ui.tray_rect(g.ticket.item,g.ticket.bread_count()).get_center())
		run(1)
		assert(g.state==g.CUT)
		assert(g.auto_width() and g.thickness==g.ticket.width and not g.auto_cut())
		assert(g.pieces[0].b==g.ticket.width)
		await shot("line-start%d"%i)
		if not full:assert(not g.ui.hitboxes.any(func(b):return b[1]=="width"))
		if full:g.start_motor()
		else:click(Vector2(268,774))
		assert(g.auto_cut())
		run(24)
		assert(g.state==g.LABEL)
		await shot("line-label%d"%i)
		mouse(label_at(g.ticket.item),true)
		mouse(g.tag_center(),false)
		assert(g.state==g.SEAL and not g.ticket.rejected)
		total=g.ticket.value
		run(g.seal_time()+g.MOVE_TIME+.025)
		await get_tree().process_frame
		assert(g.state==g.ORDER and g.group==null and g.shell_shadow==null)
		assert(g.money==balance and g.menu==0)
		if i==0:assert(g.supply.jobs.is_empty() and g.ticket.packed()==1)
	assert(g.ticket.number==counter and g.supply.active().done==2)
	run(1)
	await shot("line-belt")
	g.open_menu(g.WAREHOUSE)
	run(13)
	assert(g.supply.ready.size()==1 and g.supply.shipped==105 and g.money==balance)
	await shot("line-pickup")
	collect_batch()
	assert(g.supply.shipped==120 and g.supply.last.id==id and g.money==balance+total)
	run(2)
	assert(g.money==balance+total and g.supply.jobs.is_empty())
	return true

func triple_test():
	var rng=RandomNumberGenerator.new()
	rng.seed=417
	var variants={}
	for i in 200:
		var slip=g.Ticket.new()
		slip.issue(50,90,g.Ticket.discoveries(),rng,3,false,i%4!=0)
		var seen=[]
		for part in slip.lines:
			assert(part.qty>=1 and part.item not in seen)
			seen.append(part.item)
		var flow=g.Supply.new()
		for bag in 3:
			slip.grade(slip.item,[slip.width],slip.item,true,false,0)
			var pay=flow.accept(slip)
			if bag<2:
				assert(not pay and not flow.shipped)
				slip.prepare_next()
			else:assert(pay==slip.value and flow.shipped==3)
		variants[slip.lines.size()]=true
	assert(variants.size()==3)
	print("TRIPLE PASS: same bread, mixed pairs, three varieties, one payment")

func production_test():
	var flow=g.Supply.new()
	var t=g.Ticket.new()
	var count=0
	var doubles=0
	while flow.retail_orders<35:
		assert(flow.order_size(g.rng)==0)
		var size=flow.retail_size(count,10000,g.rng)
		t.issue(count,10000,g.Ticket.discoveries(),g.rng,size,false,count%2==0)
		if size==2:doubles+=1
		var amount=0
		for i in size:
			amount+=t.grade(t.item,[t.width],t.item,true,false,0)
			var paid=flow.accept(t)
			if i==size-1:assert(paid==amount)
			else:
				assert(paid==0 and flow.jobs.is_empty())
				t.prepare_next()
		count+=1
	var retail_bags=flow.shipped
	assert(doubles>0 and retail_bags>35 and count==35 and flow.order_size(g.rng)==5)
	assert(flow.freight==0 and flow.rate()==0)
	t.issue(count,900,g.Ticket.discoveries(),g.rng,5,true)
	t.grade(t.item,[t.width+1],t.item,true,false,0)
	assert(t.rejected and not t.payout and not flow.accept(t))
	t.retry()
	for i in 5:
		t.grade(t.item,[t.width],t.item,true,false,0)
		var paid=flow.accept(t)
		assert(flow.advance(999).is_empty() and flow.jobs.is_empty())
		if i<4:
			assert(paid==0 and flow.shipped==retail_bags and not flow.batches)
			t.prepare_next()
		else:assert(paid==0 and flow.ready.size()==1 and flow.completed_orders()==35)
	assert(flow.returned_bags==1 and flow.perfect_bags==retail_bags+5)
	assert(flow.dispatch(t.number).value==t.value and flow.shipped==retail_bags+5)
	assert(flow.dispatch(t.number).is_empty() and flow.completed_orders()==36)
	var perfect=flow.perfect_bags
	flow.bulk_intro=true
	flow.level=1
	flow.automatic=true
	for i in 2:
		t.issue(count+1+i,999,g.Ticket.discoveries(),g.rng,10,true,true)
		perfect+=t.lines[0].qty
		var a=t.item
		t.grade(a,[t.width],a,true,false,0)
		assert(not flow.accept(t) and t.packed()==1)
		t.prepare_next()
		assert(a!=t.item)
		t.grade(t.item,[t.width],t.item,false,false,0)
		assert(not flow.accept(t) and flow.jobs.size()==i+1)
	var first=flow.active()
	assert(flow.advance(20,first.id).is_empty() and first.done==2)
	assert(flow.advance(8.5).size()==1 and flow.ready.size()==1)
	assert(flow.advance(7.5).size()==1 and flow.ready.size()==2)
	assert(flow.perfect_bags==perfect and flow.shipped==retail_bags+5)
	assert(flow.waiting_bags(t,[])==20 and flow.completed_orders()==36)
	assert(flow.dispatch(t.number).qty==10 and flow.rack_info(null).count==10)
	assert(flow.dispatch(first.id).qty==10 and flow.shipped==retail_bags+25)
	assert(flow.rack_info(null).count==0)
	assert(flow.advance(50).is_empty() and flow.credit==0)
	assert(flow.batches==3 and flow.retail_orders==35)
	flow.shipped=2000
	# Large lifetime volume alone must never raise the order size.
	var ceiling=0
	for level in flow.LOTS.size():
		flow.level=level
		var options=flow.LOTS[level]
		assert(options.front()>ceiling)
		ceiling=options.back()
		if not level:assert(ceiling<=10)
		for trial in 80:assert(flow.order_size(g.rng) in options)
	for delivered in [0,19,20,24,25,27,28,29]:
		flow.batches=delivered
		for i in 64:
			var qty=flow.order_size(g.rng)
			assert(qty>=160 and qty<=300 and qty%10==0)
	assert(not flow.invitation_ready())
	t.issue(150,999,g.Ticket.discoveries(),g.rng,80,true)
	t.grade(t.item,[t.width],t.item,true,false,0)
	flow.accept(t)
	assert(flow.batches==29 and flow.order_size(g.rng)==0 and not flow.invitation_ready())
	var legacy=flow.store().duplicate(true)
	legacy.erase("retail_orders")
	for key in ["perfect_bags","returned_bags","cancelled_orders","partial_history","ready"]:
		legacy.erase(key)
	var migrated=g.Supply.new()
	migrated.restore(legacy,65)
	assert(migrated.retail_orders==35 and migrated.batches==29)
	assert(migrated.partial_history and migrated.ready.is_empty())
	assert(flow.advance(10).size()==1 and flow.batches==29 and not flow.invitation_ready())
	assert(flow.dispatch(t.number).qty==80 and flow.batches==30)
	flow.level=3
	assert(flow.order_size(g.rng) in flow.LOTS[3] and not flow.invitation_ready())
	flow.level=4
	assert(flow.order_size(g.rng)==1000)
	var before_contract=flow.shipped
	t.issue(155,30,g.Ticket.discoveries(),g.rng,1000,true)
	t.grade(t.item,[t.width],t.item,true,false,0)
	assert(flow.accept(t)==0 and flow.contract.done==1)
	assert(flow.order_size(g.rng)==0)
	flow.advance(3.75)
	var resumed=g.Supply.new()
	resumed.restore(flow.store().duplicate(true),0)
	assert(resumed.contract.done==31 and resumed.shipped==before_contract and resumed.retail_orders==35)
	resumed.level=4
	assert(resumed.advance(130).size()==1 and resumed.shipped==before_contract)
	var saved=resumed.store().duplicate(true)
	resumed=g.Supply.new()
	resumed.restore(saved,0)
	assert(resumed.status==g.Supply.RUNNING and resumed.contract.done==1000 and not resumed.can_receive_freight())
	assert(resumed.dispatch(t.number).qty==1000 and resumed.shipped==before_contract+1000)
	assert(resumed.contract.done==1000 and resumed.status==g.Supply.SIGNED)
	assert(resumed.advance(130).is_empty())
	resumed.status=g.Supply.ARCHIVED
	var seen={}
	var source=RandomNumberGenerator.new()
	source.seed=106
	for i in 2000:
		var qty=resumed.order_size(source)
		assert(qty>=100 and qty<=900 and qty%10==0)
		seen[qty]=true
	assert(seen.size()==81)
	for id in 3:
		t.issue(180+id,999,g.Ticket.discoveries(),source,900,true,true)
		while not t.complete():
			t.grade(t.item,[t.width],t.item,true,true,0)
			resumed.accept(t)
			if not t.complete():t.prepare_next()
	assert(resumed.order_size(source)==0 and resumed.status==resumed.ARCHIVED)
	var capacity=resumed.rack_info(null).goal
	assert(capacity>=2700 and resumed.advance(340.).size()==3)
	assert(resumed.rack_info(null).count==2700 and resumed.rack_info(null).goal==capacity)
	for job in resumed.ready.duplicate():resumed.dispatch(job.id)
	assert(resumed.status==resumed.ARCHIVED and not resumed.invitation_ready())
	wholesale_price_test()
	print("PRODUCTION PASS: 35 retail orders, five lot ranges, 30 closed batches + max line, migration, 1000 contract")

func wholesale_price_test():
	var flow=g.Supply.new()
	var source=RandomNumberGenerator.new()
	source.seed=405
	var t=g.Ticket.new()
	var previous=0
	for qty in range(1,1001):
		var units=g.Ticket.volume_weight(qty)
		assert(units>previous and units<=qty*100)
		if qty>1:assert(units*(qty-1)<=previous*qty)
		previous=units
	assert(g.Ticket.volume_weight(10)==1000 and g.Ticket.volume_weight(300)==7650)
	flow.automatic=true
	flow.level=4
	t.issue(100,999,g.Ticket.discoveries(),source,300,true,true)
	t.item=0
	t.width=12
	t.lines=[t.entry(0,12,100),t.entry(1,14,200)]
	t.grade(0,[12],0,true,false,0)
	flow.accept(t,true)
	t.prepare_next()
	var saved=t.store().duplicate(true)
	var old=saved.duplicate(true)
	old.erase("weight")
	old.erase("gross")
	old.value=5000
	var legacy=g.Ticket.new()
	legacy.restore(old)
	legacy.grade(1,[14],1,true,false,0)
	legacy.add_bags(200)
	assert(legacy.value==17000)
	t=g.Ticket.new()
	t.restore(saved)
	t.grade(1,[14],1,true,false,0)
	flow.accept(t)
	assert(t.gross==17000 and t.value==4335 and flow.jobs.front().value==4335)
	flow.advance(38.)
	assert(flow.dispatch(t.number).value==4335 and flow.record.income==4335)
	assert(flow.dispatch(t.number).is_empty())
	print("WHOLESALE PASS: 160-300 flat top tier, 81 endless sizes, mixed pricing, saved quotes, 2700 bags")

func sample_order(mistake=false):
	if g.ticket.needs_choice():g.choose(g.ticket.item)
	run(2.0)
	assert(g.state==g.CUT)
	width_to(g.ticket.width if not mistake else (12 if g.ticket.width!=12 else 14))
	cut_all()
	g.prepare_bag()
	g.pull(500)
	run(.8)
	g.pick_tag(g.ticket.item)
	g.drop_tag(g.tag_center())
	assert(g.state==g.SEAL)

func next_counter(extra=0.0):
	if g.state==g.IDLE:run(g.inbox.counter_in+.05)
	if g.state==g.ORDER and g.receipt_age<extra:run(extra-g.receipt_age)

# During a swallow the lower rim should stay immediately under the
# centre of the frame, with the far rim tipping up, never to the side.
func check_sip_view():
	var pub=g.pub
	var cam=pub.cam
	var lip=pub.sip.lip
	var far_lip=Vector3.UP*(pub.BASE+pub.HEIGHT)*2.-lip
	var near_pixel=cam.unproject_position(pub.cup.to_global(lip))
	var far_pixel=cam.unproject_position(pub.cup.to_global(far_lip))
	assert(absf(near_pixel.x-720.)<2 and absf(far_pixel.x-720.)<2)
	assert(near_pixel.y>=895 and near_pixel.y<940 and far_pixel.y<near_pixel.y-100.)
	return far_pixel.y

func taproom_test():
	g.reset_game()
	g.supply.shipped=46
	g.orders=30
	g.supply.retail_orders=30
	g.next_odd=9999
	g.ticket=g.Ticket.new()
	g.wait_for_item()
	g.inbox.counter_in=2
	run(.3)
	var hotkey=InputEventKey.new()
	hotkey.keycode=KEY_H
	hotkey.pressed=true
	g._input(hotkey)
	assert(not g.can_rest() and not g.menu and not g.pub)
	if not full:
		await shot("before-endless")
		click(Vector2(1330,738))
		assert(not g.menu)
	g.supply.status=g.Supply.ARCHIVED
	await shot("break")
	if full:g.open_menu(g.PUB)
	else:click(Vector2(1330,738))
	assert(g.menu==g.PUB and g.pub)
	run(.1)
	await shot("pour-empty")
	if full:g.pub.press()
	else:mouse(Vector2(684,827),true)
	assert(g.pub.stage==g.pub.FLOWING)
	g.pub.speed=.365
	run(1.48)
	await shot("pouring")
	run(.65)
	if full:g.pub.release()
	else:mouse(Vector2(760,529),false)
	run(1)
	await shot("cheers")
	assert(g.pub.score>=93 and g.pub_best==g.pub.score and not g.money)
	assert(g.state==g.ORDER and g.menu==g.PUB)
	var record=g.pub_best
	assert(g.pub_drinks==0 and g.pub.stage==g.pub.SCORED)
	if full:g.pub.press()
	else:click(Vector2(720,420))
	assert(g.pub.stage==g.pub.DRINKING)
	g.pub.press()
	g.pub.release()
	run(.35)
	await shot("approach")
	run(.25)
	await shot("lift")
	run(.30)
	var first_height=check_sip_view()
	await shot("first-sip")
	run(.30)
	assert(g.pub.sip.next_sound==2 and g.pub_drinks==0)
	assert(check_sip_view()<first_height)
	await shot("drink")
	g.open_menu(0)
	run(.1)
	g.open_menu(g.PUB)
	assert(g.pub.stage==g.pub.DRINKING and g.pub_drinks==0)
	run(.44)
	await shot("last-gulp")
	assert(g.pub.sip.next_sound==3)
	run(.25)
	assert(check_sip_view()<first_height)
	await shot("finish-drink")
	run(.45)
	await shot("put-down")
	run(.72)
	await shot("empty-glass")
	assert(g.pub.stage==g.pub.EMPTY and g.pub_drinks==1)
	assert(g.pub.cup.transform==Transform3D.IDENTITY and not g.pub.liquid)
	assert(g.pub.cam.transform.is_equal_approx(g.pub.sip.rest_view) and g.pub.sip.reach==0.)
	g.pub.press()
	g.pub.release()
	run(.8)
	assert(g.pub.stage==g.pub.EMPTY and g.pub_drinks==1)
	if full:
		# Drink a small serving with the keyboard. Leave and load in the
		# middle of the sip, as if the taproom had yet to be constructed.
		var space=InputEventKey.new()
		space.keycode=KEY_SPACE
		space.pressed=true
		g._input(space)
		run(.45)
		space.pressed=false
		g._input(space)
		run(.8)
		assert(g.pub.stage==g.pub.SCORED)
		space.pressed=true
		g._input(space)
		run(.91)
		assert(g.pub.stage==g.pub.DRINKING and g.pub.sip.next_sound==1)
		g.open_menu(0)
		g.save()
		g.pub.queue_free()
		g.pub=null
		reload_progress()
		g.save()
		reload_progress()
		g.open_menu(g.PUB)
		assert(g.pub.stage==g.pub.DRINKING and g.pub.sip.next_sound==1)
		check_sip_view()
		run(1.2)
		assert(g.pub.stage==g.pub.EMPTY and g.pub_drinks==2)
		space.pressed=false
		g._input(space)
	g.pub.press()
	run(4)
	assert(g.pub.score==0 and g.pub_best==record)
	g.open_menu(0)
	assert(g.camera.current)
	if full:
		g.save()
		g.pub_best=0
		g.pub_drinks=0
		g.pub.restore_serving({})
		reload_progress()
		assert(g.pub_best==record and g.pub_drinks==2 and g.pub.stage==g.pub.SCORED)
	g.choose(g.ticket.item)
	run(1)
	g.levels[2]=3;g.motor=true;g.robot=true
	g.start_motor()
	g.open_menu(g.PUB)
	run(16)
	assert(g.state==g.LABEL and g.menu==g.PUB)
	await shot("pour-ready")
	g.open_menu(0)
	g.reset_game()
	assert(g.pub_best==0 and g.pub_drinks==0 and g.pub_serving.is_empty())
	print("TAPROOM PASS: foam, first-person lift, centred sips, camera reset, refill, count, overflow, score, arrivals, motor, return, reset")

func arrivals_test():
	var rng=RandomNumberGenerator.new()
	rng.seed=46
	var arrivals=g.Arrivals.new()
	for i in 4:
		var retail=arrivals.COUNTER[i]
		var freight=arrivals.FREIGHT[i]
		for j in 128:
			arrivals.defer_counter(rng)
			arrivals.defer_freight(rng)
			assert(arrivals.counter_in>=retail.x and arrivals.counter_in<=retail.y)
			assert(arrivals.freight_in>=freight.x and arrivals.freight_in<=freight.y)
		arrivals.counter_in=arrivals.mean_time(retail)*.5
		arrivals.freight_in=arrivals.mean_time(freight)*.5
		arrivals.upgrade()
		var tier=mini(i+1,3)
		assert(arrivals.level==tier and is_equal_approx(arrivals.counter_in,[18.,14.,10.,7.][tier]*.5))
		assert(is_equal_approx(arrivals.freight_in,[56.,42.,31.,11.][tier]*.5))
	arrivals.restore({"level":0,"counter":37.,"freight":85.})
	assert(arrivals.counter_in==22. and arrivals.freight_in==64.)
	# An old max-level save should not have to run out the former 25 s timer.
	arrivals.restore({"level":3,"counter":5.,"freight":25.})
	assert(arrivals.counter_in==5. and arrivals.freight_in==13.)
	arrivals.restore({"level":3,"counter":3.,"freight":2.})
	assert(arrivals.freight_in==2.)
	g.reset_game()
	# A second timer can expire during the stamp. Never print past a pending unlock.
	g.orders=8
	g.supply.retail_orders=8
	g.supply.shipped=8
	g.ticket=g.counter_ticket()
	g.wait_for_item()
	g.tick_orders(23.)
	assert(g.waiting and not g.waiting.special())
	g.tick_orders(23.)
	assert(g.inbox.pending.size()==1)
	g.ticket.grade(g.ticket.item,[g.ticket.width],g.ticket.item,true,false,0)
	g.supply.accept(g.ticket)
	g.orders+=1
	g.state=g.SEAL
	g.tick_orders(.1)
	assert(g.inbox.pending.size()==1)
	g.issue_ticket()
	g.tick_orders(.1)
	assert(not g.waiting)
	g.ticket.grade(g.ticket.item,[g.ticket.width],g.ticket.item,true,false,0)
	g.supply.accept(g.ticket)
	g.orders+=1
	g.state=g.SEAL
	g.tick_orders(.1)
	assert(g.waiting and g.waiting.special())
	g.reset_game()
	g.orders=28
	g.supply.retail_orders=28
	g.supply.shipped=62
	g.next_odd=9999
	g.ticket=g.new_ticket(false,3)
	g.ticket.lines=[g.ticket.entry(2,12,1),g.ticket.entry(1,11,1),g.ticket.entry(0,14,1)]
	g.ticket.item=2
	g.ticket.width=12
	g.wait_for_item()
	g.inbox.counter_in=.8
	run(1)
	assert(g.inbox.pending.size()==1)
	var next=g.waiting.number
	g.tick_orders(g.inbox.counter_in+.01)
	assert(g.inbox.pending.size()==2)
	g.tick_orders(g.inbox.counter_in+.01)
	assert(g.inbox.pending.size()==3)
	await shot("triple")
	g.inbox.pending[1].patience=.35
	g.open_menu(2)
	g.money=450
	var before=g.inbox.counter_in
	run(1)
	assert(g.inbox.pending.size()==3 and g.inbox.counter_in==before)
	if full:g.advertise()
	else:
		await shot("advertise")
		click(Vector2(1020,742))
	assert(g.inbox.level==1 and g.inbox.counter_in<before and g.money==0)
	g.open_menu(0)
	if full:
		g.save()
		reload_progress()
		assert(g.inbox.level==1 and g.inbox.pending.size()==3)
	run(.5)
	assert(g.inbox.pending.size()==2 and g.waiting.number==next and g.supply.cancelled_orders==1)
	g.choose(g.ticket.item)
	run(1)
	assert(g.ticket.patience>0)
	var queued_time=g.waiting.patience
	g.saw(112)
	assert(g.ticket.patience<0 and g.waiting.patience==queued_time)
	await shot("receipt-started")
	g.tick_orders(200)
	assert(g.state==g.CUT and g.ticket.qty==3 and not g.can_swap())
	g.reset_game()
	g.orders=34
	g.supply.retail_orders=34
	g.supply.shipped=40
	g.next_odd=9999
	g.ticket=g.counter_ticket()
	g.wait_for_item()
	g.ticket.patience=.1
	g.inbox.counter_in=18
	run(.2)
	assert(g.state==g.IDLE and not g.ticket.number and g.money==0 and g.supply.shipped==40)
	assert(g.supply.retail_orders==34 and g.supply.cancelled_orders==1)
	if full:
		g.save()
		reload_progress()
		assert(g.state==g.IDLE and g.inbox.counter_in>17 and g.supply.cancelled_orders==1)
	run(2.5)
	await shot("idle")
	next_counter()
	assert(g.state==g.ORDER and g.ticket.number)
	g.inbox.counter_in=.2
	run(.3)
	next=g.waiting.number
	g.ticket.patience=.1
	run(.2)
	assert(g.ticket.number==next and g.supply.cancelled_orders==2)
	g.reset_game()
	g.supply.shipped=62
	g.supply.bulk_intro=true
	g.ticket=g.new_ticket(true,8)
	g.ticket.lines=[g.ticket.entry(1,12,8)]
	g.ticket.item=1
	g.ticket.width=12
	g.ticket.patience=20.
	g.wait_for_item()
	g.levels[2]=1
	g.motor=true
	g.choose(1)
	run(1.)
	assert(g.state==g.CUT and g.ticket.patience>0)
	await shot("receipt-urgent")
	g.start_motor()
	assert(g.auto_cut() and g.ticket.patience<0)
	await shot("receipt-motor")
	g.reset_game()
	g.supply.shipped=100
	g.supply.bulk_intro=true
	g.supply.level=g.Supply.COST.size()
	g.inbox.level=2
	g.inbox.freight_in=31.
	g.inbox.counter_in=10.
	g.money=g.inbox.cost()
	g.open_menu(2)
	await shot("advertise-supply")
	g.advertise()
	assert(g.inbox.level==3 and g.inbox.freight_in==11. and g.inbox.counter_in==7.)
	await shot("advertise-max")
	g.open_menu(0)
	g.tick_orders(10.9)
	assert(g.waiting and not g.pending_delivery())
	g.tick_orders(.2)
	assert(g.pending_delivery() and g.inbox.pending.size()==2)
	assert(g.inbox.freight_in>=9. and g.inbox.freight_in<=13.)
	g.reset_game()
	print("ARRIVALS PASS: FIFO, capacity, abandoning, idle, clock, pause, upgrades, protected work")

func supply_scene_test():
	g.supply.started=false
	g.show_pending()
	run(0.6)
	assert(g.supply.play_seconds==0.)
	await shot("opening")
	if full:g.accept_letter()
	else:click(Vector2(883,629))
	assert(not g.menu and g.supply.started)
	run(1.)
	for paused in [1,2,g.STATS]:
		g.open_menu(paused)
		run(3.)
	assert(is_equal_approx(g.supply.play_seconds,1.))
	g.reset_game()
	assert(g.supply.play_seconds==0. and not g.supply.partial_time)
	g.next_odd=99999
	g.orders=14
	g.supply.retail_orders=14
	g.supply.shipped=14
	g.ticket=g.counter_ticket()
	g.wait_for_item()
	assert(g.ticket.qty==2 and g.ticket.lines.size()==2)
	run(.9)
	await shot("bench")
	g.open_menu(g.WAREHOUSE)
	assert(not g.menu and not g.supply.level)
	var receipt=g.ticket.number
	sample_order()
	assert(g.orders==14 and g.money==0 and g.ticket.packed()==1)
	assert(g.supply.completed_orders()==14 and g.supply.waiting_bags(g.ticket,g.inbox.pending)==1)
	run(1.95)
	await shot("window")
	run(.7)
	if full:reload_progress()
	assert(g.ticket.number==receipt and g.ticket.row==1)
	run(.8)
	await shot("counter-two")
	sample_order()
	assert(g.money==g.ticket.value and g.orders==15 and g.supply.shipped==16)
	assert(g.supply.completed_orders()==15 and g.supply.waiting_bags(g.ticket,g.inbox.pending)==0)
	run(3.6)
	g.orders=34
	g.supply.retail_orders=34
	g.receipts.restore([],34,0)
	g.supply.shipped=66
	g.money=3499
	g.inbox.pending.clear()
	g.inbox.counter_in=100
	g.ticket=g.new_ticket(false,2)
	g.wait_for_item()
	sample_order()
	run(2.6)
	assert(g.supply.retail_orders==34 and not g.supply.bulk_intro and g.receipts.total==34)
	if full:reload_progress()
	await shot("order-35")
	sample_order()
	run(3.7)
	assert(g.menu==g.BRIEF and g.supply.shipped==68 and g.ticket.qty==5 and not g.waiting)
	assert(g.supply.retail_orders==35 and g.supply.bulk_intro and g.receipts.total==35)
	await shot("first-bulk")
	g.accept_letter()
	g.inbox.counter_in=8.0
	run(.9)
	await shot("sample")
	var balance=g.money
	receipt=g.ticket.number
	g.expand_line()
	assert(not g.supply.level)
	sample_order(true)
	assert(g.ticket.rejected and g.money==balance and g.supply.jobs.is_empty() and g.supply.returned_bags==1)
	run(1)
	await shot("reject")
	run(2.7)
	assert(not g.ticket.rejected and g.ticket.number==receipt and g.ticket.packed()==0)
	for i in 5:
		sample_order()
		assert(g.supply.jobs.is_empty())
		run(3.7)
		if i==0:
			assert(g.orders==35 and g.money==balance and g.supply.shipped==68 and not g.supply.batches)
			if full:g.swap_tickets()
			else:
				await shot("one-of-five")
				click_control("swap")
			assert(not g.ticket.wholesale and g.waiting.packed()==1 and g.supply.waiting_bags(g.ticket,g.inbox.pending)==1)
			if full:reload_progress()
			run(.7)
			await shot("paired")
			g.swap_tickets()
			assert(g.ticket.number==receipt and g.ticket.packed()==1)
		if i==2:
			g.open_menu(g.WAREHOUSE)
			await shot("manual")
			g.open_menu(0)
	assert(g.menu==0 and g.supply.shipped==68 and g.supply.completed_orders()==35)
	assert(g.receipts.total==35)
	assert(g.supply.ready.size()==1 and g.supply.waiting_bags(g.ticket,g.inbox.pending)==5)
	g.dispatch_order(receipt)
	assert(g.money==balance and g.supply.ready.size()==1)
	if full:
		g.save()
		reload_progress()
		assert(g.supply.ready.front().id==receipt and g.supply.returned_bags==1)
	await shot("dispatch-badge")
	if full:g.open_menu(g.WAREHOUSE)
	else:click(Vector2(925,55))
	assert(g.menu==g.WAREHOUSE)
	await shot("dispatch-first")
	collect_batch()
	run(2.1)
	assert(g.supply.shipped==73 and g.supply.freight==5 and g.supply.completed_orders()==36)
	assert(g.receipts.total==36 and g.receipts.history[-1]==1)
	assert(g.money==balance+g.supply.last.value)
	await shot("warehouse")
	var saved=g.money
	g.money=3499
	g.expand_line()
	assert(g.money==3499 and g.supply.level==0)
	g.money=saved
	if full:g.expand_line()
	else:click(Vector2(1148,623))
	assert(g.money==saved-3500 and g.supply.level==1)
	g.open_menu(0)
	assert(not g.ticket.wholesale and not g.pending_delivery())
	g.inbox.pending.clear()
	g.inbox.freight_in=2.0
	g.inbox.counter_in=24
	g.ticket.patience=75
	run(2.1)
	var lot=g.waiting.qty
	assert(lot in g.Supply.LOTS[1])
	g.swap_tickets()
	assert(g.ticket.lines.size()==2)
	run(.85)
	await shot("mixed")
	if not full:
		click_control("mode")
		assert(not g.supply.automatic)
		click_control("mode")
		assert(g.supply.automatic)
	sample_order()
	run(3.7)
	assert(g.ticket.row==1 and g.supply.jobs.is_empty())
	if full:reload_progress()
	run(.85)
	await shot("second-recipe")
	sample_order()
	var expected=g.ticket.value
	balance=g.money
	assert(g.supply.active().done==2 and g.money==balance)
	assert(g.supply.completed_orders()==36 and g.supply.waiting_bags(g.ticket,g.inbox.pending)==2)
	g.open_menu(1)
	run(5)
	assert(g.supply.active().done==2)
	g.open_menu(0)
	run(g.seal_time()+g.MOVE_TIME+.08)
	g.open_menu(g.WAREHOUSE)
	assert(g.supply.active().done==2)
	g.supply.batches=29
	g.supply.freight=245
	g.supply.shipped=345
	g.depot.update(.03)
	await shot("line")
	run(lot)
	assert(g.money==balance and g.supply.batches==29 and g.supply.ready.size()==1)
	await shot("dispatch-line")
	collect_batch()
	assert(g.supply.shipped==345+lot and g.money==balance+expected)
	assert(g.supply.batches==30 and not g.story_due())
	g.money=43000
	for i in [2,3,4]:
		var before=g.money
		g.expand_line()
		assert(g.money==before-[6500,12500,24000][i-2])
		assert(g.supply.level==i and g.story_due()==(i==4))
	await shot("line-max")
	g.open_menu(0)
	g.inbox.pending.clear()
	g.inbox.counter_in=12.
	g.ticket=g.new_ticket(false,1)
	g.wait_for_item()
	sample_order()
	run(4)
	assert(g.menu==g.BRIEF and g.ticket.qty==1000 and g.supply.contract.is_empty())
	await shot("fax")
	g.accept_letter()
	run(.7)
	await shot("big-ticket")
	sample_order()
	expected=g.ticket.value
	balance=g.money
	run(g.seal_time()+g.MOVE_TIME+.08)
	assert(g.supply.status==g.Supply.RUNNING and not g.menu)
	g.open_menu(g.WAREHOUSE)
	assert(g.supply.contract.done<8 and not g.ticket.wholesale)
	next_counter()
	var before_sales=g.supply.shipped
	g.produce(34.0)
	g.depot.update(.3)
	await shot("big-line")
	g.open_menu(0)
	if full:
		g.save()
		var done=g.supply.contract.done
		var elapsed=g.supply.play_seconds
		reload_progress()
		assert(is_equal_approx(g.supply.play_seconds,elapsed) and not g.supply.partial_time)
		assert(g.supply.contract.done==done and g.supply.status==g.Supply.RUNNING)
	sample_order()
	run(3.7)
	for i in 2:
		if not g.ticket.packed():break
		sample_order()
		run(3.7)
	assert(g.money>balance and g.supply.shipped>before_sales and g.supply.shipped<=before_sales+3)
	balance=g.money
	var delivered=g.supply.shipped
	# Keep more full jars than the three on display, plus an unfinished one.
	g.jars.restore({})
	g.jars.collect(2,4*g.jars.CAPACITY+3*g.jars.LOAF)
	g.produce(1100)
	assert(not g.menu and g.supply.ready.size()==1 and g.supply.shipped==delivered and g.money==balance)
	g.open_menu(g.WAREHOUSE)
	var before_dispatch=g.supply.play_seconds
	run(1.)
	var finish_time=g.supply.play_seconds
	assert(is_equal_approx(finish_time,before_dispatch+1.))
	await shot("dispatch-final")
	collect_batch()
	assert(g.menu==g.VICTORY and g.money==balance+expected and g.supply.shipped==delivered+1000)
	await shot("signed")
	assert(not g.can_rest() and g.depot.truck.visible and g.depot.case_count==0)
	run(3.2)
	assert(not g.depot.truck.visible)
	await shot("feierabend")
	var earned=g.supply.record.income
	var slices=g.supply.record.slices
	assert(earned>=expected and slices>=1000*10)
	var timer=g.inbox.counter_in
	if full:g.accept_letter()
	else:click_control("accept")
	assert(g.menu==g.FINALE and not g.can_rest() and g.pub.stage==g.pub.EMPTY)
	for shortcut in [KEY_H,KEY_ESCAPE]:
		var key=InputEventKey.new()
		key.keycode=shortcut
		key.pressed=true
		g._input(key)
		assert(g.menu==g.FINALE)
	assert(not g.supply.can_receive_freight())
	run(.2)
	await shot("toast")
	if full:g.pub.press()
	else:mouse(Vector2(684,827),true)
	run(1.5)
	if full:g.pub.release()
	else:mouse(Vector2(684,827),false)
	run(1)
	assert(g.pub.stage==g.pub.SCORED and g.menu==g.FINALE and g.pub_drinks==0)
	await shot("toast-ready")
	if full:g.pub.press()
	else:click_control("pour")
	run(.65)
	assert(g.pub.stage==g.pub.DRINKING)
	if full:
		g.save()
		reload_progress()
		g.show_pending()
		assert(g.menu==g.FINALE and g.pub.stage==g.pub.DRINKING)
	run(4.)
	assert(g.pub_drinks==1 and g.supply.status==g.Supply.CREDITS and not g.can_rest())
	if full:
		reload_progress()
		g.show_pending()
		run(1.)
		assert(g.supply.status==g.Supply.CREDITS and g.pub_drinks==1)
	assert(g.supply.record.income==earned and g.supply.record.slices==slices)
	assert(is_equal_approx(g.inbox.counter_in,timer))
	assert(g.jars.filled==4 and g.jars.shelf.size()==3 and g.jars.fill_percent()==30)
	assert(is_equal_approx(g.supply.play_seconds,finish_time))
	await shot("credits")
	if full:g.accept_letter()
	else:click_control("accept")
	if full:
		reload_progress()
		g.show_pending()
	assert(not g.menu and g.can_rest() and g.supply.status==g.Supply.ARCHIVED and g.inbox.freight_in>0)
	assert(g.jars.filled==4 and g.jars.fill_percent()==30)
	await shot("endless")
	g.open_menu(g.PUB)
	assert(g.menu==g.PUB and g.pub.stage==g.pub.EMPTY)
	g.open_menu(0)
	g.produce(999.0)
	run(1.)
	assert(is_equal_approx(g.supply.play_seconds,finish_time))
	assert(g.money==balance+expected)
	# Two identical counter bags share one ticket even after the ending.
	g.ticket=g.new_ticket(false,2)
	g.ticket.lines=[g.ticket.entry(g.ticket.item,g.ticket.width,2)]
	g.wait_for_item()
	balance=g.money
	receipt=g.ticket.number
	sample_order()
	if full:reload_progress()
	else:run(3)
	assert(g.ticket.number==receipt and g.ticket.row==0 and g.ticket.packed()==1 and g.money==balance)
	sample_order()
	assert(g.money==balance+g.ticket.value and g.supply.jobs.is_empty())
	g.reset_game()
	assert(g.supply.shipped==0 and g.supply.jobs.is_empty() and not g.supply.level)
	assert(not g.supply.retail_orders and not g.supply.batches)
	assert(not g.supply.cancelled_orders and not g.supply.perfect_bags and not g.supply.returned_bags and g.supply.ready.is_empty())
	print("SUPPLY PASS: side by side tickets, manual freight, mixed line, side sales, ending, reset")

func drag_brush(x,z):
	var move=InputEventMouseMotion.new()
	move.position=g.camera.unproject_position(Vector3(x,0,z))
	g._input(move)

func swing_to(p):
	var e=InputEventMouseMotion.new()
	e.position=p
	e.relative=p-g.cursor
	g._input(e)

func special_tool_test():
	g.medals=g.Achievements.new()
	g.reset_game()
	g.sfx.muted=true
	g.money=4499
	g.get_gear(1,g.KATANA)
	assert(g.tool==0 and not g.owned_tools[g.KATANA])
	g.money=5000
	g.open_menu(g.GEAR)
	await shot("tool-shop")
	if full:g.get_gear(1,g.KATANA)
	else:click(Vector2(1057,459))
	assert(g.tool==g.KATANA and g.money==500)
	g.open_menu(0)
	g.supply.shipped=16
	g.ticket=g.new_ticket(false,1)
	g.ticket.item=1
	g.ticket.width=15
	g.ticket.lines=[g.ticket.entry(1,15,1)]
	g.wait_for_item()
	g.choose(1)
	g.change_width(1)
	assert(g.thickness==15 and g.auto_width())
	var initial_height=g.group.position.y
	run(.15)
	g.open_menu(g.STATS)
	run(.5)
	g.open_menu(0)
	run(.15)
	assert(is_zero_approx(g.phase) and g.group.position.y==initial_height)
	await shot("katana-ready")
	run(.35)
	assert(g.state==g.ENTER and is_equal_approx(g.phase,.35) and g.group.position.y>1.)
	await shot("katana-drop")
	mouse(Vector2(70,664),true)
	swing_to(Vector2(280,680))
	mouse(Vector2(280,680),false)
	assert(g.cutn==0)
	var mid=g.slash.point(g,.5)
	mouse(mid-Vector2(320,0),true)
	swing_to(mid-Vector2(310,0))
	assert(g.cutn==0)
	swing_to(mid)
	swing_to(mid+Vector2(290,0))
	assert(g.cutn==6 and g.state==g.ENTER and g.ticket.patience<0.)
	var hit_height=g.group.position.y
	run(.1)
	assert(is_equal_approx(g.phase,.35) and g.group.position.y==hit_height)
	assert(g.slash.age>0. and not g.supply.air_cuts)
	assert(g.slash.aerial and g.slash.center.y>=130. and g.slash.point(g,.5).is_equal_approx(mid))
	await shot("katana-first")
	run(.2)
	assert(is_equal_approx(g.phase,.35) and g.group.position.y==hit_height)
	run(4./60)
	assert(is_equal_approx(g.phase,.35+4./60) and g.group.position.y<hit_height)
	swing_to(g.slash.point(g,.5)-Vector2(200,0))
	mouse(mid,false)
	assert(g.state==g.BAG and g.pieces.size()==12 and g.cutn==11 and g.phase<0.)
	assert(g.supply.record.slices==12 and g.jars.unswept==g.jars.LOAF)
	assert(g.supply.air_cuts==1 and g.medals.pending.has(7) and g.money==500)
	run(.05)
	assert(g.group.position.y>g.PIECE_H)
	run(1./60)
	assert(is_equal_approx(g.group.position.y,g.PIECE_H))
	run(.15)
	await shot("katana-finish")
	g.open_menu(g.STATS)
	await shot("stats-after-katana")
	g.open_menu(0)
	run(.55)
	assert(is_equal_approx(g.group.position.y,g.PIECE_H) and g.needs_bag())
	await shot("katana-land")
	if full:
		reload_progress()
		assert(g.state==g.BAG and g.cutn==11 and g.tool==g.KATANA and g.supply.air_cuts==1)
	g.prepare_bag()
	g.pull(500)
	run(.8)
	g.pick_tag(1)
	g.drop_tag(g.tag_center())
	assert(g.ticket.marks.count(true)==4 and g.money==560)
	g.open_menu(g.GEAR)
	await shot("katana-owned")
	if full:g.get_gear(1,g.CHAINSAW)
	else:click(Vector2(832,459))
	assert(g.money==60 and g.tool==g.CHAINSAW)
	g.open_menu(0)
	g.clear_loaf()
	g.clear_crumbs()
	g.money+=500
	g.get_gear(2,g.GOLD_BOARD)
	g.ticket=g.new_ticket(false,1)
	g.ticket.item=0
	g.ticket.width=12
	g.ticket.lines=[g.ticket.entry(0,12,1)]
	g.wait_for_item()
	g.choose(0)
	run(1.)
	width_to(12)
	await shot("chainsaw")
	var at=Vector2(746,454)
	g.sfx.muted=false
	mouse(at,true)
	run(.16)
	assert(g.chain_age>0. and g.progress==0.)
	drag(Vector2(280,0))
	assert(g.progress==0.)
	run(.31)
	assert(g.progress>0. and g.progress<.8 and g.sfx.engine.playing)
	await shot("chainsaw-run")
	mouse(at,false)
	var partial=g.progress
	run(.55)
	assert(g.progress==partial and not g.sfx.engine.playing and g.chain_age==0.)
	mouse(at,true)
	run(.4)
	g.open_menu(1)
	assert(not g.sfx.engine.playing and not g.carrying)
	g.open_menu(0)
	g.sfx.muted=true
	if full:
		run(.95)
		g.save()
		reload_progress()
		assert(g.tool==g.CHAINSAW and g.chain_age==0. and not g.carrying)
	var key=InputEventKey.new()
	key.keycode=KEY_SPACE
	key.pressed=true
	g._input(key)
	run(3.)
	await shot("chainsaw-gold")
	run(6.)
	key.pressed=false
	g._input(key)
	assert(g.state==g.BAG and g.cutn==14 and g.chain_age==0.)
	var total=0
	for count in g.crumbs.gold_counts.values():total+=count
	assert(total==g.cutn*18*3)
	g.reset_game()
	# Thinnest cut: pause and resume between swings, or land and finish.
	for air in [true,false]:
		g.supply.shipped=16
		g.ticket=g.new_ticket(false,1)
		g.ticket.item=2
		g.ticket.width=8
		g.ticket.lines=[g.ticket.entry(2,8,1)]
		g.wait_for_item()
		g.money=4500
		g.get_gear(1,g.KATANA)
		assert(g.thickness==8)
		g.choose(2)
		run(.65)
		var center=g.slash.point(g,.5)
		var diagonal=Vector2(305,126)
		mouse(center-diagonal,true)
		swing_to(center+diagonal)
		assert(g.state==g.ENTER and g.cutn==11)
		if air:
			run(.1)
			swing_to(g.slash.point(g,.5)-diagonal)
			mouse(center,false)
			assert(g.phase<0. and g.state==g.BAG)
			g.robot=true
			run(.05)
			assert(not g.bag_ready and g.supply.air_cuts==1)
			run(1.)
			assert(g.state==g.LABEL)
		else:
			mouse(center,false)
			if full:
				reload_progress()
				assert(g.state==g.CUT and g.cutn==11)
			run(2.)
			assert(g.state==g.CUT and g.cutn==11)
			var space=InputEventKey.new()
			space.keycode=KEY_SPACE
			space.pressed=true
			g._input(space)
			assert(g.state==g.BAG and g.needs_bag() and not g.supply.air_cuts and not g.medals.pending.has(7))
		assert(g.cutn==21 and g.supply.record.slices==22)
		g.reset_game()
	# The bounce after first contact is too late. Only the first success gets a toast.
	g.medals=g.Achievements.new()
	g.money=4500
	g.get_gear(1,g.KATANA)
	var was_muted=AudioServer.is_bus_mute(0)
	var rewards=g.reward_sound
	AudioServer.set_bus_mute(0,true)
	g.sfx.muted=false
	for attempt in 4:
		g.reward_sound=attempt!=3
		g.clear_loaf()
		g.begin(0,true)
		run(.35)
		g.slash.strike(g,Vector2.RIGHT)
		assert(g.sfx.voices[g.sfx.idx].stream!=g.sfx.fx["air_finish"])
		run(.45 if not attempt else .25)
		g.slash.strike(g,Vector2.LEFT)
		var expected=["reward","air_finish","air_finish","slash"][attempt]
		assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx[expected])
		assert(g.state==g.BAG and g.supply.air_cuts==attempt)
		assert(g.medals.pending.has(7)==(attempt==1))
		run(2.5)
		if attempt:assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["land0"])
	g.sfx.muted=true
	g.reward_sound=rewards
	AudioServer.set_bus_mute(0,was_muted)
	g.reset_game()
	assert(g.supply.air_cuts==0 and g.medals.earned.has(7))
	print("SPECIAL TOOLS PASS: selection buffer, 300 ms hit stop, air finish sound, normal drop, air finishes, one-time medal, auto width, saw hold, pause, release, save and ",total," gold flakes")

func christmas_test():
	g.reset_game()
	g.sfx.muted=true
	g.money=500
	g.open_menu(g.GEAR)
	await shot("christmas-shop")
	if full:g.get_gear(2,g.CHRISTMAS)
	else:click(Vector2(1057,753))
	assert(g.money==0 and g.board_id==g.CHRISTMAS and g.garland.visible)
	g.open_menu(0)
	var rng=RandomNumberGenerator.new()
	rng.seed=2412
	for holiday in [false,true]:
		var cakes=0
		var seen=g.Ticket.discoveries()
		seen.fill(1)
		for i in 1800:
			var slip=g.Ticket.new()
			slip.issue(18,18,seen,rng,1,false,false,holiday)
			if slip.item in g.Ticket.FESTIVE:cakes+=1
		assert(abs(cakes-(900 if holiday else 450))<100)
	g.supply.shipped=16
	g.orders=16
	g.inbox.counter_in=100.
	var balance=0
	for id in [g.STOLLEN,g.BAUM,4]:
		g.ticket=g.new_ticket(false,1)
		g.ticket.item=id
		g.ticket.width=14
		g.ticket.lines=[g.ticket.entry(id,14,1)]
		g.wait_for_item()
		run(2.)
		width_to(14)
		if id==g.STOLLEN:await shot("christmas")
		cut_all()
		g.prepare_bag()
		g.pull(500)
		run(.7)
		g.pick_tag(id)
		g.drop_tag(g.tag_center())
		balance+=g.Ticket.full_price(id,0)*(2 if id in [g.STOLLEN,g.BAUM] else 1)
		assert(g.state==g.SEAL and g.money==balance)
		run(1.)
		if id==g.STOLLEN:await shot("christmas-bonus")
		run(1.3)
	assert(g.crumbs.count()>0 and g.crumbs.gold_counts.is_empty())
	for i in g.crumbs.occupied:assert(g.crumbs.mass[i]>>4==g.SUGAR)
	if full:
		g.save()
		reload_progress()
		assert(g.board_id==g.CHRISTMAS and g.money==balance)
		for id in [1,2,3,4,5]:
			var data=ConfigFile.new()
			assert(data.load(g.savefile)==OK)
			data.erase_section_key("bakery","board_catalog")
			data.set_value("bakery","collection",[g.owned_tools,[true,true,true,true,true,true],id,true])
			data.save(g.savefile)
			reload_progress()
			balance+=1450
			assert(g.board_id==[0,0,0,0,g.MIRROR,g.GOLD_BOARD][id] and not g.garland.visible)
			assert(g.owned_boards==[true,true,true,false] and g.money==balance)
			g.save()
			reload_progress()
			assert(g.money==balance)
	g.reset_game()
	assert(not g.garland.visible)
	print("CHRISTMAS PASS: threefold weights, pastry bonus, sugar, catalog and migration")

func fifth_order():
	# The first regular idle window for sweeping is after the fifth bag.
	g.reset_game()
	g.supply.shipped=4
	g.supply.retail_orders=4
	g.receipts.restore([],4,0)
	g.orders=4
	g.ticket=g.counter_ticket()
	g.wait_for_item()

func gold_test():
	fifth_order()
	g.sfx.muted=true
	g.money=500
	g.open_menu(g.GEAR)
	await shot("gold-shop")
	if full:g.get_gear(2,g.GOLD_BOARD)
	else:click(Vector2(607,753))
	assert(g.money==0 and g.board_id==g.GOLD_BOARD and g.boards[g.GOLD_BOARD].visible)
	g.open_menu(0)
	g.inbox.counter_in=100.
	g.levels=[0,0,3,1,1]
	g.motor=true
	g.robot=true
	g.labeling=true
	run(2.)
	g.start_motor()
	run(1.7)
	assert(g.shavings.size()>0)
	for chip in g.shavings:assert(chip.tint==g.GOLD_FLAKE)
	await shot("gold-cut")
	run(5.)
	assert(g.state==g.IDLE and g.supply.shipped==5 and g.money==48)
	var total=0
	for i in g.crumbs.occupied:
		assert(g.crumbs.mass[i]>>4==g.GOLD_FLAKE)
		total+=g.crumbs.gold_counts[i]
	assert(total>=14*12)
	await shot("gold")
	var handle=g.camera.unproject_position(g.brush.to_global(Vector3(1.42,.58,0)))
	mouse(handle,true)
	assert(g.brush.held)
	drag_brush(2.4,1.9)
	drag_brush(.6,1.9)
	assert(g.money==48)
	for z in [2.4,1.9,1.4,.9,.4,-.1,-.6,-1.1,-1.6,-2.1,-2.6]:
		drag_brush(5.96,z)
		drag_brush(-5.96,z)
		run(.03)
	mouse(Vector2(293,510),false)
	run(.42)
	var swept=total
	for amount in g.crumbs.gold_counts.values():swept-=amount
	assert(g.jars.loose.size()+roundi(g.jars.unswept)==g.jars.LOAF)
	print("JAR: ",total," twin-cut crumbs for 1/10 jar")
	assert(swept>total*.9 and (g.money-48)*g.FLAKES_PER_CENT+g.gold_remainder==swept)
	await shot("gold-swept")
	# Saturate a mixed pile and switch boards. A full particle pool must not cap payment.
	g.clear_crumbs()
	g.gold_remainder=0
	var before=g.money
	for i in 60:
		g.crumbs.settle(Vector3.ZERO,.03,g.GOLD_FLAKE if i<39 else 0)
	g.get_gear(2,0)
	if full:reload_progress()
	assert(g.board_id==0 and g.money==before)
	g.spawn_crumbs(40,2.,.22)
	g.crumbs.sweep(Vector2(-1,0),Vector2(6,0))
	assert(g.money==before+3 and g.gold_remainder==9 and g.crumbs.gold_counts.is_empty())
	assert(g.supply.record.gold>=39 and g.supply.record.income>=1)
	if full:
		g.save()
		reload_progress()
	g.crumbs.sweep(Vector2(-1,0),Vector2(6,0))
	assert(g.money==before+3 and g.gold_remainder==9)
	g.crumbs.settle(Vector3.ZERO,.02,g.GOLD_FLAKE)
	g.crumbs.sweep(Vector2(-1,0),Vector2(6,0))
	assert(g.money==before+4 and g.gold_remainder==0)
	g.reset_game()
	assert(g.money==0 and g.crumbs.gold_counts.is_empty() and not g.owned_boards[g.GOLD_BOARD])
	print("GOLD PASS: ",total," flakes, ",swept," swept, value conserved on merge, switch and reload")

func jar_test():
	g.reset_game()
	g.sfx.muted=true
	g.inbox.counter_in=1000.
	g.ticket.patience=-1
	for i in 10:
		g.levels[2]=[0,1,2,3,4][i%5]
		g.motor=g.levels[2]>0
		g.ticket.width=8 if i<5 else 18
		g.thickness=g.ticket.width
		g.begin(0,false)
		if g.motor:
			g.start_motor()
			run(14.)
		else:cut_all()
		assert(g.state==g.BAG)
		run(1.)
		assert(g.jars.unswept==g.jars.LOAF*(i+1) and not g.jars.filled)
		g.clear_loaf()
		g.wait_for_item()
		await get_tree().process_frame
	for i in 17:
		var z=-2.85+i*.36
		g.crumbs.sweep(Vector2(-6,z),Vector2(6,z))
	assert(not g.crumbs.count() and g.crumbs.chips_on_board==0)
	assert(g.jars.filled==1 and g.jars.loose.is_empty() and g.jars.unswept==0.)
	run(.18)
	await shot("jar-cap")
	run(.9)
	assert(g.jars.jars[1].root.visible and not g.jars.jars[0].food.visible)
	g.jars.collect(1,g.jars.CAPACITY-1)
	assert(g.jars.fill_percent()==99)
	g.jars.collect(1,1)
	assert(g.jars.fill_percent()==0 and g.jars.filled==2)
	g.reset_game()
	print("JAR PASS: ten loaves at 8 and 18 mm by hand and all four machines, one full jar")

func chip_count():
	var n=g.crumbs.count()
	for extra in g.crumbs.extras.values():n+=extra
	return n

func brush_test():
	fifth_order()
	g.sfx.muted=true
	g.inbox.counter_in=100.
	sample_order()
	var handle=g.camera.unproject_position(g.brush.to_global(Vector3(1.42,.58,0)))
	click(handle)
	assert(not g.brush.held and not g.carrying)
	run(4.)
	assert(g.state==g.IDLE and g.crumbs.count()>45 and g.shavings.is_empty())
	assert(g.receipts.total==5 and g.receipts.slips.visible_instance_count==5)
	var first_chips=chip_count()
	assert(g.jars.unswept==g.jars.LOAF and first_chips==g.crumbs.chips_on_board)
	print("JAR: ",first_chips," hand-cut crumbs for 1/10 jar")
	var balance=g.money
	await shot("crumbs")
	var first=g.crumbs.mass.duplicate()
	for j in 8:
		for i in 16:
			g.spawn_crumbs(16,-2.8+i*.35,.28)
			for k in 21:g.dust(1./60)
		for k in 60:g.dust(1./60)
		await get_tree().process_frame
	var count=g.crumbs.count()
	assert(count>260 and g.shavings.is_empty())
	for i in first.size():assert((first[i]&15)<=(g.crumbs.mass[i]&15))
	var accumulated=g.crumbs.mass.duplicate()
	var chips=chip_count()
	g.jars.unswept=32*g.jars.LOAF
	if full:
		g.save()
		g.clear_crumbs()
		reload_progress()
	run(3.)
	assert(g.crumbs.mass==accumulated and g.crumbs.count()==count)
	assert(chip_count()==chips and not g.jars.filled and g.jars.loose.is_empty())
	await shot("crumbs-piled")
	mouse(handle,true)
	assert(g.brush.held)
	drag_brush(2.4,-2.55)
	drag_brush(.2,-2.55)
	run(.1)
	await shot("sweeping")
	drag_brush(-5.95,-2.55)
	run(.5)
	assert(g.crumbs.count()<count)
	for z in [-2.4,-1.85,-1.3,-.75,-.2,.35,.9,1.45,2.,2.55,2.78]:
		drag_brush(5.96,z)
		drag_brush(-5.96,z)
		run(.03)
	mouse(Vector2(293,510),false)
	run(.6)
	assert(g.money==balance and g.orders==5)
	assert(not g.brush.held and g.brush.position.is_equal_approx(g.brush.HOME))
	assert(g.crumbs.count()<count*.05 and g.shavings.is_empty())
	var filled=g.jars.filled
	var loose=g.jars.loose.duplicate()
	assert(filled*g.jars.CAPACITY+loose.size()+roundi(g.jars.unswept)==32*g.jars.LOAF and filled==3)
	assert(chip_count()==g.crumbs.chips_on_board and chip_count()<chips*.05)
	assert(g.jars.shelf.size()==3)
	run(1.7)
	if full:
		var cleaned=g.crumbs.mass.duplicate()
		reload_progress()
		assert(g.crumbs.mass==cleaned and g.jars.filled==filled and g.jars.loose==loose)
	await shot("brushed")
	mouse(handle,true)
	g.inbox.counter_in=.04
	run(1.3)
	assert(g.state==g.ORDER and g.brush.held)
	g.open_menu(1)
	assert(not g.brush.held and not g.brush.contact.visible)
	g.open_menu(0)
	g.choose(g.ticket.item)
	run(1.)
	assert(g.state==g.CUT)
	g.reset_game()
	assert(g.shavings.is_empty() and not g.crumbs.count())
	assert(g.jars.filled==0 and g.jars.shelf.is_empty() and g.receipts.total==0)
	print("BRUSH PASS: persistent piles beyond 260, fast sweeps, return, new order, pause and reset")

func reel_test():
	g.reset_game()
	g.sfx.muted=true
	g.supply.shipped=14
	g.orders=14
	g.supply.retail_orders=14
	g.next_odd=20
	g.ticket=g.new_ticket(false,1)
	g.wait_for_item()
	g.begin(g.ticket.item,false)
	while g.state==g.CUT:g.step_cut(true)
	g.prepare_bag()
	g.pull(500)
	run(.75)
	assert(g.state==g.LABEL and g.dispenser.stock==[0,1,2,3])
	for y in [390,490,690]:
		click(Vector2(1300,y))
		assert(not g.peeling and g.state==g.LABEL and not g.misdrop)
	await shot("rack-ready")
	for id in g.dispenser.stock:
		var p=label_at(id)
		for edge in [Vector2(0,-20),Vector2(-13,10),Vector2(12,-5),Vector2(0,20)]:
			assert(g.ui.tag_at(p+edge)==id)
		hover_at(p)
		assert(g.dispenser.hovered==id)
		if id in [0,2,3]:await shot("rack-hover%d"%id)
		click(p)
		assert(not g.peeling and g.state==g.LABEL and not g.misdrop)
	var reel=label_at(g.ticket.item)
	hover_at(reel)
	mouse(reel,true)
	hover_at(reel+Vector2(-26,22))
	assert(g.peeling and g.dispenser.unrolled>0. and g.dispenser.unrolled<1.)
	await shot("rack-peel")
	hover_at(reel.lerp(g.tag_center(),.62))
	assert(g.dispenser.unrolled==1.)
	await shot("rack-drag")
	g.open_menu(1)
	g.open_menu(0)
	assert(not g.peeling and g.state==g.LABEL)
	hover_at(Vector2(950,430))
	assert(g.dispenser.hovered==-1)
	mouse(reel,true)
	mouse(g.tag_center(),false)
	assert(g.state==g.SEAL and g.ticket.marks[2] and g.ticket.marks[3])
	g.reset_game()
	print("REELS PASS: four rolls, no old targets, hover, peel, cancel and retry")

func slicer_test():
	g.reset_game()
	g.sfx.muted=true
	g.money=2500
	g.buy(2)
	g.change_width(2)
	run(2.)
	assert(g.thickness==14 and g.pieces[0].b==14 and not g.auto_width())
	g.start_motor()
	run(.20)
	assert(g.cutn==0)
	run(.05)
	assert(g.cutn==1)
	g.buy(2)
	assert(g.auto_width() and not g.auto_cut() and g.thickness==12)
	assert(g.pieces[0].b==14 and g.pieces[1].b==26)
	g.change_width(-1)
	assert(g.thickness==12)
	g.toggle(2)
	run(.3)
	g.change_width(1)
	assert(not g.motor and g.thickness==13)
	g.toggle(2)
	assert(g.thickness==12 and g.pieces[1].b==26)
	g.start_motor()
	run(.25)
	assert(g.cutn==2)
	g.buy(2)
	assert(g.money==0 and g.auto_width() and g.levels[2]==3)
	run(.3)
	g.start_motor()
	run(.25)
	assert(g.cutn==4)
	g.reset_game()
	g.money=1300
	g.buy(2)
	g.change_width(4)
	run(2.)
	g.start_motor()
	run(.18)
	g.buy(2)
	assert(g.progress>0 and g.thickness==16)
	g.start_motor()
	run(.35)
	assert(g.pieces[0].b==16 and g.pieces[1].b==28 and g.thickness==12)
	g.reset_game()
	g.money=1300
	g.buy(2)
	g.buy(2)
	g.supply.shipped=16
	g.ticket=g.new_ticket(false,2)
	g.ticket.lines=[g.ticket.entry(1,8,1),g.ticket.entry(2,18,1)]
	g.ticket.item=1
	g.ticket.width=8
	g.wait_for_item()
	for mm in [8,18]:
		assert(g.ticket.width==mm and g.thickness==mm)
		g.choose(g.ticket.item)
		run(1.)
		assert(g.pieces[0].b==mm and not g.machine_running)
		if full:
			g.save()
			reload_progress()
			assert(g.auto_width() and g.thickness==mm)
			g.start_motor()
		else:
			await shot("auto-width%d"%mm)
			assert(not g.ui.hitboxes.any(func(b):return b[1]=="width"))
			click_control("start")
		run(15)
		assert(g.state==g.BAG)
		g.prepare_bag()
		g.pull(500)
		run(1.)
		g.pick_tag(g.ticket.item)
		g.drop_tag(g.tag_center())
		assert(g.state==g.SEAL and g.ticket.marks.count(true)==4)
		run(4.)
	g.reset_game()
	print("SLICER PASS: all speeds, guide lock, toggle, mid-cut upgrade, mixed widths and two perfect bags")

func mirror_test():
	g.reset_game()
	g.sfx.muted=true
	g.money=500
	if full:
		g.owned_boards.pop_back()
		g.save()
		reload_progress()
		assert(g.owned_boards.size()==g.BOARDS.size() and not g.owned_boards[g.MIRROR])
	g.open_menu(g.GEAR)
	await shot("mirror-shop")
	if full:g.get_gear(2,g.MIRROR)
	else:click(Vector2(832,753))
	assert(g.money==0 and g.board_id==g.MIRROR and g.boards[g.MIRROR].visible)
	g.open_menu(0)
	g.supply.shipped=16
	g.ticket=g.new_ticket(false,3)
	g.ticket.item=1
	g.ticket.width=15
	g.ticket.lines=[g.ticket.entry(1,15,2),g.ticket.entry(0,12,1)]
	g.wait_for_item()
	g.choose(1)
	run(1.)
	await shot("mirror-cut")
	width_to(15)
	cut_all()
	g.prepare_bag()
	g.pull(500)
	run(.8)
	g.pick_tag(1)
	# Exercise the real seal path with a reproducible winning roll.
	var next=g.rng.state
	while g.rng.randi_range(0,1)==0:next=g.rng.state
	g.rng.state=next
	g.drop_tag(g.tag_center())
	assert(g.ticket.mirrored and g.ticket.packed()==2 and g.money==0)
	assert(g.ticket.value==120 and g.supply.perfect_bags==2)
	run(1.05)
	assert(is_instance_valid(g.mirror_bag) and g.mirror_bag.visible)
	await shot("mirror")
	if full:reload_progress()
	else:run(1.4)
	assert(g.board_id==g.MIRROR and g.ticket.row==1 and not g.ticket.mirrored)
	assert(g.ticket.packed()==2 and not g.mirror_bag)
	sample_order()
	assert(g.supply.shipped==19 and g.supply.perfect_bags==3 and g.money==170)
	assert(not g.ticket.mirrored and g.supply.retail_orders==1)
	var flow=g.Supply.new()
	var t=g.Ticket.new()
	t.issue(16,99,[],g.rng,3,true)
	t.grade(t.item,[t.width+1],t.item,true,false,0)
	flow.accept(t,true)
	assert(t.rejected and not t.mirrored and t.packed()==0)
	t.retry()
	t.grade(t.item,[t.width],t.item,true,false,0)
	flow.accept(t,false)
	assert(t.packed()==1 and not t.mirrored)
	flow.accept(t,true)
	assert(t.mirrored and t.packed()==3 and flow.ready.size()==1)
	assert(flow.dispatch(t.number).value==3*t.payout)
	flow.automatic=true
	flow.level=1
	t.issue(17,99,[],g.rng,10,true)
	t.grade(t.item,[t.width],t.item,true,false,0)
	flow.accept(t,true)
	assert(flow.jobs.front().done==2 and t.value==10*t.payout)
	flow.advance(99)
	assert(flow.perfect_bags==13 and flow.dispatch(t.number).qty==10)
	t.issue(18,99,[],g.rng,2,false,true)
	t.grade(t.item,[t.width],t.item,true,false,0)
	flow.accept(t,true)
	assert(not t.mirrored and t.packed()==1 and t.lines[1].done==0)
	g.reset_game()
	print("MIRROR PASS: shop, mixed recipes, save, copy, miss, rejection and belt")

func rack_test():
	g.reset_game()
	g.sfx.muted=true
	g.money=2499
	g.levels[2]=3
	g.buy(2)
	assert(g.price(2)==2500 and g.levels[2]==3 and g.money==2499)
	g.money+=1
	g.open_menu(2)
	await shot("rack-price")
	if full:g.buy(2)
	else:click(Vector2(1024,441))
	assert(g.money==0 and g.price(2)<0 and g.levels[2]==4)
	g.notes=[]
	await shot("rack-shop")
	g.open_menu(0)
	g.get_gear(2,0)
	g.supply.shipped=16
	g.inbox.counter_in=100.
	for spec in [[1,12],[0,8],[6,18],[g.STOLLEN,14]]:
		var id=spec[0]
		var width=spec[1]
		if id==g.STOLLEN:
			g.money+=500
			g.get_gear(2,g.CHRISTMAS)
		g.ticket=g.new_ticket(false,1)
		g.ticket.item=id
		g.ticket.width=width
		g.ticket.lines=[g.ticket.entry(id,width,1)]
		g.wait_for_item()
		if g.ticket.needs_choice():g.choose(id)
		run(2.)
		assert(g.state==g.CUT and g.rack.visible and not g.machine_base.visible and not g.auto_cut())
		var cuts=g.pieces.size()-1
		assert(g.blade_count()==cuts and g.thickness==width)
		for j in g.rack.blades.size():
			assert(g.rack.blades[j].visible==(j<cuts))
			if j<cuts:assert(is_equal_approx(g.rack.blades[j].position.x,g.blade_x(j)))
		if id==1:
			g.toggle(2)
			assert(not g.rack.visible and g.knife.visible)
			g.toggle(2)
			await shot("rack-start")
			if full:g.start_motor()
			else:click_control("start")
		else:g.start_motor()
		run(.45)
		assert(g.cutn==0 and g.auto_cut() and g.rack.bridge.position.y<g.H[id])
		if id==1:
			await shot("rack-cut")
			if full:
				g.save()
				reload_progress()
				assert(g.auto_cut() and g.progress>.39 and g.progress<.43)
		if id==g.STOLLEN:await shot("rack-stollen")
		run(.38)
		assert(g.rack.bridge.position.y<.1)
		if id==1:await shot("rack-down")
		run(.50)
		assert(g.state==g.BAG and not g.needs_bag() and g.cutn==cuts and not g.rack.visible)
		assert(g.pieces[0].fall>g.pieces[cuts-1].fall)
		if id==1:await shot("rack-fall")
		run(.22)
		assert(g.needs_bag())
		if id==1:await shot("rack-finished")
		g.prepare_bag()
		g.pull(500)
		run(.7)
		g.pick_tag(id)
		g.drop_tag(g.tag_center())
		assert(g.ticket.marks.count(true)==4)
		run(2.2)
	assert(g.jars.unswept==4*g.jars.LOAF)
	print("JAR: ",g.crumbs.chips_on_board," rack-cut crumbs from four items for 4/10 jar")
	g.reset_game()
	print("RACK PASS: price, start, travel, resume, cascade, 8/12/14/18 mm and heel")

func twin_test():
	g.reset_game()
	g.sfx.muted=true
	g.money=2499
	for i in 3:g.buy(2)
	assert(g.levels[2]==2 and g.price(2)==1200 and g.money==1199)
	g.money+=1
	g.open_menu(2)
	await shot("twin-price")
	g.buy(2)
	assert(g.levels[2]==3 and g.money==0 and g.price(2)==2500)
	g.open_menu(0)
	g.supply.shipped=16
	g.ticket=g.new_ticket(false,1)
	g.ticket.item=1
	g.ticket.width=15
	g.ticket.lines=[g.ticket.entry(1,15,1)]
	g.wait_for_item()
	g.choose(1)
	run(1.)
	assert(g.pieces.size()==12 and g.paired_cut() and g.twin_wheel.visible)
	assert(is_equal_approx(g.twin_wheel.position.x,15*g.U))
	g.toggle(2)
	assert(not g.paired_cut() and not g.machine_base.visible)
	g.toggle(2)
	await shot("twin-start")
	if full:g.start_motor()
	else:click_control("start")
	run(.14)
	assert(g.cutn==0 and g.pieces[0].right.visible and g.pieces[1].right.visible)
	if full:
		g.save()
		reload_progress()
		assert(g.auto_cut() and g.paired_cut() and g.progress>.5)
	for i in 5:g.advance(1./60)
	assert(g.cutn==2 and g.wheel.position.z>2.8)
	await shot("twin-pair")
	for i in 11:g.advance(1./60)
	assert(g.cutn==2 and g.wheel.position.z>2.8)
	for i in range(2,6):
		for step in 14:g.advance(1./60)
		assert(g.cutn==i*2)
		if i==3:await shot("twin-pass")
		for step in 11:g.advance(1./60)
	assert(not g.paired_cut() and not g.twin_guard.visible and not g.twin_wheel.visible)
	run(.25)
	assert(g.state==g.BAG and g.cutn==11)
	g.prepare_bag()
	g.pull(500)
	run(.8)
	g.pick_tag(1)
	g.drop_tag(g.tag_center())
	assert(g.ticket.marks.count(true)==4 and g.orders==1)
	g.reset_game()
	g.levels[2]=3
	g.motor=true
	g.ticket.width=8
	g.ticket.lines[0].width=8
	g.wait_for_item()
	run(2.)
	assert(is_equal_approx(g.twin_wheel.position.x,8*g.U))
	g.start_motor()
	run(4.4)
	assert(g.cutn==21 and g.state==g.BAG)
	g.reset_game()
	g.levels[2]=3
	g.motor=true
	run(2.)
	g.start_motor()
	run(2.85)
	assert(g.cutn==14 and g.state==g.BAG and g.pieces.size()==15)
	g.reset_game()
	print("TWIN PASS: price, blade spacing, manual switch, resume, even and odd cuts")

func label_machine_test():
	g.reset_game()
	g.sfx.muted=true
	g.money=499
	g.buy(4)
	assert(g.money==499 and not g.labeling and not g.auto_label())
	g.money+=1
	run(2.)
	while g.state==g.CUT:g.step_cut(true)
	g.prepare_bag()
	g.pull(500)
	run(1.2)
	assert(g.state==g.LABEL and g.price(4)==500)
	g.open_menu(2)
	await shot("upgrade-label")
	g.buy(4)
	assert(g.auto_label() and g.money==0 and g.price(4)<0)
	g.open_menu(0)
	if full:reload_progress()
	assert(g.state==g.LABEL and g.auto_label())
	run(.16)
	click(label_at(0))
	assert(g.state==g.LABEL and not g.peeling)
	await shot("auto-label")
	g.toggle(4)
	run(.8)
	assert(g.state==g.LABEL and not g.labeling)
	g.toggle(4)
	run(.52)
	assert(g.state==g.SEAL and g.orders==1 and g.money==48)
	run(1.)
	assert(g.money==48)
	g.reset_game()
	g.buy(4)
	assert(not g.auto_label() and g.levels[4]==0)
	print("LABEL MACHINE PASS: single purchase, pause, auto select, one payout, reset")

func pastry_test():
	assert(g.Ticket.discoveries([2,4,1,5,3])==[2,4,1,5,3,0,0,0])
	assert(g.medals.BOOK[17][0]==g.Ticket.odd_count())
	for id in [g.BAUM,g.STOLLEN,g.BRICK,g.WURST,g.SOAP]:
		g.reset_game()
		g.sfx.muted=true
		g.supply.shipped=16
		g.orders=16
		g.supply.retail_orders=16
		g.next_odd=16
		g.found.fill(1)
		g.found[id-4]=0
		g.ticket=g.new_ticket(false,1)
		assert(g.ticket.item==id and g.ticket.labels==[id])
		g.ticket.width=14
		g.ticket.lines[0].width=14
		g.wait_for_item()
		g.thickness=g.ticket.width
		run(2.)
		assert(g.state==g.CUT and g.type_id==id)
		await shot("cake%d"%id)
		for j in 3:cut()
		await shot("cake%d-cut"%id)
		if full:
			reload_progress()
			assert(g.type_id==id and g.cutn==3)
		cut_all()
		g.prepare_bag()
		g.pull(500)
		run(.75)
		assert(g.state==g.LABEL and g.ui.tag_at(label_at(id))==id)
		await shot("cake%d-label"%id)
		if id==g.STOLLEN:
			g.money=500
			g.buy(4)
			run(.54)
		else:
			mouse(label_at(id),true)
			mouse(g.tag_center(),false)
		assert(g.state==g.SEAL and g.ticket.marks.count(true)==4 and g.found[id-4]==1)
		assert(g.picked_tag==id and g.orders==17)
		run(.82)
		await shot("cake%d-pack"%id)
		g.open_menu(3)
		if id==g.SOAP:await shot("cake-catalog")
		g.open_menu(0)
	g.reset_game()
	print("SPECIAL ITEMS PASS: ticket, manual cuts, loose label, auto labeller, payout, collection")

func framing_test():
	for r in [.37,.19,.66,.29]:
		var left=1440.0
		var right=0.0
		var bottom=0.0
		for point in g.rectloop(5.43,2.92,r):
			for y in [0,-.36]:
				var at=g.camera.unproject_position(Vector3(point.x,y,point.y))
				left=minf(left,at.x)
				right=maxf(right,at.x)
				bottom=maxf(bottom,at.y)
		print("BOARD gutters ",roundi(left)," / ",roundi(1440-right)," px, bottom ",roundi(900-bottom))
		assert(left>82 and right<1358 and absf(left-(1440-right))<12 and bottom<892)

func unit_test():
	assert(g.ui.elapsed_text(59.99)=="00:00:59")
	assert(g.ui.elapsed_text(3600.)=="01:00:00")
	assert(g.ui.elapsed_text(360061.)=="100:01:01")
	var legacy=g.Supply.new()
	legacy.restore({},42)
	assert(legacy.partial_time and legacy.play_seconds==0.)
	legacy.play_seconds=12.5
	legacy.restore(legacy.store(),42)
	assert(legacy.partial_time and legacy.play_seconds==12.5)
	g.wake_time=0
	assert(g.frame_limit(false)==10)
	g.open_menu(1)
	g.wake_time=0.
	assert(g.frame_limit(true)==24 and g.frame_limit(false)==5)
	g.open_menu(0)
	assert(g.frame_limit(true)==60)
	framing_test()
	economy_test()
	triple_test()
	production_test()
	var order=g.Ticket.new()
	var counts=g.Ticket.discoveries()
	for level in 36:
		order.issue(level,100,counts,g.rng)
		assert(order.item<4 and g.NEED[order.item]<=level)
		assert(order.labels.count(order.item)==1 and order.width in range(8,19))
		for id in order.labels:assert(g.NEED[id]<=level and order.labels.count(id)==1)
		assert(order.labels==range(order.bread_count()))
	var old_order=order.store()
	old_order.labels=[3,0,1]
	order.restore(old_order)
	assert(order.labels==[0,1,2,3])
	for i in g.Ticket.odd_count():
		var found=g.Ticket.discoveries()
		found.fill(1)
		found[i]=0
		order.issue(16,16,found,g.rng)
		assert(order.item==i+4 and order.labels==[order.item])
		var old_slip=order.store()
		old_slip.labels=[1,order.item,2]
		order.restore(old_slip)
		assert(order.labels==[order.item])
	order.item=0
	order.width=12
	var full_pay=order.grade(0,[12,12,12],0,true,false,0)
	assert(full_pay==50 and g.euros(full_pay)==("0,50 €" if g.german else "€0.50"))
	for tier in 4:
		assert(order.grade(0,[12],0,true,false,tier)==[50,60,70,80][tier])
		assert(order.grade(0,[12],0,true,true,tier)==[48,57,67,76][tier])
	assert(g.euros(0)==("0,00 €" if g.german else "€0.00") and g.euros(1001)==("10,01 €" if g.german else "€10.01"))
	for n in 16:
		var a=n&1!=0
		var b=n&2!=0
		var c=n&4!=0
		var d=n&8!=0
		var paid=order.grade(0 if a else 1,[12,12 if b else 9,12],0 if c else 1,d,false,0)
		assert(order.marks==[a,b,c,d])
		if n!=15:assert(paid<full_pay)
	print("PASS: unlock gates, tags, all 16 score combinations")

func bag_test():
	g.reset_game()
	g.sfx.muted=true
	run(2.)
	await shot("loaf")
	cut_all()
	var button=g.ui.BAG_BUTTON.get_center()
	assert(g.needs_bag() and not g.bagmesh.visible and g.drawn==0.)
	mouse(Vector2(752,478),true)
	drag(Vector2(512,0))
	mouse(Vector2(752,478),false)
	run(.4)
	assert(g.drawn==0. and not g.bagmesh.visible)
	await shot("ready")
	click(button)
	run(.45)
	assert(g.bag_ready and not g.needs_bag() and g.drawn==0. and g.bagmesh.visible)
	assert(g.bagmesh.scale.y==1. and g.bagmesh.scale.z==1.)
	await shot("primed")
	if full:
		reload_progress()
		assert(g.bag_ready and g.drawn==0. and g.bagmesh.visible)
	var grip=Vector2(350,490)
	mouse(grip,true)
	drag(Vector2(180,0))
	run(.16)
	await shot("half")
	drag(Vector2(310,0))
	mouse(grip,false)
	run(.6)
	assert(g.state==g.LABEL and g.drawn==1.)
	await shot("wrap")
	g.reset_game()
	g.supply.shipped=72
	g.supply.bulk_intro=true
	g.supply.level=1
	g.ticket=g.new_ticket(true,8)
	g.wait_for_item()
	for i in 3:g.inbox.pending.append(g.new_ticket(false,1))
	g.thickness=8
	g.begin(2,false)
	cut_all()
	await shot("busy")
	click(button)
	run(.35)
	assert(g.bagmesh.visible and g.bagmesh.scale.z==1. and g.gather()==1.)
	await shot("seed-bag")
	mouse(grip,true)
	drag(Vector2(111,0))
	mouse(grip+Vector2(111,0),false)
	run(.15)
	assert(g.state==g.BAG and absf(g.drawn-111./480.)<.001)
	g.money=500
	g.buy(3)
	run(.11)
	assert(g.robot and not g.needs_bag() and g.drawn>.3)
	run(1.)
	assert(g.state==g.LABEL)
	g.reset_game()
	g.money=500
	g.buy(3)
	run(2.)
	while g.state==g.CUT:g.step_cut(true)
	run(.35)
	assert(g.state==g.BAG and g.drawn>.3 and g.drawn<.7 and g.bagmesh.visible)
	await shot("motor-pull")
	run(.16)
	assert(g.state==g.LABEL and g.drawn==1.)
	g.reset_game()
	g.ticket.item=6
	g.begin(6,false)
	while g.state==g.CUT:g.step_cut(true)
	run(.65)
	var key=InputEventKey.new()
	key.keycode=KEY_SPACE
	key.pressed=true
	g._input(key)
	run(.3)
	assert(g.drawn>0. and g.drawn<1. and g.bagmesh.visible)
	run(.5)
	key.pressed=false
	g._input(key)
	assert(g.state==g.LABEL and g.drawn==1.)
	g.reset_game()
	print("BAGS PASS: prepare button, unprepared drag, resume, drag, mid-bag upgrade, automatic bag, short sleeve and keyboard")

func check_music_loop(seconds):
	var music=g.music
	assert(music.playing and not music.stream_paused)
	assert(music.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD)
	assert(music.stream.loop_begin==0 and music.stream.loop_end==roundi(seconds*44100))
	assert(is_equal_approx(music.stream.get_length(),seconds))
	music.seek(seconds-.12)
	await get_tree().create_timer(.4).timeout
	var pos=music.get_playback_position()
	assert(pos>0. and pos<1. and music.playing)

func home_test():
	await check_music_loop(54.4)
	assert(get_tree().current_scene==g)
	assert(g.menu==g.HOME and not g.serial and not g.has_save)
	assert(g.get_viewport().disable_3d and g.title_scene.texture.get_width()>0)
	run(5)
	assert(not g.serial and not g.inbox.pending.size() and g.supply.play_seconds==0.)
	await shot("home")
	for target in g.ui.hitboxes:assert(target[1]!="sound")
	click_control("music")
	assert(not g.music.enabled and g.music.stream_paused and not g.sfx.muted)
	click_control("music")
	assert(g.music.enabled and not g.music.stream_paused and not g.sfx.muted)
	var lang=g.german
	click(Vector2(1150 if lang else 1310,76))
	assert(lang!=g.german)
	assert(g.get_window().title=="Brotzeit · "+("Mord und Brotschlag" if g.german else "杀面包模拟器"))
	g.has_save=true
	await shot("home-continue")
	click_control("confirm_new")
	await shot("home-confirm")
	assert(g.confirm_new)
	click_control("confirm_new")
	assert(not g.confirm_new and not g.serial)
	g.has_save=false
	await shot("home-alt")
	click_control("play")
	assert(not g.get_viewport().disable_3d and g.title_scene==null)
	assert(g.menu==g.BRIEF and g.serial==1)
	assert(g.music.at_work and not g.music.playing)
	run(1.)
	assert(not g.music.playing and g.music.shift_time==0.)
	await shot("home-intro")
	click_control("accept")
	run(.6)
	assert(not g.music.playing and g.sfx.idx==1)
	assert(g.sfx.voices[1].stream==g.sfx.fx["receipt"])
	run(1.6)
	assert(g.state==g.CUT and is_equal_approx(g.music.volume_db,g.music.SHIFT_DB))
	await check_music_loop(40.)
	await shot("home-workbench")
	click_control("sound")
	assert(g.sfx.muted and g.music.muted and g.music.stream_paused)
	click_control("sound")
	assert(not g.sfx.muted and not g.music.stream_paused)
	g.open_menu(1)
	assert(g.music.stream_paused)
	var music_position=g.music.get_playback_position()
	await shot("home-pause")
	click_control("music")
	assert(not g.music.enabled and not g.sfx.muted)
	click_control("language")
	assert(lang==g.german)
	assert(g.get_window().title=="Brotzeit · "+("Mord und Brotschlag" if g.german else "杀面包模拟器"))
	g.open_menu(0)
	assert(g.state==g.CUT and g.serial==1)
	assert(g.music.stream_paused and not g.preferences.get_value("audio","music"))
	g.toggle_audio(true)
	assert(not g.music.stream_paused)
	await get_tree().create_timer(.08).timeout
	assert(g.music.get_playback_position()>=music_position)
	g.music.stop()
	await drain_test_audio()
	print("MUSIC PASS: both loop points, immediate cut, printer, intro, independent toggles, pause and resume")
	print("HOME PASS: frozen time, language, cancel, first brief, workbench and pause")

func equipment_migration_test():
	assert(g.PRICES.slice(2)==[[800,500,1200,2500],[500],[500]])
	assert(g.GEAR_COST[1][3]==500 and g.GEAR_COST[2]==[0,500,500,500])
	g.save()
	var data=ConfigFile.new()
	assert(data.load(g.savefile)==OK)
	data.erase_section_key("bakery","equipment_version")
	data.set_value("bakery","gold_remainder",19)
	for old_level in 6:
		var shop=data.get_value("bakery","shop")
		shop[2]=[0,0,old_level,1,mini(2,old_level)]
		shop[3]=old_level>0
		shop[5]=old_level>0
		data.set_value("bakery","shop",shop)
		assert(data.save(g.savefile)==OK)
		for load_index in 2:
			reload_progress()
			assert(g.levels[2]==[0,1,2,2,3,4][old_level])
			assert(g.levels[4]==mini(old_level,1) and g.auto_label()==(old_level>0))
			assert(g.money==1 and g.gold_remainder==9 and g.supply.record.income==1)
			g.save()
	g.reset_game()
	print("MIGRATION PASS: all old slicers, merged labeler and one-time gold conversion")

func achievement_rules_test():
	g.medals=g.Achievements.new()
	g.reset_game()
	var a=g.medals
	var s=g.supply
	s.retail_orders=1
	s.shipped=100
	s.batches=1
	s.level=4
	s.status=g.Supply.SIGNED
	a.delivered(g)
	assert(a.earned.size()==5 and not a.count(6))
	s.status=g.Supply.ARCHIVED
	for i in 50:a.delivered(g)
	g.clear_loaf()
	g.ticket=g.new_ticket(false,1)
	g.ticket.item=0
	g.ticket.available=4
	g.wait_for_item()
	g.choose(0)
	for i in 10:
		g.state=g.CUT
		assert(g.ticket.changes==i and not a.earned.has(26))
		g.choose((i+1)%2)
	assert(a.earned.has(26))
	g.clear_loaf()
	g.state=g.CUT
	g.type_id=0
	g.levels[2]=g.RACK_LEVEL
	g.tool=g.KATANA
	a.sliced(g,true)
	a.machine_used=true
	a.sliced(g,false)
	assert(a.count(8)==0 and a.count(11)==1)
	a.machine_used=false
	for i in 10:a.sliced(g,true)
	g.tool=g.CHAINSAW
	for i in 20:a.sliced(g,false)
	g.type_id=5
	a.sliced(g,false)
	g.type_id=g.BAUM
	g.tool=1
	a.sliced(g,false)
	g.type_id=g.STOLLEN
	g.board_id=g.CHRISTMAS
	a.sliced(g,false)
	g.owned_boards.fill(true)
	g.owned_tools.fill(true)
	g.money=0
	a.bought(g)
	g.found.fill(1)
	g.ticket.marks=[true,true,true,true]
	s.perfect_chain=20
	a.packed(g,false)
	a.packed(g,true)
	assert(a.count(23)==0)
	g.ticket.mirrored=true
	for i in 30:a.packed(g,false)
	g.jars.collect(1,20*g.jars.CAPACITY)
	g.collect_gold(9999)
	assert(not a.earned.has(20))
	g.collect_gold(1)
	s.cancelled_orders=9
	g.ticket.patience=.001
	g.state=g.ORDER
	g.tick_orders(.01)
	for id in range(1,27):assert(a.earned.has(id),"Missing medal %d"%id)
	g.open_menu(g.PUB)
	g.pub.liquid=g.pub.MARK
	g.pub.foam=0.
	g.pub.finish()
	g.pub_drinks=19
	g.drink_finished()
	assert(a.earned.size()==28 and not a.earned.has(29))
	s.jobs=[{"id":777}]
	g.drink_finished()
	s.jobs=[]
	assert(a.earned.size()==30 and a.pending.back()==30)
	g.open_menu(0)
	g.medals=g.Achievements.new()
	g.reset_game()
	print("MEDAL RULES PASS: all 30, interrupted streaks and completion")

func album_test():
	g.reset_game()
	g.medals=g.Achievements.new()
	var a=g.medals
	assert(a.BOOK.size()==31 and a.BOOK[9][0]==20)
	var secrets=[]
	for i in range(1,31):
		if a.hidden(i):secrets.append(i)
	assert(secrets==[11,14,15,21,24,25,26,29])
	var profile=g.savefile+".album"
	if full:a.load_profile(profile)
	g.open_menu(2)
	await shot("album-shop")
	if full:g.open_menu(g.ALBUM)
	else:click(Vector2(921,145))
	assert(g.menu==g.ALBUM)
	await shot("album-new")
	if full:g.ui.album_id=14
	else:click(Vector2(414,527))
	hover_at(Vector2(240,450))
	await shot("album-secret")
	assert(g.ui.album_id==14)
	g.open_menu(0)

	# Real blade, real cut path. Choosing a tool or cutting stationery does not count.
	g.money=500
	g.get_gear(1,g.CHAINSAW)
	assert(a.earned.has(25))
	g.clear_loaf()
	g.begin(5,false)
	while g.state==g.CUT:g.step_cut()
	assert(a.earned.has(15) and a.earned.has(13) and not a.count(9))
	for i in 19:
		g.clear_loaf()
		g.begin(1,false)
		while g.state==g.CUT:g.step_cut()
		await get_tree().process_frame
	assert(not a.earned.has(9) and a.count(9)==19)
	if full:
		reload_progress()
		assert(g.medals.count(9)==19 and not g.medals.earned.has(9))
	g.open_menu(g.ALBUM)
	g.ui.album_id=9
	await shot("album-19")
	g.open_menu(0)
	g.clear_loaf()
	g.begin(0,false)
	while g.state==g.CUT:g.step_cut()
	assert(a.earned.has(9) and a.count(9)==20)
	run(.25)
	await shot("album-unlock")
	g.reset_game()
	assert(a.earned.has(9) and a.count(21)==0 and a.pending.is_empty())
	if full:
		var reopened=g.Achievements.new()
		reopened.load_profile(profile)
		assert(reopened.earned.has(9) and not reopened.earned.has(30))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile))
		a.path=""
	for id in [1,2,3,7,10,12,16,18,19,22,23,24,27,28]:a.award(id)
	a.track(6,23)
	g.open_menu(g.ALBUM)
	g.ui.album_id=6
	await shot("album-partial")
	for id in range(1,29):a.award(id)
	assert(a.earned.size()==28 and not a.earned.has(30))
	a.award(29)
	assert(a.earned.size()==30 and a.pending.back()==30)
	g.ui.album_id=30
	await shot("album-all")
	g.set_language(not g.german)
	await shot("album-alt")
	g.set_language(not g.german)
	g.open_menu(0)
	g.medals=g.Achievements.new()
	g.reset_game()
	print("ALBUM PASS: 30 medals, 8 secrets, 19/20 chainsaw boundary, profile, reset and completion")

func start(scene):
	g=scene
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="):out=arg.substr(4)
	full="--verify" in OS.get_cmdline_user_args()
	await get_tree().process_frame
	if "--home" in OS.get_cmdline_user_args():
		await home_test()
		get_tree().quit()
		return
	if "--album" in OS.get_cmdline_user_args():
		await album_test()
		achievement_rules_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	unit_test()
	if "--cutters" in OS.get_cmdline_user_args():
		await special_tool_test()
		await drain_test_audio()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--christmas" in OS.get_cmdline_user_args():
		await christmas_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--gold" in OS.get_cmdline_user_args():
		await gold_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--mirror" in OS.get_cmdline_user_args():
		await mirror_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--rack" in OS.get_cmdline_user_args():
		await rack_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--twin" in OS.get_cmdline_user_args():
		await twin_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--bags" in OS.get_cmdline_user_args():
		await bag_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--cakes" in OS.get_cmdline_user_args():
		await pastry_test()
		await label_machine_test()
		get_tree().quit()
		return
	if "--reels" in OS.get_cmdline_user_args():
		await reel_test()
		await label_machine_test()
		get_tree().quit()
		return
	if "--brush" in OS.get_cmdline_user_args():
		await jar_test()
		await brush_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--tap" in OS.get_cmdline_user_args():
		await taproom_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	if "--supply" in OS.get_cmdline_user_args():
		await supply_scene_test()
		if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
		get_tree().quit()
		return
	assert(g.sfx.fx.size()==48)
	for sound in g.sfx.fx.values():assert(sound.get_length()>0.09)
	# Exercise the real players through this test instance's silent mixer.
	AudioServer.set_bus_mute(0,true)
	g.sfx.muted=false
	g.get_gear(2,1)
	g.get_gear(1,1)
	assert(g.board_id==0 and g.tool==0 and g.money==0)
	g.notes=[]
	g.open_menu(1)
	run(0.1)
	assert(g.sfx.idx==0)
	g.open_menu(0)
	run(0.10)
	assert(g.sfx.idx==1 and g.sfx.voices[1].stream==g.sfx.fx["receipt"])
	run(0.51)
	assert(g.sfx.idx==1)
	assert(g.ticket.number==1 and g.state==g.ORDER and not g.group)
	await shot("order")
	run(0.76)
	assert(g.state==g.ENTER and g.group.position.y>1.0)
	assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["fall"])
	await shot("fall")
	run(0.85)
	assert(g.state==g.CUT and g.type_id==0 and g.ticket.labels==[0])
	assert(g.sfx.idx==3 and g.sfx.voices[3].stream==g.sfx.fx["land0"])
	await shot("start")
	mouse(Vector2(640,450),true)
	for i in 25:drag(Vector2(2,89))
	mouse(Vector2(640,450),false)
	assert(g.progress>0.02 and g.progress<0.20 and g.cutn==0)
	assert(g.sfx.idx==4)
	var last_pitch=0.0
	for i in 12:
		if i==2:run(3.0)
		if full and i==5:reload_progress()
		cut()
		var voice=g.sfx.voices[g.sfx.idx]
		assert(voice.stream==g.sfx.fx["reward"])
		if i<6:assert(voice.pitch_scale>last_pitch)
		else:assert(is_equal_approx(voice.pitch_scale,2.0))
		last_pitch=voice.pitch_scale
		# Let the audio mixer release each simulated stroke before the next one.
		if full:await get_tree().process_frame
		if i==3:await shot("four")
	assert(g.money==0 and g.ticket.payout==0)
	if full:g.sfx.muted=true # fast-forward the remaining hundreds of simulated strokes
	cut_all()
	g.prepare_bag()
	g.pull(250)
	if full:
		g.save()
		reload_progress()
		assert(g.state==g.BAG and abs(g.drawn-250.0/480.0)<0.001)
	g.pull(280)
	run(0.75)
	assert(g.state==g.LABEL and g.money==0)
	await shot("first-tag")
	assert(g.dispenser.stock==[0] and not g.dispenser.driven)
	mouse(g.dispenser.source(0),true)
	run(.1)
	assert(g.peeling and g.picked_tag==0 and g.dispenser.feeds[0]>0)
	assert(absf(g.dispenser.reels[0].rotation.x)>.1)
	mouse(Vector2(4,4),false)
	assert(g.orders==0 and g.state==g.LABEL and g.money==0)
	g.sfx.muted=false
	mouse(label_at(0),true)
	var first_voice=g.sfx.idx
	mouse(g.tag_center(),false)
	assert(g.ticket.marks==[true,true,true,true] and g.orders==1)
	g.drop_tag(g.tag_center())
	assert(g.money==50 and g.ticket.payout==50 and g.orders==1)
	for i in 4:
		run(0.10)
		assert(g.sfx.idx==(first_voice+i+1)%g.sfx.voices.size())
		assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["check"])
		if i==1:
			await shot("tally")
			g.open_menu(1)
			run(0.4)
			assert(g.sfx.idx==(first_voice+2)%g.sfx.voices.size())
			g.open_menu(0)
	run(0.55)
	assert(g.sfx.idx==(first_voice+5)%g.sfx.voices.size())
	assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["perfect"])
	await shot("perfect")
	if full:
		var balance=g.money
		reload_progress()
		assert(g.state==g.ORDER and g.orders==1 and g.money==balance)
		assert(g.receipts.total==1 and not g.receipts.pending)
	else:
		run(.58)
		assert(g.state==g.MOVE and g.ticket.number==1)
		assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["tear"])
		await shot("tear")
		run(0.19)
		await shot("falling-slip")
		run(0.305)
		assert(g.state==g.MOVE and g.ticket.number==1)
		assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["clip"])
		await shot("empty-slot")
		run(0.15)
		assert(g.state==g.ORDER and g.ticket.number==2)
		assert(g.sfx.idx==(first_voice+8)%g.sfx.voices.size())
		await shot("next-ticket")
	g.sfx.muted=false
	run(0.10)
	assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["receipt"])
	g.get_gear(1,1)
	assert(g.money==50 and g.tool==0 and not g.owned_tools[1])
	g.notes=[]
	for index in range(2,6):
		run(2.3)
		assert(g.ticket.number==index and g.ticket.labels==[0] and g.state==g.CUT)
		var initial=g.money
		width_to(g.ticket.width)
		if index==2:
			cut()
			assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["reward"])
			assert(is_equal_approx(g.sfx.voices[g.sfx.idx].pitch_scale,1.0))
			if full:g.sfx.muted=true
			g.change_width(-1)
			cut()
			g.change_width(1)
			if full:
				g.save()
				reload_progress()
				assert(g.pieces[1].b-g.pieces[1].a==13 and g.cutn==2)
		cut_all()
		assert(g.money==initial)
		g.prepare_bag()
		g.pull(510)
		run(0.65)
		if index==2:g.sfx.muted=false
		mouse(label_at(0),true)
		mouse(g.tag_center(),false)
		assert(g.ticket.marks==[true,index!=2,true,true])
		assert(g.money==initial+(28 if index==2 else 50))
		if index==4:
			g.open_menu(2)
			await shot("early")
			g.open_menu(g.GEAR)
			await shot("first-saw")
			g.open_menu(0)
			g.get_gear(1,1)
			assert(g.tool==1 and g.levels[0]==0 and g.money==28)
		if index==2:
			run(0.2)
			assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["miss"])
			run(0.8)
			assert(g.sfx.voices[g.sfx.idx].stream==g.sfx.fx["stamp"])
			await shot("uneven")
			if full:g.sfx.muted=true
		else:run(1.0)
		run(1.35)
		if index<5:
			assert(g.state==g.ORDER and g.ticket.number==index+1 and not g.waiting)
		else:
			assert(g.state==g.IDLE and g.inbox.counter_in>0.)
			next_counter()
		await get_tree().process_frame
	assert(g.orders==5 and g.state==g.ORDER and g.ticket.item==1)
	if full:reload_progress()
	run(1.2)
	assert(not g.group and g.ticket.labels.size()==2 and g.drawer_amount==1)
	assert(g.dispenser.stock==[0,1])
	await shot("two")
	if not full:
		click(Vector2(720,707))
		run(0.3)
		await shot("closed")
		assert(not g.drawer_open)
		click(Vector2(720,866))
		run(0.33)
		await shot("drawer")
		click(g.ui.tray_rect(0,2).get_center())
	else:g.choose(0)
	assert(g.state==g.ENTER and g.type_id==0)
	run(0.36)
	await shot("drop")
	run(0.9)
	width_to(g.ticket.width)
	cut_all()
	g.prepare_bag()
	g.pull(500)
	run(0.67)
	if full:
		var opts=g.ticket.labels.duplicate()
		reload_progress()
		assert(g.ticket.labels==opts and g.state==g.LABEL)
	await shot("labels2")
	mouse(label_at(1),true)
	mouse(g.tag_center(),false)
	assert(g.ticket.marks==[false,true,true,true])
	run(0.9)
	await shot("wrong-bread")
	run(3.7)
	g.money+=g.price(2) # Isolated fixture for automation checks.
	g.buy(2)
	assert(g.motor and not g.machine_running and g.price(2)==500)
	for index in range(7,15):
		next_counter(.75)
		assert(g.ticket.number==index)
		if g.ticket.item<4:
			assert(g.state==g.ORDER)
			if index==13:
				await shot("all")
				g.open_menu(3)
				await shot("catalog")
				g.open_menu(0)
			if not full:
				await shot("tray%d"%index)
				click(g.ui.tray_rect(g.ticket.item,g.ticket.bread_count()).get_center())
			else:g.choose(g.ticket.item)
		else:
			assert(index>=11)
			await shot("odd-fall")
		run(1.3)
		assert(g.state==g.CUT and g.cutn==0)
		assert(g.type_id==g.ticket.item)
		if index<=10:assert(g.type_id<4)
		if index==11:
			assert(g.type_id>=4)
			await shot("odd")
		width_to(g.ticket.width)
		if not full and index==13:
			await shot("before-swap")
			click(Vector2(720,866))
			run(0.35)
			await shot("swap")
			assert(g.drawer_open)
			click(g.ui.tray_rect(0,4).get_center())
			run(1.0)
			assert(g.type_id==0 and not g.auto_cut())
			await shot("reselect")
			click(Vector2(720,866))
			run(0.35)
			await shot("reopened")
			click(g.ui.tray_rect(g.ticket.item,4).get_center())
			run(1.0)
			await shot("motor")
			click(Vector2(275,778))
		else:g.start_motor()
		assert(g.auto_cut())
		var balance=g.money
		if index==7:
			g.sfx.muted=false
			last_pitch=0.0
			for i in 8:
				for frame in 90:
					g.advance(1.0/60)
					if g.cutn>i:break
				var note=g.sfx.voices[g.sfx.idx]
				assert(g.cutn==i+1 and note.stream==g.sfx.fx["reward"])
				assert(note.pitch_scale>=last_pitch and note.volume_db<-10)
				last_pitch=note.pitch_scale
				if full:await get_tree().process_frame
			assert(is_equal_approx(last_pitch,2.0))
			if full:g.sfx.muted=true
		run(23.0)
		assert(g.state==g.BAG and g.money==balance)
		g.prepare_bag()
		g.pull(500)
		run(.65)
		assert(g.state==g.LABEL)
		if g.ticket.special():
			assert(g.ticket.labels==[g.ticket.item] and g.ticket.item not in g.dispenser.stock)
			for id in g.dispenser.stock:
				var p=g.dispenser.source(id)
				hover_at(p)
				assert(g.dispenser.hovered==-1 and g.ui.tag_at(p)==-1)
		else:
			for id in g.ticket.labels:
				assert(g.ui.tag_at(g.dispenser.source(id))==(-1 if g.auto_label() else id))
		if index==9:assert(g.dispenser.stock==[0,1,2])
		if index==11:assert(g.dispenser.stock==[0,1,2] and g.ticket.special())
		if index==9 or index==11:await shot("labels%d"%index)
		var choice=g.ticket.item
		if index==9:
			for id in g.ticket.labels:
				if id!=g.ticket.item:choice=id;break
		if index==13:
			g.money=maxi(g.money,g.price(4))
			g.buy(4)
			assert(g.dispenser.machine.visible and not g.dispenser.stand.visible and g.dispenser.stock==[0,1,2,3])
			g.toggle(4)
			assert(not g.dispenser.status.emission_enabled)
			g.toggle(4)
			assert(g.dispenser.status.emission_enabled)
			await shot("labeller")
		if index>=13:
			assert(g.auto_label())
			run(.54)
		else:
			mouse(label_at(choice),true)
			mouse(g.tag_center()+Vector2(74 if index==8 else 0,0),false)
		assert(g.state==g.SEAL and g.ticket.marks==[true,true,index!=9,index!=8])
		run(1)
		if index in [8,9,11]:await shot("result%d"%index)
		run(3.7)
		await get_tree().process_frame
	next_counter()
	assert(g.orders==14)
	g.money=4095
	g.buy(0)
	assert(g.money==3995 and g.levels[0]==1 and g.motor)
	g.notes=[]
	g.open_menu(2)
	await shot("shop")
	if full:g.open_menu(g.STATS)
	else:click(Vector2(778,150))
	assert(g.menu==g.STATS and g.supply.completed_orders()==14)
	await shot("statistics")
	if full:
		g.get_gear(2,1)
		assert(g.motor and g.board_id==1)
		g.get_gear(1,1)
		g.get_gear(2,2)
	else:
		click(Vector2(633,150))
		assert(g.menu==3)
		await shot("collection")
		click(Vector2(488,150))
		assert(g.menu==g.GEAR)
		await shot("blades")
		click(Vector2(607,459))
		assert(g.tool==1 and not g.motor)
		await shot("equipped")
		click(Vector2(607,753))
		await shot("gold-equipped")
		assert(g.board_id==1)
		click(Vector2(832,753))
	assert(g.tool==1 and g.board_id==2 and g.money==2995)
	g.get_gear(2,0)
	g.get_gear(2,2)
	g.get_gear(1,0)
	g.get_gear(1,1)
	assert(g.money==2995 and g.board_id==2 and g.tool==1)
	g.open_menu(1)
	await shot("pause")
	if full:g.reward_sound=false
	else:click(Vector2(801,517))
	assert(not g.reward_sound)
	g.open_menu(0)
	g.save()
	if full:
		g.tool=0;g.board_id=0;g.reward_sound=true;g.money=0
		reload_progress()
		assert(g.board_id==2 and g.tool==1 and not g.reward_sound and g.money==2995)
		assert(g.owned_boards==[true,true,true,false] and g.owned_tools==[true,true,false,false])
	if g.ticket.needs_choice():g.choose(0)
	run(2.1)
	assert(g.state==g.CUT)
	g.sfx.muted=false
	cut()
	assert(g.sfx.voices[g.sfx.idx].stream!=g.sfx.fx["reward"])
	await shot("newboard")
	g.get_gear(2,3)
	assert(g.boards[3].visible and not g.boards[2].visible and g.cutn==1)
	await shot("christmas-equipped")
	g.get_gear(2,1)
	await shot("gold-return")
	if full:
		var old=ConfigFile.new()
		assert(old.load(g.savefile)==OK)
		# Test an equipped frame saw with and without a prior hand saw purchase.
		for had_hand_saw in [false,true]:
			var inventory=old.get_value("bakery","collection")
			inventory[0]=[true,had_hand_saw,true]
			old.set_value("bakery","collection",inventory)
			var previous=old.get_value("bakery","shop")
			previous[0]=100
			previous[6]=2
			old.set_value("bakery","shop",previous)
			old.save(g.savefile)
			reload_progress()
			var expected=650 if had_hand_saw else 500
			assert(g.tool==1 and g.owned_tools==[true,true,false,false] and g.money==expected)
			g.save()
			reload_progress()
			assert(g.tool==1 and g.money==expected)
		old.erase_section_key("bakery","collection")
		old.erase_section_key("bakery","supply")
		old.erase_section_key("bakery","dispatch")
		var shop=old.get_value("bakery","shop")
		shop[2][0]=2
		old.set_value("bakery","shop",shop)
		var work=old.get_value("bakery","work")
		work.append(7)
		shop[0]=127
		old.set_value("bakery","shop",shop)
		old.set_value("bakery","work",work)
		old.save(g.savefile)
		reload_progress()
		assert(g.money==60 and g.owned_tools==[true,true,false,false] and g.tool==1 and g.levels[0]==0 and g.board_id==0)
	g.reset_game()
	assert(g.owned_tools==[true,false,false,false] and g.owned_boards==[true,false,false,false] and g.board_id==0)
	g.get_gear(1,1)
	assert(g.money==0 and g.tool==0)
	g.money=550
	g.get_gear(1,2)
	assert(g.money==550 and g.tool==0 and not g.owned_tools[1])
	g.get_gear(1,1)
	assert(g.money==400 and g.tool==1 and g.owned_tools[1])
	assert(g.tools.size()==4 and g.ui.blades.size()==4 and g.CUT_POWER[1]==1.90)
	run(2.)
	g.saw(11.2)
	var hand_depth=g.progress
	g.progress=0.
	g.drag_z=0.
	g.get_gear(1,0)
	g.saw(11.2)
	assert(g.progress>0 and is_equal_approx(hand_depth,g.progress*1.90))
	print("HAND SAW PASS: four tools, price, depth and equipment")
	g.reset_game()
	g.sfx.muted=true
	var before_print=g.sfx.idx
	run(0.55)
	assert(g.sfx.idx==before_print)
	g.money=1299
	g.buy(2)
	g.buy(2)
	assert(g.levels[2]==1 and g.money==499)
	g.money+=1
	g.buy(2)
	assert(g.levels[2]==2 and g.money==0 and g.price(2)==1200)
	g.reset_game()
	if full:equipment_migration_test()
	await bag_test()
	await check_seeds()
	await arrivals_test()
	await reel_test()
	await slicer_test()
	await twin_test()
	await rack_test()
	await special_tool_test()
	await mirror_test()
	await label_machine_test()
	await pastry_test()
	await jar_test()
	await brush_test()
	await gold_test()
	await christmas_test()
	await taproom_test()
	await supply_scene_test()
	print("RECEIPT PASS: marks on beat, pause, perfect and partial stamps, next slip")
	print("AUDIO PASS: new tickets, mute, 12 manual and 8 motor pitches, gap, reload, next order")
	print("EURO PASS: first perfect 50 cents, no slice money, retries, one payout, balance, upgrades")
	print("WORKSHOP PASS: 48 sounds, drop timing, rewards, gear, upgrades, ownership, reset")
	assert(g.state==g.ORDER and g.ticket.number==1 and g.money==0 and not g.motor)
	if full:DirAccess.remove_absolute(ProjectSettings.globalize_path(g.savefile))
	print("ORDER PASS: 14 packs, drops, receipts, save, automation, reset")
	await drain_test_audio()
	get_tree().quit()

func drain_test_audio():
	await get_tree().create_timer(0.65).timeout
	for voice in g.sfx.voices:
		voice.stop()
		voice.stream=null
	await get_tree().create_timer(0.15).timeout
