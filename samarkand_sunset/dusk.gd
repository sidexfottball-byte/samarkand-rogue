extends RefCounted

const T = preload("res://samarkand_sunset/timeline.gd")
const Breeze = preload("res://samarkand_sunset/sound.gd")
const STEPS := 900
const BUTTONS := [0,3,4,1,2]
const GOLD := Color("ffe6af")
var clock := 0.0
var focus := -1
var weights := {}
var last_update := -1.0
var ambience: AudioStreamPlayer
static var _data: PackedByteArray = T.unpack()

func backdrop(c: CanvasItem, time: float, shade: float = 0.0) -> void:
    clock = time
    if not is_instance_valid(ambience) and c.is_inside_tree() and DisplayServer.get_name() != "headless":
        ambience = Breeze.new()
        c.add_child.call_deferred(ambience)
    if is_instance_valid(ambience):
        ambience.call("tick")
    var frame := posmod(floori(clock * 60.0 + 0.0001), STEPS)
    var offset: int = T.FRAMES[frame]
    var count := _data.decode_u16(offset)
    offset += 2
    for part in count:
        var id := _data[offset]
        var tint := Color(1.0,1.0,1.0,_data[offset+1] / 255.0)
        var at := Vector2(_data.decode_s16(offset+2),_data.decode_s16(offset+4)) / 16.0
        var size := Vector2(_data.decode_s16(offset+6),_data.decode_s16(offset+8)) / 16.0
        var angle := _data.decode_s16(offset+10) / 9000.0
        offset += 12
        if id == T.ID["@"]:
            var region := Rect2((frame % 15)*224,((frame % 180)/15)*156,224,156)
            c.draw_texture_rect_region(T.ART[id + frame/180],Rect2(at-size*0.5,size),region,tint,false,true)
        elif absf(angle) < 0.0002:
            c.draw_texture_rect(T.ART[id],Rect2(at-size*0.5,size),false,tint)
        else:
            c.draw_set_transform(at,angle)
            c.draw_texture_rect(T.ART[id],Rect2(-size*0.5,size),false,tint)
            c.draw_set_transform(Vector2.ZERO)
    if shade>0.001:
        c.draw_rect(Rect2(0,0,1280,720),Color(0.023,0.023,0.073,0.61*shade))

func rect_for(index: int, has_save: bool) -> Rect2:
    var y := (330 if has_save else 340) + index * (56 if has_save else 62)
    return Rect2(88,y,404,58)

func art(c: CanvasItem, key: String, rect: Rect2, alpha: float) -> void:
    c.draw_texture_rect(T.ART[T.ID[key]],rect,false,Color(1,1,1,alpha))

func overlay(c: CanvasItem, items: Array, selected: int, saved: String, shift: Vector2, alpha: float) -> void:
    var elapsed := maxf(0.0,clock-last_update)
    var snap := last_update<0.0 or clock<last_update or elapsed>0.4
    last_update=clock
    focus=selected
    var reserve := not saved.is_empty()
    var header := Vector2(18, 19 if reserve else 46) + shift
    art(c,"logo",Rect2(header,Vector2(532,274)),alpha)
    art(c,"spark",Rect2(header+Vector2(246,14),Vector2(40,40)),alpha*(0.30+0.29*cos(clock*TAU/5.0)))
    if reserve:
        var f := ThemeDB.fallback_font
        var size := 17
        while size>12 and f.get_string_size(saved,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>422:
            size-=1
        c.draw_string(f,Vector2(76,313)+shift,saved,HORIZONTAL_ALIGNMENT_CENTER,422,size,Color(GOLD,alpha))
    for j in items.size():
        var id: int = items[j]
        var target := 1.0 if id==selected else 0.0
        var weight := target if snap else move_toward(float(weights.get(id,0.0)),target,elapsed*5.0)
        weights[id]=weight
        var q := smoothstep(0.0,1.0,weight)
        var key := "btn"+str(5 if id==0 and reserve else BUTTONS[id])
        var rect := rect_for(j,reserve)
        rect.position+=shift+Vector2(6.0*q,0)
        if q<1.0:
            art(c,key+"0",rect,alpha*(1.0-q))
        if q>0.0:
            art(c,key+"1",rect,alpha*q)
            art(c,"spark",Rect2(rect.position+Vector2(-3,16),Vector2(26,26)),q*alpha*(0.56+0.42*sin(clock*TAU/2.5)))
    art(c,"hint",Rect2(Vector2(134,624)+shift,Vector2(418,34)),alpha)
