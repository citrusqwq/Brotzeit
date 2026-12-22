extends RefCounted

# Prices, payments and savings are integer euro cents.
const BASE_CENTS=[50,60,70,80,100,120,110,135,145,145,115,105]
const PACK_PERCENT=20
const UNLOCK=[0,5,8,12]
const FIRST_ODD=10
const FESTIVE=[7,8]
const FIRST_WIDTHS=[12,14,10,16,11]
var number=0
var patience=-1.0
var available=0
var qty=1
var wholesale=false
var lines=[]
var row=0
var value=0
var gross=0
var weight=100
# Marginal share of full price in each quantity band. All recipes on the
# same order get the same blended rate, regardless of sampling sequence.
const BANDS=[[10,100],[25,80],[60,50],[120,30],[200,15],[500,7],[1000,4]]
var rejected=false
var letter=false
var item=-1
var width=12
# Keep the old save fields readable, but never restore a random subset of rolls.
var labels:
	get:return [item] if special() else range(bread_count())
var marks=[]
var caption=""
var payout=0
var mirrored=false
var changes=0

static func odd_count():return BASE_CENTS.size()-UNLOCK.size()

static func discoveries(saved=[]):
	var counts=[]
	for i in odd_count():counts.append(saved[i] if i<saved.size() else 0)
	return counts

func bread_count():
	if available:return available
	var count=0
	for needed in UNLOCK:
		if number>needed:count+=1
	return count

func needs_choice():
	return item>=0 and item<4 and bread_count()>1

func issue(done,odd,found,rng,quantity=1,delivery=false,mixed=false,christmas=false):
	mirrored=false
	changes=0
	number=done+1
	available=0
	rejected=false
	letter=false
	qty=quantity
	wholesale=delivery
	value=0
	gross=0
	weight=volume_weight(qty) if wholesale else qty*100
	row=0
	marks=[]
	caption=""
	payout=0
	var count=bread_count()
	if done>=FIRST_ODD and done>=odd and not wholesale and qty==1:
		var unseen=[]
		for i in odd_count():
			if not found[i]:unseen.append(i+UNLOCK.size())
		var pool=unseen if unseen.size() else range(UNLOCK.size(),BASE_CENTS.size())
		if christmas:
			for cake in FESTIVE:
				if cake in pool:pool.append_array([cake,cake])
		item=pool[rng.randi_range(0,pool.size()-1)]
	elif done in UNLOCK:
		item=UNLOCK.find(done)
	else:
		var choices=range(count)
		if count>2:choices.erase(item)
		item=choices[rng.randi_range(0,choices.size()-1)]
	if done<FIRST_WIDTHS.size():width=FIRST_WIDTHS[done]
	else:
		var sizes=range(8,19)
		sizes.erase(width)
		width=sizes[rng.randi_range(0,sizes.size()-1)]
	var first=quantity
	if mixed and quantity>1 and count>1:
		first=rng.randi_range(1,quantity-1) if quantity<=3 else rng.randi_range(2,quantity-2)
	var trio=mixed and quantity==3 and count>=3 and rng.randf()<.45
	if trio:first=1
	lines=[entry(item,width,first)]
	if first<quantity:
		var choices=range(count)
		choices.erase(item)
		var other=choices.pop_at(rng.randi_range(0,choices.size()-1))
		lines.append(entry(other,rng.randi_range(8,18),1 if trio else quantity-first))
		if trio:
			var third=choices[rng.randi_range(0,choices.size()-1)]
			lines.append(entry(third,rng.randi_range(8,18),1))

static func volume_weight(quantity):
	var units=0
	var lower=0
	for band in BANDS:
		units+=(mini(quantity,band[0])-lower)*band[1]
		if quantity<=band[0]:return units
		lower=band[0]
	return units+(quantity-lower)*BANDS.back()[1]

func net(cents):
	return roundi(cents*weight/(qty*100.0))

func add_bags(count):
	# Round only the running order total, never each individual factory bag.
	gross+=payout*count
	value=net(gross)

func entry(id,mm,amount):
	return {"item":id,"width":mm,"qty":amount,"done":0,"auto":false}

func special():
	return item>=UNLOCK.size()

func packed():
	var total=0
	for part in lines:total+=part.done
	return total

func complete():
	for part in lines:
		if not part.auto and part.done<part.qty:return false
	return true

func prepare_next():
	retry()
	if lines[row].auto or lines[row].done==lines[row].qty:row+=1
	item=lines[row].item
	width=lines[row].width

# A started bag and any partially fulfilled receipt stay on the bench.
func expired(dt):
	if patience<0 or letter or packed()>0:return false
	patience=maxf(0,patience-dt)
	return patience==0

func store():
	return {"number":number,"patience":patience,"available":available,"qty":qty,"wholesale":wholesale,"lines":lines,"row":row,"value":value,"gross":gross,"weight":weight,
		"labels":labels,"rejected":rejected,"letter":letter,"changes":changes}

func restore(data):
	number=data.number
	if not number:return
	patience=data.get("patience",-1.0)
	available=data.get("available",0)
	qty=data.qty
	wholesale=data.wholesale
	lines=data.lines
	row=data.row
	value=data.value
	# Honour prices on receipts already issued before volume pricing.
	gross=data.get("gross",value)
	weight=data.get("weight",qty*100)
	item=lines[row].item
	width=lines[row].width
	rejected=data.rejected
	letter=data.letter
	changes=data.get("changes",0)

static func full_price(id,pack_level):
	return roundi(BASE_CENTS[id]*(100+PACK_PERCENT*pack_level)/100.0)

func retry():
	mirrored=false
	changes=0
	marks=[]
	rejected=false
	payout=0
	caption=""

func grade(actual,cut_widths,tag,centered,machine,pack_level):
	var exact=not cut_widths.is_empty()
	for mm in cut_widths:
		if mm!=width:exact=false
	marks=[actual==item,exact,tag==item,centered]
	rejected=wholesale and not (marks[0] and marks[1] and marks[2])
	if rejected:
		caption="退回这袋"
		payout=0
		return 0
	var points=marks.count(true)
	if points==4:caption=["刀工开挂","分毫不差","德国尺子精","稳如砧板"][number%4]
	elif points<=1:caption="全靠想象"
	elif points==2:caption="对了一半"
	elif not marks[0]:caption="面包走错棚"
	elif not marks[1]:caption="尺子放假了"
	elif not marks[2]:caption="冒名顶替"
	else:caption="标签喝多了"
	var percent=0
	if marks[0]:percent+=30
	if exact:percent+=30
	if marks[2]:percent+=15
	if centered:percent+=5 if machine else 10
	if points==4:percent+=15
	# An incorrect substitute never gets a more expensive bread's premium.
	var base=full_price(item if marks[0] else 0,pack_level)
	payout=roundi(base*percent/100.0)
	return payout
