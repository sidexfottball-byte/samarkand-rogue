shader_type canvas_item;
// Живой свет на людях, как в Dead Cells: у каждого кадра есть карта нормалей, она говорит, куда повёрнута точка.
// Красный и зелёный — нормаль, синий — ступень света, что уже лежит в цвете (tools/blender/render.py, LEVELS).
// Шейдер снимает старую ступень и кладёт новую: сторона к факелу теплеет, другая уходит в тень.
// У остальных картинок карты нет, они проходят как были.
const int MAX = 12;
uniform vec4 fires[12];            // место огня на экране мира, дальность, сила
uniform vec4 glows[12] : source_color;
uniform int count = 0;
uniform vec3 sky = vec3(-0.52, 0.52, 0.68);
uniform float sky_k = 1.0;         // сколько рельефа даёт небо
uniform float power = 1.0;         // сколько рельефа даёт огонь
varying vec2 at;
varying vec4 tint;

void vertex() { at = VERTEX; tint = COLOR; }

vec3 lift(vec3 c, float k) {
	return k < 0.0 ? mix(c, vec3(0.13, 0.07, 0.21), min(1.0, -k)) : mix(c, vec3(1.0, 0.94, 0.74), min(1.0, k));
}

vec3 drop(vec3 c, float k) {
	vec3 to = k < 0.0 ? vec3(0.13, 0.07, 0.21) : vec3(1.0, 0.94, 0.74);
	float a = abs(k);
	return clamp((c - to * a) / (1.0 - a), 0.0, 1.0);
}

float level(int i) { return i == 0 ? 0.24 : (i == 1 ? 0.08 : (i == 2 ? -0.06 : (i == 3 ? -0.24 : -0.42))); }

float stage(float s) { return level(s > 0.80 ? 0 : (s > 0.42 ? 1 : (s > 0.02 ? 2 : (s > -0.35 ? 3 : 4)))); }

void fragment() {
	vec4 map = texture(NORMAL_TEXTURE, UV);
	int code = int(floor(map.b * 255.0 / 16.0 + 0.5));
	if (code >= 1 && code <= 10 && COLOR.a > 0.0) {
		vec4 raw = texture(TEXTURE, UV);
		bool hair = code > 5;
		float was = level((code - 1) % 5);
		vec2 q = map.rg * 2.0 - 1.0;
		if (dFdx(UV.x) < 0.0) q.x = -q.x;
		vec3 n = vec3(q, sqrt(max(0.0, 1.0 - dot(q, q))));
		vec3 base = drop(raw.rgb, hair && was > 0.0 ? was * 0.4 : was);
		float k = stage(dot(n, normalize(sky))) * sky_k;
		vec3 warm = vec3(0.0);
		for (int i = 0; i < count; i++) {
			vec2 d = fires[i].xy - at;
			d.y *= 1.25;
			float near = 1.0 - length(d) / fires[i].z;
			if (near <= 0.0) continue;
			near = smoothstep(0.0, 0.75, near) * fires[i].w * power;
			float s = dot(n, normalize(vec3(d.x, -d.y, 46.0)));
			// три ступени: ярко, вскользь, спина
			float step_ = s > 0.74 ? 1.0 : (s > 0.40 ? 0.4 : (s > 0.06 ? -0.35 : -1.0));
			k = mix(k, step_ * (step_ > 0.0 ? 0.10 : 0.44), min(1.0, near) * 0.9);
			warm += glows[i].rgb * max(0.0, step_) * near;
		}
		if (hair && k > 0.0) k *= 0.4;
		vec3 c = lift(base, k);
		c += c * warm * (hair ? 0.7 : 0.42);
		raw.rgb = c / max(1.0, max(c.r, max(c.g, c.b)));      // пересвет не должен менять цвет
		COLOR = tint * raw;
	}
}
