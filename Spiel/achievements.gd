extends RefCounted

# IDs are permanent. Entry 0 is unused so the numbers in the album and save agree.
const PROFILE="user://achievements.cfg"
const LAST=30
const CATEGORIES=[
	["家族企业","Familienbetrieb"],["十八般武艺","Messerkunst"],["食品安全局","Lebensmittelkontrolle"],
	["面包屑经济学","Krümelwirtschaft"],["非常德国","Typisch deutsch"],["下班文化","Feierabend"],["终极成就","Meisterleistung"]]
# Goal, Chinese and German title, condition and optional secret hint.
const BOOK=[
	[],
	[1,"妈妈说要帮忙","Mama braucht Hilfe","完成第一笔订单。","Schließe deinen ersten Auftrag ab."],
	[100,"我只是来帮个忙的","Ich wollte nur kurz helfen","累计交付 100 袋面包。","Liefere 100 Beutel aus."],
	[1,"家族企业的继承人","Alles bleibt in der Familie","交付第一笔供货订单。","Liefere den ersten Filialauftrag aus."],
	[4,"这已经不是面包房了","Das ist keine Bäckerei mehr","将生产线升到满级。","Baue die Produktionslinie vollständig aus."],
	[1,"终于可以下班了","Endlich Feierabend","交付总部的千袋专单。","Liefere die 1.000 Beutel an die Zentrale."],
	[50,"你怎么还没走？","Immer noch hier?","无尽模式下再完成 50 单。","Schließe im Endlosmodus 50 weitere Aufträge ab."],
	[1,"面包忍者","Brot-Ninja","用武士刀在落地前切完一整条。","Schneide mit dem Brotkatana einen ganzen Laib im Flug."],
	[10,"面包忍者疾风传","Brot-Ninja im Sturm","连续 10 次用武士刀在落地前切完整条。","Schneide 10 Laibe in Folge mit dem Brotkatana im Flug."],
	[20,"德州电锯切面包狂","Texas-Brotsägenmassaker","用面包毁灭者切完 20 条面包。","Zersäge 20 Brote mit dem Brotvernichter."],
	[30,"质量守恒定律破产","Masse aus dem Nichts","用魔镜砧板累计复制 30 袋面包。","Verdopple mit dem Zauberbrett 30 Beutel."],
	[30,"人类最后的尊严","Die letzte Ehre des Handwerks","切片机满级后，再手动切完 30 条面包。","Schneide nach dem letzten Ausbau der Maschine 30 Brote von Hand.","机器已经什么都会了。你呢？","Die Maschine kann jetzt alles. Und du?"],
	[8,"工欲善其事","Bestens ausgerüstet","集齐全部刀具和砧板。","Sammle alle Messer, Sägen und Bretter."],
	[1,"这也能吃？","Kann man das essen?","第一次切完意外来料。","Schneide deine erste Überraschung."],
	[1,"木工专业毕业","Gesellenbrief in Holztechnik","用木工手锯切完年轮蛋糕。","Zersäge einen Baumkuchen mit der Handsäge.","它的名字里明明有一棵树。","Da steckt doch ein Baum im Namen."],
	[1,"削铅笔有这么麻烦吗？","Wo ist der Anspitzer?","用面包毁灭者切完巨型铅笔。","Zersäge einen Bleistift mit dem Brotvernichter.","文具店老板看了会沉默。","Im Schreibwarenladen herrscht betretenes Schweigen."],
	[1,"圣诞节提前到了","Schon Weihnachten?","在圣诞砧板上切完圣诞果干面包。","Schneide Christstollen auf dem Weihnachtsbrett."],
	[5,"德国食品安全局正在赶来","Die Lebensmittelkontrolle kommt","集齐全部意外来料图鉴。","Entdecke alle Überraschungen im Brotkatalog."],
	[1,"一粒都不能少","Kein Krümel geht verloren","装满第一罐面包屑。","Fülle dein erstes Krümelglas."],
	[20,"炸猪排原料供应商","Lieferant für Paniermehl","累计装满 20 罐面包屑。","Fülle 20 Krümelgläser."],
	[1000,"德意志联邦银行","Deutsche Bundesbank","仅靠扫黄金屑累计赚取 €10。","Verdiene 10 € nur durch das Fegen von Goldkrümeln."],
	[30,"卫生检查？明天再说","Geputzt wird morgen","连续切完 30 条面包，中途不使用清洁刷。","Schneide 30 Brote in Folge, ohne zu fegen.","你确定不需要打扫一下吗？","Willst du nicht langsam mal fegen?"],
	[20,"德国工业标准 DIN 0815","DIN 0815","连续完成 20 袋满分面包。","Verpacke 20 Beutel in Folge mit voller Punktzahl."],
	[10,"秩序至上","Ordnung muss sein","连续 10 次手动把标签贴在正中。","Klebe 10 Etiketten in Folge von Hand genau mittig auf."],
	[10,"德国铁路","Deutsche Bahn","累计有 10 笔订单超时取消。","Lass 10 Aufträge wegen Zeitüberschreitung verfallen.","我们对您的行程造成的不便深表歉意。","Wir bitten die Verspätung zu entschuldigen."],
	[1,"破产边缘","Auf den letzten Cent","买完设备或道具，余额刚好为零。","Gib beim Kauf von Geräten oder Werkzeugen dein letztes Geld aus.","一分钱也不要留下。","Keinen Cent übrig lassen."],
	[10,"选择困难症","Qual der Wahl","同一袋面包下第一刀前，更换品种 10 次。","Wechsle vor dem ersten Schnitt für denselben Beutel 10-mal die Brotsorte.","拿都拿出来了，又放回去了？","Gerade erst ausgesucht, schon wieder zurückgelegt?"],
	[100,"泡沫经济","Schaumschläger","接出一杯 100 分的啤酒。","Zapfe ein Bier mit 100 Punkten."],
	[20,"Oktoberfest","Oktoberfest","累计喝完 20 杯啤酒。","Trinke 20 Gläser aus."],
	[1,"打工是不可能打工的","Dafür gibt es Maschinen","生产线正在工作时，在休息室喝完一杯。","Trinke im Pausenraum ein Glas aus, während die Linie läuft.","机器发明出来是有原因的。","Man hat Maschinen aus gutem Grund erfunden."],
	[29,"德国面包文化非物质文化遗产","Immaterielles Kulturerbe der deutschen Brotkultur","解锁其余全部 29 个成就。","Schalte alle anderen 29 Erfolge frei."]]

