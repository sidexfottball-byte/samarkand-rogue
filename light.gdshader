shader_type canvas_item;
render_mode unshaded;
// Освещение сцены. Берёт готовый кадр и умножает на свет: огонь рыжий, фонари медовые, окна янтарные, луна синяя.
// Неподвижный свет лежит в карте района (lightmap.gd: R факелы, G фонари, B окна, A открытость небу),
// движущийся — в массиве lights с цветом в tints; за стенами он гаснет. Ступени света с дизерингом под пиксель-арт.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D baked : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D solid : repeat_disable, filter_nearest, hint_default_black;
uniform vec4 lights[24];           // x, y, радиус, сила (экранные пиксели)
uniform vec4 tints[24];            // цвет и нужна ли тень от стен
uniform int light_count = 0;
uniform vec2 cam;                  // левый верхний угол экрана в мире
uniform vec2 world = vec2(3072.0, 2112.0);
uniform float map_on = 0.0;
uniform vec3 power = vec3(1.0);    // сила факелов, фонарей, окон
uniform vec3 fire : source_color = vec3(1.0, 0.60, 0.27);
uniform vec3 lamp : source_color = vec3(1.0, 0.78, 0.45);
uniform vec3 glow : source_color = vec3(1.0, 0.66, 0.30);
uniform vec3 sky = vec3(0.40, 0.47, 0.78);      // свет неба: ночью луна, днём солнце
uniform vec3 shade = vec3(0.34, 0.32, 0.50);    // остаток света под крышей
uniform float night = 1.0;
uniform float time = 0.0;
uniform vec2 screen_size = vec2(1280.0, 720.0);
uniform float pix = 3.0;
uniform float zoom = 1.0;          // приближение камеры
uniform float vignette = 0.30;
uniform float plain = 0.0;         // настройка «Свет: простой»: без теней от ходячих огней, дыхания пламени и бликов

// решётка Байера 4×4 без массива: на телефонах так заметно дешевле
float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer(vec2 p) {
	return bayer2(p * 0.5) * 0.25 + bayer2(p);
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float step_light(float l, float d) {
	return clamp(floor(l * 12.0 + d - 0.5) / 12.0, 0.0, 1.4);
}

// видна ли точка от движущегося огня: восемь проб по клеткам стен
float reach(vec2 a, vec2 b) {
	float open = 1.0;
	for (int k = 1; k < 9; k++) {
		vec2 p = mix(a, b, float(k) / 9.0);
		open *= 1.0 - 0.9 * step(0.5, texture(solid, p / world).r);
	}
	return max(open, 0.08);
}

void fragment() {
	vec3 base = texture(screen, SCREEN_UV).rgb;
	vec2 sp = floor(UV * screen_size / pix);
	vec2 pos = (sp + 0.5) * pix;
	vec2 at = pos / zoom + cam;
	float d = bayer(floor(at / pix));
	vec4 m = texture(baked, at / world) * map_on;
	float open = mix(1.0, m.a, map_on);
	// пламя дышит: каждое место со своей фазой
	float flick = plain > 0.5 ? 0.90 : 0.90 + 0.20 * noise(at / 260.0 + vec2(time * 3.1, -time * 2.3)) - 0.10;
	vec3 heat = fire * step_light(m.r / 0.7 * power.x * flick, d);
	heat += lamp * step_light(m.g / 0.7 * power.y * mix(1.0, flick, 0.35), d);
	heat += glow * step_light(m.b / 0.7 * power.z, d);
	for (int i = 0; i < light_count; i++) {
		vec4 L = lights[i];
		vec2 v = (pos / zoom - L.xy) * vec2(1.0, 1.3);
		float t = 1.0 - length(v) / L.z;
		if (t > 0.0) {
			float s = t * t * L.w;
			if (tints[i].a > 0.5 && plain < 0.5) {
				s *= reach(L.xy + cam, at);
			}
			heat += tints[i].rgb * step_light(s, d);
		}
	}
	vec3 light = mix(shade, sky, open);
	// яркое и тёплое (лица, красные халаты, золото) луна не перекрашивает в синий
	float flesh = smoothstep(0.66, 0.92, base.r) * smoothstep(0.16, 0.34, base.r - base.b) * night * map_on;
	float pale = smoothstep(0.84, 0.98, min(base.r, min(base.g, base.b))) * night * map_on;
	light = mix(light, vec3(0.62, 0.62, 0.72) * mix(0.8, 1.0, open), pale * 0.6);
	light = mix(light, vec3(0.68, 0.61, 0.62) * mix(0.8, 1.0, open), flesh * 0.85);
	light += heat * mix(0.55, 1.0, night);
	// тихое сжатие сверху, чтобы у огня не выгорали цвета
	light = light / (1.0 + max(vec3(0.0), light - 1.0) * 0.55);
	vec3 col = base * light;
	// в тени цвета гаснут, как их видит глаз ночью
	float lum = dot(col, vec3(0.3, 0.55, 0.15));
	float warm = clamp(dot(heat, vec3(0.6, 0.4, 0.2)) * 1.6, 0.0, 1.0);
	col = mix(mix(col, vec3(lum) * vec3(0.80, 0.94, 1.32), 0.26 * night * open * (1.0 - flesh) * (1.0 - pale)), col, warm);
	// дымка вокруг огня
	col += heat * 0.035 * night;
	// глазурь и золото ловят свет: бегущий блик и редкие искры
	float glaze = smoothstep(0.10, 0.24, min(base.g, base.b) - base.r) * smoothstep(0.30, 0.45, base.b);
	float gold = smoothstep(0.30, 0.45, base.r - base.b) * smoothstep(0.62, 0.75, base.r) * smoothstep(0.50, 0.62, base.g);
	float shine = plain > 0.5 ? 0.0 : max(glaze, gold * 0.8);
	if (shine > 0.02) {
		vec2 cell = floor(at / 3.0);
		float band = pow(0.5 + 0.5 * sin(dot(at, vec2(0.021, 0.013)) - time * 0.55), 14.0);
		float spark = step(0.982, hash(cell)) * pow(0.5 + 0.5 * sin(time * 2.2 + hash(cell.yx) * 40.0), 6.0);
		vec3 lit = heat * 0.9 + sky * open * 0.45;
		col += shine * lit * (band * 0.24 + spark * 0.85);
	}
	// глаза оживших воинов горят сами: их два цвета (EYE и SPARK в tools/blender/mobs.py) темнота не гасит
	float eye = step(min(distance(base, vec3(0.302, 1.0, 0.851)), distance(base, vec3(0.80, 1.0, 0.949))), 0.02);
	// и жар голема (EMBER и HOT в tools/blender/golem.py)
	eye = max(eye, step(min(distance(base, vec3(1.0, 0.6, 0.2)), distance(base, vec3(1.0, 0.95, 0.4))), 0.02));
	// и трещины чар на звере (RED и CORE в tools/blender/captive.py)
	eye = max(eye, step(min(distance(base, vec3(1.0, 0.251, 0.302)), distance(base, vec3(1.0, 0.702, 0.6))), 0.015));
	col = mix(col, base * 1.1, eye);
	float v = length((UV - 0.5) * vec2(1.25, 1.0));
	col *= 1.0 - v * v * vignette * 1.6;
	COLOR = vec4(col, 1.0);
}
