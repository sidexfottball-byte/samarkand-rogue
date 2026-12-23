shader_type canvas_item;
render_mode unshaded;
// Голод и жажда: края темнеют ступенями, как свет в игре, а перед обмороком картинка плывёт и двоится. Числа ставит needs.gd.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float dark = 0.0;      // 0 ничего, 1 голоден до дна, 1.6 обморок
uniform float swim = 0.0;
uniform float dry = 0.0;       // 1 жажда: темнота рыжее
uniform float time = 0.0;
const float PIX = 3.0;

float bayer2(vec2 a) { a = floor(a); return fract(a.x * 0.5 + a.y * a.y * 0.75); }
float bayer(vec2 p) { return bayer2(p * 0.5) * 0.25 + bayer2(p); }

void fragment() {
	vec2 size = vec2(1280.0, 720.0);
	vec2 at = UV * size;
	vec2 cell = floor(at / PIX);
	vec2 q = cell / vec2(size.x / PIX, size.y / PIX) - 0.5;
	// волны целыми точками: пиксели не мылятся
	float far = 0.45 + 1.1 * length(q);
	vec2 off = vec2(sin(time * 1.7 + cell.y * 0.045) + 0.5 * sin(time * 2.9 + cell.y * 0.021), 0.7 * sin(time * 1.3 + cell.x * 0.030)) * swim * far * 3.0;
	vec2 uv = SCREEN_UV + floor(off + 0.5) * PIX / size;
	vec3 c = texture(screen, uv).rgb;
	if (swim > 0.02) {
		vec2 twin = vec2(floor(sin(time * 0.9) * 4.0 * swim + 0.5), floor(cos(time * 0.7) * 1.5 * swim + 0.5)) * PIX / size;
		c = mix(c, texture(screen, uv + twin).rgb, 0.38 * swim);
	}
	float d = bayer(cell);
	// цвета уходят вместе с силами
	float grey = dot(c, vec3(0.30, 0.55, 0.15));
	c = mix(c, vec3(grey) * mix(vec3(0.92, 0.90, 1.06), vec3(1.12, 0.98, 0.80), dry), min(1.0, dark) * 0.55);
	// виньетка сжимается: сперва углы, потом почти весь экран
	float beat = 0.03 * sin(time * 2.4) * min(1.0, dark);
	float r = length(q * vec2(1.05, 1.25)) + beat;
	float edge = mix(0.95, 0.30, min(1.0, dark));
	float v = smoothstep(edge - 0.30, edge + 0.22, r) * min(1.0, dark * 1.6) * 0.74;
	v += min(1.0, dark) * 0.08;
	v = mix(v, 1.0, smoothstep(1.0, 1.55, dark));      // обморок: глаза закрылись
	v = clamp(floor(v * 10.0 + d * 0.9) / 10.0, 0.0, 1.0);
	vec3 ink = mix(vec3(0.055, 0.035, 0.095), vec3(0.105, 0.050, 0.035), dry);
	COLOR = vec4(mix(c, ink, v), 1.0);
}