var path=""
var earned={}
var progress={}
var pending=[]
var toast=0.
var dirty=false
var silent=false
var machine_used=false

func category(id):
	return 0 if id<=6 else 1 if id<=12 else 2 if id<=17 else 3 if id<=21 else 4 if id<=26 else 5 if id<=29 else 6

func hidden(id):
	return BOOK[id].size()>5 and not earned.has(id)

func title(id,de):
	return BOOK[id][1+int(de)]

func count(id):
	if id==LAST:return mini(LAST-1,earned.size())
	return BOOK[id][0] if earned.has(id) else progress.get(id,0)

func clear_run():
	progress.clear()
	pending.clear()
	toast=0.
	machine_used=false

func load_profile(file):
	path=file
	var data=ConfigFile.new()
	if not FileAccess.file_exists(path):return
	if data.load(path)!=OK:
		push_warning("Could not read the medal album. Keeping the original file.")
		path=""
		return
	for id in data.get_value("album","unlocked",[]):
		if id is int and id>0 and id<=LAST:earned[id]=true

func flush():
	if not dirty or path.is_empty():return
	var data=ConfigFile.new()
	data.set_value("album","unlocked",earned.keys())
	var tmp=path+".tmp"
	if data.save(tmp)==OK and DirAccess.rename_absolute(tmp,path)==OK:
		dirty=false
	else:push_warning("Could not save the medal album.")

func award(id):
	if earned.has(id):return
	earned[id]=true
	dirty=true
	if not silent:
		if pending.is_empty():toast=2.3
		pending.append(id)
	if earned.size()==LAST-1 and not earned.has(LAST):award(LAST)
	if not silent:flush()

func tick(dt):
	if pending.is_empty():return
	toast-=dt
	if toast<=0.:
		pending.pop_front()
		toast=0. if pending.is_empty() else 2.3

func track(id,n):
	if earned.has(id) or progress.get(id,0)==n:return
	progress[id]=n
	if n>=BOOK[id][0]:award(id)

func bump(id):
	track(id,count(id)+1)

func snapshot():
	return {"progress":progress,"machine":machine_used,"unlocked":earned.keys()}

# The run save also carries a backup of earned IDs. Never drop medals from a newer profile.
func restore(g,data):
	clear_run()
	silent=true
	progress=data.get("progress",{}).duplicate()
	machine_used=data.get("machine",false)
	for id in data.get("unlocked",[]):
		if id is int and id>0 and id<LAST:award(id)
	var s=g.supply
	milestones(g)
	track(7,s.air_cuts)
	track(12,g.owned_tools.count(true)+g.owned_boards.count(true))
	if g.found.count(0)<g.found.size():award(13)
	track(17,g.found.size()-g.found.count(0))
	track(18,g.jars.filled)
	track(19,g.jars.filled)
	track(20,floori(float(s.record.gold)/g.FLAKES_PER_CENT))
	track(22,s.perfect_chain)
	track(24,s.cancelled_orders)
	track(27,g.pub_best)
	track(28,g.pub_drinks)
	silent=false
	flush()

func milestones(g):
	var s=g.supply
	track(1,s.completed_orders())
	track(2,s.shipped)
	track(3,s.batches)
	track(4,s.level)
	if s.status in [s.SIGNED,s.TOAST,s.CREDITS,s.ARCHIVED]:award(5)

func delivered(g):
	milestones(g)
	if g.supply.status==g.Supply.ARCHIVED:bump(6)

func bought(g):
	if g.money==0:award(25)
	track(4,g.supply.level)
	track(12,g.owned_tools.count(true)+g.owned_boards.count(true))

func sliced(g,air):
	if air:award(7)
	track(8,count(8)+1 if air else 0)
	if g.type_id<g.NEED.size():
		if g.chainsaw():bump(9)
		if not g.motor and not machine_used and g.levels[2]==g.RACK_LEVEL:bump(11)
		bump(21)
	else:
		award(13)
		if g.type_id==g.BAUM and not g.motor and g.tool==1:award(14)
		if g.type_id==5 and g.chainsaw():award(15)
		if g.type_id==g.STOLLEN and g.board_id==g.CHRISTMAS:award(16)

func packed(g,automatic):
	var t=g.ticket
	if t.mirrored:bump(10)
	track(17,g.found.size()-g.found.count(0))
	track(22,g.supply.perfect_chain)
	track(23,count(23)+1 if not automatic and t.marks[3] else 0)
	if not t.wholesale and not t.rejected and t.complete():delivered(g)
