extends RefCounted

const Ticket=preload("res://ticket.gd")
const CAPACITY=3
const COSTS=[450,1400,3200]
const SPEED=[1.0,1.35,1.85,2.5]
const RATE_TEXT=["约 32 秒","约 24 秒","约 17 秒","约 13 秒"]

var pending=[]
var level=0
var counter_in=0.0
var freight_in=0.0

func cost():
	return COSTS[level] if level<COSTS.size() else -1

func upgrade():
	var before=SPEED[level]
	level+=1
	counter_in*=before/SPEED[level]
	freight_in*=before/SPEED[level]

func defer_counter(rng):
	counter_in=rng.randf_range(26,38)/SPEED[level]

func defer_freight(rng):
	freight_in=rng.randf_range(62,86)/SPEED[level]

func next_in(supply):
	var eta=counter_in
	if supply.bulk_intro and supply.batches and supply.status in [supply.NOT_STARTED,supply.ARCHIVED] and supply.jobs.size()<3 and not (supply.status==supply.NOT_STARTED and supply.reserved()>=supply.INVITATION):
		eta=minf(eta,freight_in)
	return ceili(eta)

func tick(dt):
	counter_in=maxf(0.0,counter_in-dt)
	freight_in=maxf(0.0,freight_in-dt)
	var gone=[]
	for i in range(pending.size()-1,-1,-1):
		if pending[i].expired(dt):gone.append(pending.pop_at(i))
	return gone

func store():
	var slips=[]
	for t in pending:slips.append(t.store())
	return {"level":level,"counter":counter_in,"freight":freight_in,"queue":slips}

func restore(data):
	level=data.get("level",0)
	counter_in=data.get("counter",24.0)
	freight_in=data.get("freight",60.0)
	pending.clear()
	# Previous versions had a single waiting receipt.
	var slips=data.get("queue",[data] if data.has("number") else [])
	for receipt in slips:
		var t=Ticket.new()
		t.restore(receipt)
		pending.append(t)
