shader_type canvas_item;
render_mode unshaded;
// Мокрый город. Слой лежит между мостовой и людьми: всё, что в нём нарисовано вверх ногами,
// видно только в лужах и бледно на мокром камне. Рябь ломает отражение по строкам.

uniform sampler2D mask : repeat_disable, filter_linear, hint_default_black;   // глубина лужи, /1.5
uniform sampler2D open : repeat_disable, filter_nearest, hint_default_black;  // пол под открытым небом
uniform vec2 world = vec2(3072.0, 2112.0);
uniform float wet = 0.0;      // 0 сухо, 1 ливень: лужи растут от самых глубоких мест
uniform float rain = 0.0;
uniform float gloss = 0.45;    // сколько видно на мокром камне вне лужи
uniform float time = 0.0;
varying vec2 at;

void vertex() {
	at = VERTEX;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = (floor(at / 1.5) + 0.5) * 1.5;
	float deep = texture(mask, p / world).r * 1.5;
	float edge = mix(1.0, 0.34, wet);
	float pool = smoothstep(edge, edge + 0.05, deep);
	float floor_ok = step(0.5, texture(open, p / world).r);
	float show = max(pool, wet * gloss) * floor_ok;
	if (show < 0.01) discard;
	// рябь: сдвиг строки по синусу, под дождём чаще
	float row = floor(p.y / 3.0);
	float shift = sin(row * 1.7 + time * 2.6) * (0.9 + rain * 1.6) + sin(row * 0.6 - time * 1.7);
	vec2 uv = UV + vec2(shift * TEXTURE_PIXEL_SIZE.x * 0.8, 0.0);
	vec4 c = texture(TEXTURE, uv) * COLOR;
	// тёмная кромка и светлый край воды
	float rim = pool * (1.0 - smoothstep(edge + 0.05, edge + 0.13, deep));
	c.rgb = mix(c.rgb, c.rgb * 0.62, rim * 0.7);
	// круги от капель: клетка 24 px, своя фаза
	if (rain > 0.02) {
		vec2 cell = floor(p / 24.0);
		float f = fract(time * 1.4 + hash(cell));
		vec2 v = (fract(p / 24.0) - 0.5) * vec2(24.0, 40.0);
		float ring = 1.0 - smoothstep(0.0, 1.6, abs(length(v) - f * 10.0));
		c.rgb += ring * (1.0 - f) * 0.55 * rain * pool;
	}
	COLOR = vec4(c.rgb, c.a * show);
}
