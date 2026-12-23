shader_type canvas_item;
// Мах: клинок или кулак на миг становится толстой дугой своего цвета, потом дуга рвётся на лохмотья.
// Считается по точкам пикселя игры, поэтому под любым углом остаётся честным пиксель-артом. Числа ставит smear.gd.
uniform int mode = 0;              // 0 — дуга, 1 — укол, 2 — толчок щитом или ногой, 3 — сверху вниз
uniform float reach = 100.0;       // докуда достаёт удар
uniform float band = 24.0;         // толщина у головы маха
uniform float mid = 0.0;           // куда бьёт
uniform float span = 2.0;          // раствор
uniform float sense = 1.0;         // куда идёт клинок
uniform float grow = 1.0;
uniform float ph = 0.0;            // 0 — только что, 1 — растаял
uniform float seed = 0.0;
uniform float segs = 0.0;          // у толстых вещей поперечные швы
uniform vec4 rim : source_color = vec4(1.0);
uniform vec4 body : source_color = vec4(0.7);
uniform vec4 deep : source_color = vec4(0.3);
uniform vec4 haft : source_color = vec4(0.4, 0.25, 0.15, 1.0);
uniform float head = 0.0;          // какая часть толщины — сама голова оружия, остальное древко
varying vec2 at;

void vertex() { at = VERTEX; }

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(at / 1.5) * 1.5 + 0.75;
	bool hairs = false;
	vec3 strand = vec3(0.0);
	float s, u, n, edge, long;                 // s: хвост 0, голова 1; u: внутри 0, снаружи 1
	if (mode == 0 || mode == 3) {
		vec2 q = vec2(p.x, p.y / 0.86);
		float a;
		if (mode == 3) {
			// колесо стоит на ребре: вперёд — куда бьёт, вверх — через голову. Когда бьёт на нас или от нас, колесо чуть повёрнуто
			vec2 fw = vec2(cos(mid), sin(mid) * 0.86);
			vec2 up = vec2(-0.42 * abs(sin(mid)) * sense, -0.84);
			float det = fw.x * up.y - fw.y * up.x;
			q = vec2(p.x * up.y - p.y * up.x, fw.x * p.y - fw.y * p.x) / det;
			a = mod(atan(q.y, q.x) + 1.2, TAU) - 1.2;            // 0 — впереди, растёт через верх назад
			s = (1.0 - (a + 0.22) / span) / grow;
		} else {
			a = mod(atan(q.y, q.x) - mid + PI, TAU) - PI;
			s = (0.5 + sense * a / span) / grow;
		}
		float r = length(q);
		if (s < 0.0 || s > 1.0) discard;
		long = span * reach;
		float thick = band * (0.30 + 0.70 * smoothstep(0.0, 0.5, s));
		float cap = clamp((s - 1.0) * long / (band * 0.45) + 1.0, 0.0, 1.0);      // голова закруглена
		thick *= sqrt(1.0 - cap * cap * 0.92);
		float top = reach - (1.0 - sqrt(1.0 - cap * cap)) * band * 0.4;
		if (segs > 0.0) top -= band * 0.10 * (1.0 - abs(sin(s * segs * PI)));      // край ступеньками
		u = (r - (top - thick)) / max(thick, 0.1);
		if (u > 1.0) discard;
		if (u < 0.0) {
			// от руки к дуге тянутся редкие пряди: видно, чей это мах, и что внутри тоже больно
			float w = (r - 24.0) / max(top - thick - 24.0, 1.0);
			if (w < 0.0 || s < 0.12) discard;
			float hair = soft(vec2(r * 0.34 + seed * 5.0, s * long * 0.018 + seed));
			if (hair < 0.70 - 0.16 * w - 0.10 * s + ph * 0.5) discard;
			strand = (hair > 0.80 ? body : (head > 0.0 ? haft : deep)).rgb;
			hairs = true;
		}
		edge = (r - (top - thick));
		n = soft(vec2(r * 0.22 + seed * 7.0, s * long * 0.035 + seed * 3.0)) * 0.72 + soft(vec2(r * 0.55, s * long * 0.09 + seed)) * 0.28;
	} else {
		vec2 d = vec2(cos(mid), sin(mid));
		vec2 q = vec2(dot(p, d), dot(p, vec2(-d.y, d.x)));
		s = q.x / (reach * grow);
		if (s < 0.0 || s > 1.0) discard;
		long = reach;
		float w = band * 0.5;
		w *= mode == 1 ? smoothstep(0.0, 0.55, s) * (s > 0.80 ? (1.0 - s) / 0.20 : 1.0) + 0.02 : (0.45 + 0.55 * s) * sqrt(max(0.0, 1.0 - pow(max(0.0, (s - 0.72) / 0.28), 2.0)));
		u = 1.0 - abs(q.y) / max(w, 0.1);
		if (u < 0.0) discard;
		edge = (w - abs(q.y));
		if (mode == 2) u = clamp((s - 0.45) / 0.55, 0.0, 1.0);
		n = soft(vec2(q.y * 0.30 + seed * 7.0, s * long * 0.030 + seed * 3.0)) * 0.72 + soft(vec2(q.y * 0.7, s * long * 0.08 + seed)) * 0.28;
	}
	// хвост растрёпан всегда, изнутри дуга рваная
	if (!hairs && n > 0.18 + s * 2.1) discard;
	if (!hairs && (mode == 0 || mode == 3) && u < 0.30 && n > 0.42 + u * 1.6) discard;
	// лохмотья: держатся светлый край и клочья у головы
	float torn = smoothstep(0.42, 1.0, ph);
	if (!hairs && torn > 0.0 && n < torn * (1.12 - (u > 0.80 ? 0.34 : 0.0) - 0.16 * s) + 0.12) discard;
	vec4 c = u > 0.76 ? rim : (u > 0.36 ? body : deep);
	if ((mode == 0 || mode == 3) && head > 0.0 && u < 1.0 - head) c = u > (1.0 - head) * 0.5 ? haft : deep;
	// струи вдоль маха
	if (n > 0.60 && u <= 0.76 && u > 0.36) c = mix(c, rim, 0.45);
	if (n < 0.30 && u > 0.36) c = mix(c, deep, 0.5);
	if (segs > 0.0 && torn < 0.3) {
		float f = fract(s * segs + (mode == 0 || mode == 3 ? (1.0 - u) * 0.22 : 0.0));
		if (f * long / segs < 2.2) c = mix(deep, vec4(0.07, 0.05, 0.10, 1.0), 0.45);
	}
	if (edge < 1.5) c = mix(deep, vec4(0.07, 0.05, 0.10, 1.0), 0.6);
	if (hairs) c.rgb = strand;
	COLOR = vec4(c.rgb, 1.0) * vec4(COLOR.rgb, 1.0);
}
