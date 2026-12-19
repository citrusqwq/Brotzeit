extends RefCounted

# Prices, payments and savings are integer euro cents.
const BASE_CENTS=[50,60,70,80,100,120,110]
const PACK_PERCENT=30
const UNLOCK=[0,5,8,12]
const FIRST_ODD=10
const FIRST_WIDTHS=[12,14,10,16,11]
var number=0
var qty=1
var rejected=false
var letter=false
var item=-1
var width=12
var labels=[]
var marks=[]
var caption=""
var payout=0

func bread_count():
	var count=0
	for needed in UNLOCK:
		if number>needed:count+=1
	return count

func needs_choice():
	return item<4 and bread_count()>1

func issue(done,odd,found,rng,quantity=1):
	number=done+1
	rejected=false
	letter=false
	qty=quantity
	marks=[]
	caption=""
	payout=0
	var count=bread_count()
	if done>=FIRST_ODD and done>=odd and qty==1:
		var unseen=[]
		for i in 3:
			if not found[i]:unseen.append(i+4)
		item=unseen.pick_random() if unseen.size() else rng.randi_range(4,6)
	elif done in UNLOCK:
		item=UNLOCK.find(done)
	else:
		var choices=range(count)
		if count>2:choices.erase(item)
		item=choices.pick_random()
	if done<FIRST_WIDTHS.size():width=FIRST_WIDTHS[done]
	else:
		var sizes=range(8,19)
		sizes.erase(width)
		width=sizes.pick_random()
	# The right answer is always present, even on a one-off novelty order.
	var others=range(count)
	others.erase(item)
	others.shuffle()
	labels=[item]
	labels.append_array(others.slice(0,2))
	labels.shuffle()

static func full_price(id,pack_level):
	return roundi(BASE_CENTS[id]*(100+PACK_PERCENT*pack_level)/100.0)

func retry():
	marks=[]
	rejected=false
	payout=0
	caption=""

func grade(actual,cut_widths,tag,centered,machine,pack_level):
	var exact=not cut_widths.is_empty()
	for mm in cut_widths:
		if mm!=width:exact=false
	marks=[actual==item,exact,tag==item,centered]
	rejected=qty>1 and not (marks[0] and marks[1] and marks[2])
	if rejected:
		caption="重做样袋"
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
