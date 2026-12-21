extends RefCounted

const Ticket=preload("res://ticket.gd")
const CAPACITY=3
const COSTS=[450,1400,3200]
const OPENING=5
const COUNTER=[Vector2(14,22),Vector2(11,17),Vector2(8,12),Vector2(5,9)]
const FREIGHT=[Vector2(48,64),Vector2(36,48),Vector2(26,36),Vector2(19,25)]

var pending=[]
var level=0
var counter_in=0.0
var freight_in=0.0

func cost():
	return COSTS[level] if level<COSTS.size() else -1

static func mean_time(window):
	return (window.x+window.y)*.5

func upgrade():
	if cost()<0:return
	level+=1
	counter_in=minf(COUNTER[level].y,counter_in*mean_time(COUNTER[level])/mean_time(COUNTER[level-1]))
	freight_in=minf(FREIGHT[level].y,freight_in*mean_time(FREIGHT[level])/mean_time(FREIGHT[level-1]))

func defer_counter(rng):
	counter_in=rng.randf_range(COUNTER[level].x,COUNTER[level].y)

func defer_freight(rng):
	freight_in=rng.randf_range(FREIGHT[level].x,FREIGHT[level].y)

func next_in(supply):
	var eta=counter_in
	if supply.bulk_intro and supply.can_receive_freight():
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
	counter_in=minf(data.get("counter",mean_time(COUNTER[level])),COUNTER[level].y)
	freight_in=minf(data.get("freight",mean_time(FREIGHT[level])),FREIGHT[level].y)
	pending.clear()
	# Previous versions had a single waiting receipt.
	var slips=data.get("queue",[data] if data.has("number") else [])
	for receipt in slips:
		var t=Ticket.new()
		t.restore(receipt)
		pending.append(t)
