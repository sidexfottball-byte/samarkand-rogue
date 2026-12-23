shader_type canvas_item;
// Цвет места: пол и стены перекрашиваются по яркости в свою палитру, как в Dead Cells. Люди, вещи и огонь остаются прежними.
// Глазурь и золото держат свой цвет, поверх ползёт лёгкий туман. У границ мест палитры переходят одна в другую.
uniform sampler2DArray zones : repeat_disable, filter_linear;      // палитры по клеткам (palettes.gd): четыре цвета и туман
uniform sampler2D houses : repeat_disable, filter_nearest, hint_default_black;      // где стоят фасады: у них свои краски
uniform float grade = 0.0;              // 0 — как было
uniform sampler2D baked : repeat_disable, filter_linear, hint_default_black;      // карта огня (lightmap.gd)
uniform vec2 world = vec2(3072.0, 2112.0);
uniform float night = 0.0;
uniform float snow = 0.0;
uniform sampler2D clouds : repeat_enable, filter_linear;      // шум для тумана
uniform float time = 0.0;
uniform float puffs = 1.0;              // настройка «Туман по земле»
varying vec2 at;

void vertex() { at = VERTEX; }

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void fragment() {
	if (grade > 0.0) {
		vec2 p = (floor(at / 3.0) + 0.5) * 3.0;
		// границы мест рассыпаются зерном, а не тянутся гладкой полосой: клетка палитры берётся со сдвигом
		vec2 grain = vec2(hash(floor(p / 3.0)), hash(floor(p / 3.0) + 11.0)) - 0.5;
		ivec2 last = textureSize(zones, 0).xy - 1;
		ivec2 cell = clamp(ivec2(p / 48.0 + grain), ivec2(0), last);
		vec4 a0 = texelFetch(zones, ivec3(cell, 0), 0), a1 = texelFetch(zones, ivec3(cell, 1), 0), a2 = texelFetch(zones, ivec3(cell, 2), 0), a3 = texelFetch(zones, ivec3(cell, 3), 0), a4 = texelFetch(zones, ivec3(cell, 4), 0);
		float mist = mix(a2.a, a3.a, night);
		float house = texelFetch(houses, min(ivec2(p / 48.0), textureSize(houses, 0) - 1), 0).r;
		float k = mix(a0.a, a1.a, night) * grade * (1.0 - 0.62 * house);
		// у огня камень остаётся тёплым: рыжее пятно на синем
		vec4 heat = texture(baked, p / world);
		float fire = clamp(heat.r * 1.5 + heat.g * 1.3 + heat.b, 0.0, 1.0) * night;
		k *= 1.0 - floor(smoothstep(0.10, 0.75, fire) * 5.0 + (grain.y + 0.5) * 0.8) / 5.0 * 0.85;
		if (k > 0.0) {
			vec3 c = COLOR.rgb;
			float l = dot(c, vec3(0.32, 0.54, 0.14));
			vec3 m = l < 0.22 ? mix(a0.rgb, a1.rgb, l / 0.22) : (l < 0.55 ? mix(a1.rgb, a2.rgb, (l - 0.22) / 0.33) : mix(a2.rgb, a3.rgb, clamp((l - 0.55) / 0.40, 0.0, 1.0)));
			k *= 1.0 - 0.80 * snow * smoothstep(0.42, 0.78, l) * smoothstep(0.38, 0.16, (max(c.r, max(c.g, c.b)) - min(c.r, min(c.g, c.b))) / max(max(c.r, max(c.g, c.b)), 0.01));      // снег остаётся белым
			// пёстрая мостовая: плита розовее, шафрановее или зеленее соседней
			vec2 slab = floor(vec2(p.x + 24.0 * mod(floor(p.y / 48.0), 2.0), p.y) / 48.0);
			float h = hash(slab);
			vec3 dye = h < 0.33 ? vec3(1.10, 0.90, 0.94) : (h < 0.62 ? vec3(1.08, 1.02, 0.80) : (h < 0.80 ? vec3(0.86, 1.04, 1.02) : vec3(1.0)));
			m *= mix(vec3(1.0), dye, a4.a * (1.0 - house));
			float high = max(c.r, max(c.g, c.b));
			float sat = (high - min(c.r, min(c.g, c.b))) / max(high, 0.01);
			float own = smoothstep(0.52, 0.72, sat) * smoothstep(0.38, 0.62, high);      // изразец и золото
			c = mix(c, m, k * (1.0 - own * 0.85));
			COLOR.rgb = c;
			if (puffs > 0.5) {
				float f = texture(clouds, p / 1150.0 + vec2(time * 0.0050, time * 0.0014)).r;
				f = floor(smoothstep(0.44, 0.82, f) * 5.0 + grain.x + 0.5) / 5.0;
				COLOR.rgb = mix(c, a4.rgb, clamp(f, 0.0, 1.0) * mist * k);
			}
		}
	}
}
