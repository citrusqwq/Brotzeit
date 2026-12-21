extends RefCounted

# A receipt can contain two different recipes. Retail never goes on the belt.
const RETAIL_GOAL=35
const FREIGHT_GOAL=30
# One entry per installed line level, starting with manual packing.
const LOTS=[[5,6,8,10],[15,18,20,25],[35,40,50,60],[80,90,100,120],[160,170,180,190,200,210,220,230,240,250,260,270,280,290,300]]
const LARGE=1000
const LANES=[0,1,2,4,8]
const COST=[3500,6500,12500,24000]
# ARCHIVED is endless mode in existing saves. Keep its numeric value.
enum { NOT_STARTED, RUNNING, SIGNED, ARCHIVED, TOAST, CREDITS }
var record={"slices":0,"income":0,"gold":0,"partial":false}

var air_cuts=0
var play_seconds=0.0
var partial_time=false
var perfect_bags=0
var perfect_chain=0
var returned_bags=0
var cancelled_orders=0
var partial_history=false
var retail_orders=0
var shipped=0
var freight=0
var jobs=[]
var ready=[]
var level=0
var automatic=false
var credit=0.0
var batches=0
var status=NOT_STARTED
var last={}
var contract={}
var bulk_intro=false
var started=false

func completed_orders():
	# Sampled orders are still open until the belt delivers the entire job.
	return retail_orders+batches

func waiting_bags(current,queue):
	# A complete ticket may still be on screen after it has moved into jobs or shipped.
	var total=0 if current.complete() else current.packed()
	for slip in queue:
		total+=slip.packed()
	for job in jobs:
		total+=job.done
	for job in ready:
		total+=job.qty
	return total

func rate():
	return LANES[level]

func price():
	return COST[level] if level<COST.size() else -1

func active():
	return jobs.front() if jobs.size() else {}

func retail_size(orders,odd,rng):
	if orders<14 or orders>=odd:return 1
	var roll=rng.randf()
	return 2 if orders==14 else (1 if roll<.60 else (2 if roll<.86 else 3))

func first_supply_due():
	return not bulk_intro and retail_orders>=RETAIL_GOAL

func invitation_ready():
	return status==NOT_STARTED and bulk_intro and level==COST.size() and batches>=FREIGHT_GOAL and jobs.is_empty() and ready.is_empty()

func can_receive_freight():
	if not bulk_intro or status not in [NOT_STARTED,ARCHIVED] or jobs.size()+ready.size()>=3:return false
	# Stop filling the queue when its deliveries will complete the final goal.
	return status==ARCHIVED or level<COST.size() or batches+jobs.size()+ready.size()<FREIGHT_GOAL

func order_size(rng):
	if first_supply_due():return 5
	if invitation_ready():return LARGE
	if not can_receive_freight():return 0
	if status==ARCHIVED:return rng.randi_range(10,90)*10
	var options=LOTS[level]
	return options[rng.randi_range(0,options.size()-1)]

func is_final_order(qty):
	return qty==LARGE and status!=ARCHIVED

func customer(qty):
	if is_final_order(qty):return "连锁总部"
	if qty>=500 and status==ARCHIVED:return "全国采购部"
	if qty>=160:return "区域采购部"
	if qty>=80:return "区域配送中心"
	if qty>=35:return "门店联合订货"
	if qty>=15:return "社区超市"
	return "街角超市"

func use_line(t):
	return t.wholesale and level>0 and automatic

func accept(t,mirror_hit=false):
	if t.complete():return 0
	if t.rejected:
		perfect_chain=0
		returned_bags+=1
		return 0
	var perfect=t.marks.count(true)==4
	var part=t.lines[t.row]
	# Only this recipe can take a copy. The belt handles whatever is left.
	t.mirrored=mirror_hit and part.qty-part.done>=2 and t.marks[0]
	var bags=2 if t.mirrored else 1
	record_quality(perfect,bags)
	part.done+=bags
	part.auto=use_line(t) and part.done<part.qty
	# Copies inherit this recipe's sample grade, just as they inherit its price.
	if part.auto:part.perfect=perfect
	t.add_bags(bags+(part.qty-part.done if part.auto else 0))
	if not t.complete():return 0
	if not t.wholesale:
		retail_orders+=1
		shipped+=t.qty
		record.income+=t.value
		return t.value
	var job={"id":t.number,"qty":t.qty,"done":t.packed(),"value":t.value,
		"lines":t.lines.duplicate(true),"item":t.item,"width":t.width}
	if is_final_order(t.qty):
		status=RUNNING
		contract=job
	if job.done==job.qty:
		ready.append(job)
		return 0
	set_recipe(job)
	jobs.append(job)
	return 0

