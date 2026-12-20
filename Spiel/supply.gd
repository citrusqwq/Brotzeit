extends RefCounted

# A receipt can contain two different recipes. Retail never goes on the belt.
const RETAIL_GOAL=50
const FREIGHT_GOAL=30
# One entry per installed line level, starting with manual packing.
const LOTS=[[5,6,8,10],[12,15,18,20],[25,30,35],[40,50,60],[70,80,90,100]]
const LARGE=1000
const LANES=[0,1,2,4,8]
const COST=[3500,6500,12500,24000]
enum { NOT_STARTED, RUNNING, SIGNED, ARCHIVED }

var retail_orders=0
var shipped=0
var freight=0
var jobs=[]
var level=0
var automatic=false
var credit=0.0
var batches=0
var status=NOT_STARTED
var last={}
var contract={}
var bulk_intro=false
var started=false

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
	return status==NOT_STARTED and bulk_intro and level==COST.size() and batches>=FREIGHT_GOAL and jobs.is_empty()

func can_receive_freight():
	if not bulk_intro or status in [RUNNING,SIGNED] or jobs.size()>=3:return false
	# Stop filling the queue when its deliveries will complete the final goal.
	return status==ARCHIVED or level<COST.size() or batches+jobs.size()<FREIGHT_GOAL

func order_size(rng):
	if first_supply_due():return 5
	if invitation_ready():return LARGE
	if not can_receive_freight():return 0
	var options=LOTS[level]
	return options[rng.randi_range(0,options.size()-1)]

func use_line(t):
	return t.wholesale and level>0 and automatic

func accept(t):
	if t.rejected or t.complete():return 0
	var part=t.lines[t.row]
	part.done+=1
	part.auto=use_line(t) and part.done<part.qty
	t.value+=t.payout*(1+part.qty-part.done if part.auto else 1)
	if not t.complete():return 0
	if not t.wholesale:
		retail_orders+=1
		shipped+=t.qty
		return t.value
	var job={"id":t.number,"qty":t.qty,"done":t.packed(),"value":t.value,
		"lines":t.lines.duplicate(true),"item":t.item,"width":t.width}
	if t.qty==LARGE:
		status=RUNNING
		contract=job
	if job.done==job.qty:
		close_job(job)
		return job.value
	set_recipe(job)
	jobs.append(job)
	return 0

func set_recipe(job):
	for part in job.lines:
		if part.done<part.qty:
			job.item=part.item
			job.width=part.width
			return part
	return {}

func close_job(job):
	shipped+=job.qty
	freight+=job.qty
	batches+=1
	last=job
	if job.qty==LARGE:
		status=SIGNED
		contract=job

func advance(seconds,loading_id=-1):
	var closed=[]
	if jobs.is_empty() or jobs[0].id==loading_id:return closed
	credit+=maxf(0.0,seconds)*rate()
	while credit>=1.0 and jobs.size():
		var job=jobs[0]
		if job.id==loading_id:
			credit=0.0
			break
		var part=set_recipe(job)
		var n=mini(floori(credit),part.qty-part.done)
		part.done+=n
		job.done+=n
		credit-=n
		if job.done==job.qty:
			jobs.pop_front()
			close_job(job)
			closed.append(job)
		elif part.done==part.qty:set_recipe(job)
	if jobs.is_empty():credit=0.0
	return closed

func store():
	return {"retail_orders":retail_orders,"shipped":shipped,"freight":freight,"jobs":jobs,"level":level,"automatic":automatic,
		"credit":credit,"batches":batches,"status":status,"last":last,"contract":contract,
		"bulk_intro":bulk_intro,"started":started}

func restore(data,old_count):
	shipped=data.get("shipped",old_count)
	freight=data.get("freight",0)
	jobs=data.get("jobs",[])
	level=data.get("level",0)
	automatic=data.get("automatic",level>0)
	credit=data.get("credit",0.0)
	batches=data.get("batches",0)
	# Older saves count all finished tickets, including those handed to the belt.
	retail_orders=data.get("retail_orders",maxi(0,old_count-batches-jobs.size()))
	status=data.get("status",NOT_STARTED)
	last=data.get("last",{})
	contract=data.get("contract",{})
	if status==RUNNING:contract=active()
	bulk_intro=data.get("bulk_intro",false)
	started=data.get("started",old_count>0)

func rack_info(pending):
	if status in [RUNNING,SIGNED]:
		return {"title":"总部专单","count":contract.done,"per":50,"goal":LARGE}
	if pending and pending.qty==LARGE:
		return {"title":"总部专单","count":pending.packed(),"per":50,"goal":LARGE}
	var total=freight
	for job in jobs:total+=job.done
	if pending:total+=pending.packed()
	var per=5 if total<=100 else 20
	if per==20:total-=100
	var cap=20*per
	return {"title":"门店供货","count":1+(total-1)%cap if total else 0,"per":per,"goal":cap}
