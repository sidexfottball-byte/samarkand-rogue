extends RefCounted

const Pix = preload("res://pix.gd")
const GOLD := Color("f5c46e")
const JADE := Color("66e5ce")
const INK := Color("171728")
const AREA := Rect2(994,604,266,100)
var captured := false

# Независимо от порядка вещей в сумке активное оружие всегда видно.
func choices(g) -> Array:
	var result := []
	for e in g.pause.entries(g):
		if e.k not in ["hand","kit","blade","weapon"]: continue
		if result.size()<3: result.append(e)
		elif e.on: result[2]=e
	return result

func cell(i:int) -> Rect2:
	return Rect2(1002+64*i,637,58,58)

func handle(g,mouse:Vector2):
	var h = g.hero
	if not g.inp.attack: captured=false
	if h.trade!=null or h.sell!=null or h.dead or h.hide!=null or g.scene!=null: return
	if h.charge<=0 and g.inp.left_click and AREA.has_point(mouse):
		captured=true
		var list := choices(g)
		for i in list.size():
			if not cell(i).has_point(mouse) or list[i].on: continue
			if h.atk_t>0 or h.roll_t>0 or h.charge>0 or h.kick_t>0 or h.pick!=null or h.steal!=null: break
			g.pause.use(g,list[i])
			h.combo=0
			h.fired=false
			g._sfx("click",null,-8)
	if captured:
		g.inp.attack=false
		g.inp.left_click=false

func icon(c,id:String,at:Vector2,angle:float):
	var tex := Pix.tex(id)
	var scale := minf(1.35,39.0/maxf(tex.get_width(),tex.get_height()))
	c.draw_set_transform(at,angle,Vector2.ONE*scale)
	c.draw_texture(tex,-tex.get_size()/2)
	c.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func label(c,txt:String,r:Rect2,size:int,color:Color):
	var f := ThemeDB.fallback_font
	while size>10 and f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>r.size.x: size-=1
	var baseline := roundf(r.get_center().y+(f.get_ascent(size)-f.get_descent(size))/2)
	c.draw_string(f,Vector2(r.position.x,baseline),txt,HORIZONTAL_ALIGNMENT_CENTER,r.size.x,size,color)

func draw(g,c,mouse:Vector2):
	var list := choices(g)
	var h = g.hero
	var wd:Dictionary=g._weapon_def()
	c.draw_rect(AREA.grow(2),Color("0d0f19"))
	c.draw_rect(AREA,INK)
	c.draw_rect(AREA,Color("be8f54"),false,2)
	var title:String=wd.name
	var hint:="TAB"
	for i in 4:
		var r := cell(i)
		var e:Dictionary=list[i] if i<list.size() else {}
		var on:bool=e.get("on",false)
		var hover:=r.has_point(mouse)
		var edge:=JADE if on else (GOLD if hover else Color("73604e"))
		c.draw_rect(r,Color("143f46") if on else Color("282439"))
		c.draw_rect(r,edge,false,2)
		if on:
			c.draw_rect(r.grow(-4),Color(JADE,0.42),false,1)
			c.draw_rect(Rect2(r.position+Vector2(18,-2),Vector2(22,4)),JADE)
		if not e.is_empty():
			var locked:bool=e.k=="blade" and not g._blade_known(e.id)
			if hover:
				title=e.name
				hint="Чары" if locked else ("ЛКМ" if not on else "В руке")
			icon(c,e.spr,r.get_center()+Vector2(0,-2),-0.64)
			if locked: label(c,"?",Rect2(r.end-Vector2(18,21),Vector2(16,18)),14,GOLD)
			if e.has("dur"):
				var item:Dictionary=h.weapon if e.k=="hand" else h.inv[e.i]
				var maximum:int=g.WEAPONS[item.id].max
				var k:=clampf(float(e.dur)/maxi(1,maximum),0,1)
				c.draw_rect(Rect2(r.position+Vector2(7,48),Vector2(44*k,3)),GOLD if k>0.22 else Color("f06954"))
			if on and h.atk_cd>0:
				c.draw_rect(Rect2(r.position+Vector2(6,53),Vector2(46*clampf(1-h.atk_cd/wd.cd,0,1),3)),JADE)
		elif i==3:
			icon(c,"dagger",r.get_center()+Vector2(0,-6),-0.62)
			label(c,"ПКМ ×%d"%h.knives,Rect2(r.position+Vector2(2,38),Vector2(54,18)),11,GOLD)
			if hover: title="Метательные ножи"; hint="ПКМ"
		else:
			c.draw_rect(Rect2(r.get_center()-Vector2(5,1),Vector2(10,2)),edge)
			c.draw_rect(Rect2(r.get_center()-Vector2(1,5),Vector2(2,10)),edge)
	label(c,title,Rect2(1002,606,192,28),16,Color("ffeac6"))
	label(c,hint,Rect2(1194,606,58,28),12,JADE)