func record_quality(perfect,n):
	if n<=0:return
	if perfect:perfect_bags+=n
	perfect_chain=mini(20,perfect_chain+n) if perfect else 0

func set_recipe(job):
	for part in job.lines:
		if part.done<part.qty:
			job.item=part.item
			job.width=part.width
			return part
	return {}

# Only an explicit warehouse pickup completes a wholesale order.
func dispatch(id):
	for i in ready.size():
		if ready[i].id==id:
			var job=ready.pop_at(i)
			close_job(job)
			return job
	return {}

func close_job(job):
	shipped+=job.qty
	record.income+=job.value
	freight+=job.qty
	batches+=1
	last=job
	if is_final_order(job.qty):
		status=SIGNED
		contract=job

func advance(seconds,loading_id=-1):
	var finished=[]
	if jobs.is_empty() or jobs[0].id==loading_id:return finished
	credit+=maxf(0.0,seconds)*rate()
	while credit>=1.0 and jobs.size():
		var job=jobs[0]
		if job.id==loading_id:
			credit=0.0
			break
		var part=set_recipe(job)
		var n=mini(floori(credit),part.qty-part.done)
		# Each automatic bag repeats the sample's actual cuts, including its heel.
		# Older jobs predate the sample counter and used the standard 180 mm loaf.
		record.slices+=n*part.get("slices",1+floori(175./part.width))
		part.done+=n
		job.done+=n
		record_quality(part.get("perfect",false),n)
		credit-=n
		if job.done==job.qty:
			jobs.pop_front()
			ready.append(job)
			finished.append(job)
		elif part.done==part.qty:set_recipe(job)
	if jobs.is_empty():credit=0.0
	return finished

func store():
	return {"record":record,"air_cuts":air_cuts,"play_seconds":play_seconds,"partial_time":partial_time,
		"perfect_bags":perfect_bags,"perfect_chain":perfect_chain,"returned_bags":returned_bags,"cancelled_orders":cancelled_orders,
		"partial_history":partial_history,"retail_orders":retail_orders,"shipped":shipped,"freight":freight,"jobs":jobs,"ready":ready,"level":level,"automatic":automatic,
		"credit":credit,"batches":batches,"status":status,"last":last,"contract":contract,
		"bulk_intro":bulk_intro,"started":started}

func restore(data,old_count):
	record=data.get("record",{"slices":0,"income":0,"gold":0,"partial":true})
	air_cuts=data.get("air_cuts",0)
	play_seconds=data.get("play_seconds",0.0)
	partial_time=data.get("partial_time",not data.has("play_seconds"))
	perfect_bags=data.get("perfect_bags",0)
	perfect_chain=data.get("perfect_chain",0)
	returned_bags=data.get("returned_bags",0)
	cancelled_orders=data.get("cancelled_orders",0)
	partial_history=data.get("partial_history",not data.has("perfect_bags"))
	shipped=data.get("shipped",old_count)
	freight=data.get("freight",0)
	jobs=data.get("jobs",[])
	ready=data.get("ready",[])
	level=data.get("level",0)
	automatic=data.get("automatic",level>0)
	credit=data.get("credit",0.0)
	batches=data.get("batches",0)
	# Older saves count all finished tickets, including those handed to the belt.
	retail_orders=data.get("retail_orders",maxi(0,old_count-batches-jobs.size()-ready.size()))
	status=data.get("status",NOT_STARTED)
	last=data.get("last",{})
	contract=data.get("contract",{})
	if status==RUNNING:contract=ready.front() if ready.size() else active()
	bulk_intro=data.get("bulk_intro",false)
	started=data.get("started",old_count>0)

func rack_info(pending):
	if status in [RUNNING,SIGNED]:
		return {"title":"总部专单","count":contract.done,"per":50,"goal":LARGE}
	if pending and is_final_order(pending.qty):
		return {"title":"总部专单","count":pending.packed(),"per":50,"goal":LARGE}
	# Size the cases for the whole queue so the scale stays put as it fills.
	var total=0
	for job in ready:total+=job.qty
	var reserved=total
	for job in jobs:
		total+=job.done
		reserved+=job.qty
	if pending:
		total+=pending.packed()
		reserved+=pending.qty
	var per=5
	for size in [5,10,20,25,50,75,100,150]:
		per=size
		if reserved<=20*per:break
	return {"title":"门店供货","count":total,"per":per,"goal":20*per}
