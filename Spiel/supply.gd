extends RefCounted

# A receipt is a sample. Only closed shipments count toward the next contract.
const BULK=100
const INVITATION=500
const LARGE=1000
const LANES=[1,2,4,8]
const COST=[1200,3800,8900]
const SECONDS_PER_BAG=0.60
enum { NOT_STARTED, RUNNING, SIGNED, ARCHIVED }

var shipped=0
var jobs=[]
var level=0
var credit=0.0
var batches=0
var status=NOT_STARTED
var last={}
var contract={}
var bulk_intro=false
var started=false

func rate():
	return LANES[level]/SECONDS_PER_BAG

func price():
	return COST[level] if level<COST.size() else -1

func active():
	return jobs.front() if jobs.size() else {}

func reserved():
	var count=shipped
	for job in jobs:count+=job.qty
	return count

func made():
	var count=shipped
	for job in jobs:count+=job.done
	return count

func order_size(rng):
	if shipped<BULK or status==RUNNING or status==SIGNED:return 1
	if status==ARCHIVED:return [20,50,100][rng.randi_range(0,2)]
	if shipped>=INVITATION and jobs.is_empty():return LARGE
	# Keep taking individual orders while the last pallets are being finished.
	if reserved()>=INVITATION:return 1
	var options=[5,10]
	if shipped>=150:options=[10,20]
	if shipped>=250:options=[20,50]
	if shipped>=400:options=[50,100]
	var qty=5 if not bulk_intro else options[rng.randi_range(0,1)]
	return mini(qty,INVITATION-reserved())

func accept(t):
	if t.qty==1:
		shipped+=1
		return t.payout
	# Freeze product, size and agreed price. Upgrades cannot reprice a queued lot.
	var job={"id":t.number,"item":t.item,"width":t.width,"qty":t.qty,"done":1,
		"unit":t.payout,"quality":t.marks.count(true)}
	jobs.append(job)
	if t.qty==LARGE:
		status=RUNNING
		contract=job
	return 0

func advance(seconds):
	var closed=[]
	if jobs.is_empty():return closed
	credit+=maxf(0.0,seconds)*rate()
	while credit>=1.0 and jobs.size():
		var job=jobs[0]
		var n=mini(floori(credit),job.qty-job.done)
		job.done+=n
		credit-=n
		if job.done<job.qty:break
		jobs.pop_front()
		shipped+=job.qty
		batches+=1
		closed.append(job)
		last=job
		if job.qty==LARGE:
			status=SIGNED
			contract=job
	if jobs.is_empty():credit=0.0
	return closed

func store():
	return {"shipped":shipped,"jobs":jobs,"level":level,"credit":credit,"batches":batches,
		"status":status,"last":last,"contract":contract,"bulk_intro":bulk_intro,"started":started}

func restore(data,old_count):
	shipped=data.get("shipped",old_count)
	jobs=data.get("jobs",[])
	level=data.get("level",0)
	credit=data.get("credit",0.0)
	batches=data.get("batches",0)
	status=data.get("status",NOT_STARTED)
	last=data.get("last",{})
	contract=data.get("contract",{})
	if status==RUNNING:contract=active()
	bulk_intro=data.get("bulk_intro",false)
	started=data.get("started",old_count>0)
