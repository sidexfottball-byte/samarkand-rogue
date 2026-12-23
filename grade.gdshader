shader_type canvas_item;
// Цвет места: пол и стены перекрашиваются по яркости в свою палитру, как в Dead Cells. Люди, вещи и огонь остаются прежними.
// Глазурь и золото держат свой цвет, поверх ползёт лёгкий туман. Вне места (area) картинка не меняется.
uniform vec4 area = vec4(0.0);          // место в мире: левый верх, правый низ
uniform float grade = 0.0;              // 0 — как было
uniform float mist = 0.0;
uniform sampler2D baked : repeat_disable, filter_linear, hint_default_black;      // карта огня (lightmap.gd)
uniform vec2 world = vec2(3072.0, 2112.0);
uniform float night = 0.0;
uniform sampler2D clouds : repeat_enable, filter_linear;      // шум для тумана
uniform float time = 0.0;
uniform vec3 c0 : source_color = vec3(0.04, 0.05, 0.16);
uniform vec3 c1 : source_color = vec3(0.10, 0.20, 0.42);
uniform vec3 c2 : source_color = vec3(0.30, 0.50, 0.70);
uniform vec3 c3 : source_color = vec3(0.80, 0.93, 0.98);
uniform vec3 fog : source_color = vec3(0.55, 0.72, 0.95);
varying vec2 at;

void vertex() { at = VERTEX; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	if (grade > 0.0) {
		vec2 p = (floor(at / 3.0) + 0.5) * 3.0;
		vec2 e = min(p - area.xy, area.zw - p);
		float k = smoothstep(-90.0, 90.0, min(e.x, e.y) + (hash(floor(p / 3.0)) - 0.5) * 60.0) * grade;
		// у огня камень остаётся тёплым: рыжее пятно на синем
		vec4 heat = texture(baked, p / world);
		float fire = clamp(heat.r * 1.5 + heat.g * 1.3 + heat.b, 0.0, 1.0) * night;
		k *= 1.0 - floor(smoothstep(0.10, 0.75, fire) * 5.0 + hash(floor(p / 3.0) + 3.0) * 0.8) / 5.0 * 0.85;
		if (k > 0.0) {
			vec3 c = COLOR.rgb;
			float l = dot(c, vec3(0.32, 0.54, 0.14));
			vec3 m = l < 0.22 ? mix(c0, c1, l / 0.22) : (l < 0.55 ? mix(c1, c2, (l - 0.22) / 0.33) : mix(c2, c3, clamp((l - 0.55) / 0.40, 0.0, 1.0)));
			float high = max(c.r, max(c.g, c.b));
			float sat = (high - min(c.r, min(c.g, c.b))) / max(high, 0.01);
			float own = smoothstep(0.52, 0.72, sat) * smoothstep(0.38, 0.62, high);      // изразец и золото
			c = mix(c, m, k * (1.0 - own * 0.85));
			float f = texture(clouds, p / 1680.0 + vec2(time * 0.0044, time * 0.0015)).r * 0.6 + texture(clouds, p / 592.0 - vec2(time * 0.0062, 0.0)).r * 0.4;
			f = floor(smoothstep(0.42, 0.80, f) * 5.0 + hash(floor(p / 3.0) + 7.0) * 0.6) / 5.0;
			COLOR.rgb = mix(c, fog, clamp(f, 0.0, 1.0) * mist * k);
		}
	}
}
