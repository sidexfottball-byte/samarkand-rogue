extends RefCounted
# Рисунок из кружков, палочек и лоскутов, который не меняется: складывается один раз в сетку и дальше рисуется одним вызовом.
# Вызовы те же, что у CanvasItem, поэтому рисующую функцию можно передать как есть. Готовое хранится по имени.
static var done := {}       # имя -> ArrayMesh

var pts := PackedVector2Array()
var cols := PackedColorArray()
var idx := PackedInt32Array()
var put := Transform2D.IDENTITY


# нарисовать name в точке at; how(куда) зовётся только в первый раз и рисует вокруг нуля
static func draw(c: CanvasItem, name: String, at: Vector2, how: Callable) -> void:
	if not done.has(name):
		var s = load("res://stamp.gd").new()
		how.call(s)
		done[name] = s.mesh()
	c.draw_mesh(done[name], null, Transform2D(0.0, at))


# То, что колышется еле-еле: гирлянды, блеск мокрых камней. Складывается заново раз в несколько кадров, между ними лежит готовым.
static var slow := {}       # имя -> [когда складывать снова, рисунок]

static func tend(name: String, gap: int, how: Callable) -> void:
	var now := Engine.get_process_frames()
	if slow.has(name) and now < slow[name][0] and now >= slow[name][0] - gap:
		return
	var s = load("res://stamp.gd").new()
	how.call(s)
	slow[name] = [now + gap, s]


static func show(c: CanvasItem, name: String) -> void:
	slow[name][1].lay(c)


func lay(c: CanvasItem) -> void:
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols)


func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = pts
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func draw_set_transform(at: Vector2, turn := 0.0, size := Vector2.ONE) -> void:
	put = Transform2D(turn, size, 0.0, at)


# выпуклый лоскут
func draw_colored_polygon(shape: PackedVector2Array, col: Color) -> void:
	var from := pts.size()
	for q in shape:
		pts.append(put * q)
		cols.append(col)
	for i in range(1, shape.size() - 1):
		idx.append_array([from, from + i, from + i + 1])


func draw_circle(at: Vector2, r: float, col: Color) -> void:
	var shape := PackedVector2Array()
	var n := clampi(int(r * 2.5), 10, 48)
	for k in n:
		shape.append(at + Vector2.from_angle(k * TAU / n) * r)
	draw_colored_polygon(shape, col)


func draw_rect(r: Rect2, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)


func draw_line(a: Vector2, b: Vector2, col: Color, w := 1.0) -> void:
	var side := (b - a).normalized().orthogonal() * w * 0.5
	draw_colored_polygon(PackedVector2Array([a - side, b - side, b + side, a + side]), col)
