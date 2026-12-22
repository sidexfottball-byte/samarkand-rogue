extends RefCounted

const Pix = preload("res://pix.gd")
const GOLD := Color("efbd70")
const JADE := Color("69eed1")
const INK := Color("121420")
const CENTER := Vector2(1196,630)
const RADIUS := 57.0
const DURATION := 0.24

var captured := false
var previous := ""
var current := ""
var progress := 1.0
var direction := 1
var pending := 0
var order := []
var number := 0
var name_time := 0.0

func reset():
	captured=false
	name_time=0
	previous=""
	current=""
	progress=1.0
	pending=0
	order.clear()

func available(g) -> bool:
	var h=g.hero
	return g.mode=="play" and g.streets.place=="street" and g.pause.open=="" and not g.pause.is_game_paused() \
		and g.hero_drag==null and g.scene==null and not h.dead and h.trade==null and h.sell==null and h.hide==null \
		and h.atk_t<=0 and h.roll_t<=0 and h.charge<=0 and h.kick_t<=0 and h.td_t<=0 \
		and h.faint_t<=0 and h.cover_t<=0 and h.pick==null and h.steal==null and h.carry==null

# Сохраняем порядок даже при обмене оружия в руке и в сумке.
# Ссылки различают два экземпляра одного типа с одинаковой прочностью.
func slot(item) -> int:
	for i in order.size():
		if is_same(order[i],item): return i
	order.append(item)
	return order.size()-1

func choices(g) -> Array:
	var result := []
	var weapons := []
	var h=g.hero
	for e in g.pause.entries(g):
		match e.k:
			"kit": result.append(e)
			"blade":
				if g._blade_known(e.id): result.append(e)
			"hand","weapon":
				e.rank=slot(h.weapon if e.k=="hand" else h.inv[e.i])
				weapons.append(e)
	weapons.sort_custom(func(a,b): return a.rank<b.rank)
	order.clear()
	for e in weapons:
		e.rank=order.size()
		order.append(h.weapon if e.k=="hand" else h.inv[e.i])
		result.append(e)
	return result

func cycle(g,step:int,direct:=0):
	if not available(g): return
	if direct==0 and progress<1:
		pending=clampi(pending+step,-3,3)
		return
	var list:=choices(g)
	if list.size()<2: return
	var index:=0
	for i in list.size():
		if list[i].on: index=i
	if direct>list.size(): return
	var target:=direct-1 if direct>0 else posmod(index+step,list.size())
	if direct>0:
		pending=0
		if target==index: return
		step=signi(target-index)
	number=target+1
	name_time=0.85
	var next:Dictionary=list[target]
	var h=g.hero
	var old=h.weapon
	previous=g._weapon_def().spr
	g.pause.use(g,next)
	if next.k=="weapon":
		if old!=null: order[slot(old)]=h.inv.back()
		order[next.rank]=h.weapon
	h.combo=0
	h.fired=false
	current=g._weapon_def().spr
	direction=step
	progress=0
	g._sfx("click",null,-8)

func handle(g,mouse:Vector2,dt:float):
	name_time=maxf(0,name_time-dt)
	if not g.inp.attack: captured=false
	if progress<1:
		progress=minf(1,progress+dt/DURATION)
		if current!=g._weapon_def().spr:
			progress=1
			pending=0
	if not available(g): pending=0
	if progress>=1 and pending!=0:
		var step:=signi(pending)
		pending-=step
		cycle(g,step)
	if g.inp.left_click and mouse.distance_to(CENTER)<=RADIUS and g.hero.trade==null and g.hero.sell==null:
		captured=true
		cycle(g,1)
	if captured:
		g.inp.attack=false
		g.inp.left_click=false

# Внешняя рамка неподвижна. Значки идут по дуге с уменьшением у края.
func icon(c,id:String,t:float):
	var tex:=Pix.tex(id)
	var k:=absf(t)
	if k>=1: return
	var at:=CENTER+Vector2(12*sin(k*PI),37*sin(t*PI/2))
	var zoom:=(1-k)*minf(2.2,68.0/tex.get_size().length())
	c.draw_set_transform(at,-0.75+t*1.35,Vector2.ONE*zoom)
	c.draw_texture(tex,-tex.get_size()/2)
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func draw(g,c,mouse:Vector2):
	var h=g.hero
	var wd:Dictionary=g._weapon_def()
	var hover:=mouse.distance_to(CENTER)<=RADIUS
	c.draw_circle(CENTER+Vector2.DOWN*3,59,Color("080919bd"))
	c.draw_circle(CENTER,58,INK)
	c.draw_circle(CENTER,55,GOLD if hover else Color("bf8a4c"))
	c.draw_circle(CENTER,53,Color("263449"))
	c.draw_circle(CENTER,46,INK)
	c.draw_circle(CENTER,44,Color("15373e") if hover else Color("1b2334"))
	for i in 16:
		var axis:=Vector2.from_angle(i*PI/8)
		var point:=CENTER+axis*49.5
		if i%4==0:
			c.draw_line(point-axis*3,point+axis*3,GOLD,6)
			c.draw_circle(point,2,JADE)
		else:
			c.draw_circle(point,1.5,GOLD)
	if g._stolen_active():
		var k:=clampf(float(h.weapon.dur)/maxi(1,wd.max),0,1)
		c.draw_arc(CENTER,43,PI/2,PI/2+TAU*k,64,GOLD if k>0.22 else Color("f06954"),3)
	if h.atk_cd>0:
		var ready:=clampf(1-h.atk_cd/wd.cd,0,1)
		c.draw_arc(CENTER,55,-PI/2,-PI/2+TAU*ready,72,JADE,4)
	if progress<1 and current==wd.spr:
		var u:=smoothstep(0,1,progress)
		icon(c,previous,direction*u)
		icon(c,current,direction*(u-1))
	else:
		icon(c,wd.spr,0)
	var f:=ThemeDB.fallback_font
	var text:="ПКМ ×%d"%h.knives
	c.draw_string(f,CENTER+Vector2(-55,74),text,HORIZONTAL_ALIGNMENT_CENTER,112,14,INK)
	c.draw_string(f,CENTER+Vector2(-56,73),text,HORIZONTAL_ALIGNMENT_CENTER,112,14,GOLD)
	if hover or (name_time>0 and current==wd.spr):
		var at:=CENTER-Vector2(255,0)
		var title:String=("%d · "%number if name_time>0 and current==wd.spr and number<=9 else "")+wd.name
		c.draw_string(f,at+Vector2(1,1),title,HORIZONTAL_ALIGNMENT_RIGHT,186,15,INK)
		c.draw_string(f,at,title,HORIZONTAL_ALIGNMENT_RIGHT,186,15,Color("ffedc5"))
