shader_type canvas_item;
// Мах: клинок или кулак на миг становится толстой дугой своего цвета, потом дуга рвётся на лохмотья.
// Считается по точкам пикселя игры, поэтому под любым углом остаётся честным пиксель-артом. Числа ставит smear.gd.
uniform int mode = 0;              // 0 дуга, 1 укол, 2 толчок, 3 сверху вниз, 7 снизу вверх, 4 волна по кругу, 5 росчерк, 6 след за бегущим
uniform float reach = 100.0;       // докуда достаёт удар
uniform float inner = 0.0;         // откуда начинается волна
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
uniform vec4 gem : source_color = vec4(1.0, 0.8, 0.4, 1.0);
uniform float head = 0.0;          // какая часть толщины — сама голова оружия, остальное древко
uniform int trait = 0;             // 1 узор булата, 2 вязь, 3 звёзды, 4 зубья, 5 долы, 6 огонь
uniform float split = 1.0;         // на сколько полос рассечена: когти, алебарда
uniform vec2 grain = vec2(0.22, 0.035);   // лохмотья: первое мельче поперёк, второе короче вдоль
uniform bool own = true;           // мах самого вора
uniform vec2 thief = vec2(9999.0);  // где вор: поверх него дуга редеет, чтобы его было видно
varying vec2 at;

void vertex() { at = VERTEX; }

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float soft(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float rag(float across, float along) {
	return soft(vec2(across * grain.x + seed * 7.0, along * grain.y + seed * 3.0)) * 0.72 + soft(vec2(across * grain.x * 2.5, along * grain.y * 2.6 + seed)) * 0.28;
}

void fragment() {
	vec2 p = floor(at / 1.5) * 1.5 + 0.75;
	vec3 ink = mix(deep.rgb, vec3(0.07, 0.05, 0.10), 0.6);
	bool arc = mode == 0 || mode == 3 || mode == 7;
	bool hairs = false;
	bool blade = mode < 4 || mode >= 6;
	vec3 strand = vec3(0.0);
	float s = 0.0, u = 0.0, n = 0.0, edge = 9.0, along = 0.0, long = 1.0, across = 0.0;    // s: хвост 0, голова 1; u: внутри 0, снаружи 1
	if (arc) {
		vec2 q = vec2(p.x, p.y / 0.86);
		float a;
		if (mode == 3 || mode == 7) {
			// колесо стоит на ребре: вперёд — куда бьёт, вверх — через голову. Когда бьёт на нас или от нас, колесо чуть повёрнуто
			vec2 fw = vec2(cos(mid), sin(mid) * 0.86);
			vec2 up = vec2(-0.42 * abs(sin(mid)) * sense, -0.84);
			float det = fw.x * up.y - fw.y * up.x;
			q = vec2(p.x * up.y - p.y * up.x, fw.x * p.y - fw.y * p.x) / det;
			a = mod(atan(q.y, q.x) + 1.2, TAU) - 1.2;            // 0 — впереди, растёт через верх назад
			s = (mode == 7 ? (a + 0.62) / span : 1.0 - (a + 0.22) / span) / grow;
		} else {
			a = mod(atan(q.y, q.x) - mid + PI, TAU) - PI;
			s = (0.5 + sense * a / span) / grow;
		}
		float r = length(q);
		if (s < 0.0 || s > 1.0) discard;
		long = span * reach;
		along = s * long;
		float thick = band * (0.26 + 0.74 * smoothstep(0.0, 0.55, s));
		float cap = clamp((s - 1.0) * long / (band * 0.45) + 1.0, 0.0, 1.0);      // голова закруглена
		thick *= sqrt(1.0 - cap * cap * 0.92);
		float top = reach - (1.0 - sqrt(1.0 - cap * cap)) * band * 0.4;
		if (segs > 0.0) top -= band * 0.10 * (1.0 - abs(sin(s * segs * PI)));      // край ступеньками
		if (trait == 4) top -= band * 0.16 * abs(fract(along / 13.0) - 0.5) * 2.0;     // зубья
		across = r;
		u = (r - (top - thick)) / max(thick, 0.1);
		if (u > 1.0) discard;
		if (u < 0.0) {
			// от руки к дуге тянутся редкие пряди: видно, чей это мах, и что внутри тоже больно
			float w = (r - 24.0) / max(top - thick - 24.0, 1.0);
			if (w < 0.0 || s < 0.12) discard;
			float hair = soft(vec2(r * 0.34 + seed * 5.0, along * 0.018 + seed));
			if (hair < 0.70 - 0.16 * w - 0.10 * s + ph * 0.5) discard;
			strand = (hair > 0.80 ? body : (head > 0.0 ? haft : deep)).rgb;
			hairs = true;
		}
		edge = r - (top - thick);
		n = rag(r, along);
	} else if (mode == 4) {
		// волна: рваное кольцо бежит от удара и тает
		vec2 q = vec2(p.x, p.y / 0.86);
		float r = length(q);
		float top = mix(inner, reach, 1.0 - (1.0 - ph) * (1.0 - ph));
		float a = atan(q.y, q.x);
		float thick = band * (1.0 - 0.78 * ph) * (0.62 + 0.62 * soft(vec2(cos(a), sin(a)) * 2.2 + seed * 5.0));
		u = (r - (top - thick)) / max(thick, 0.1);
		if (u < 0.0 || u > 1.0) discard;
		edge = r - (top - thick);
		vec2 round_ = vec2(cos(a), sin(a));
		n = soft(round_ * 6.5 + seed * 3.0) * 0.6 + soft(vec2(r * 0.25, 0.0) + round_ * 14.0 + seed) * 0.4;
		if (n < ph * 0.75 + 0.30) discard;
		s = 1.0;
	} else if (mode == 6) {
		// след: у бегущего широкий, к месту старта сходит в нить. Светлый край с одной стороны, как у дуги
		vec2 d = vec2(cos(mid), sin(mid));
		vec2 q = vec2(dot(p, d), dot(p, vec2(-d.y, d.x)));
		s = q.x / reach;
		if (s < 0.0 || s > 1.0) discard;
		long = reach;
		along = q.x;
		float cap = clamp((q.x - reach) / (band * 0.40) + 1.0, 0.0, 1.0);
		float w = band * 0.5 * (0.06 + 0.94 * pow(s, 0.75)) * sqrt(1.0 - cap * cap);
		q.y += sense * band * 0.22 * sin(s * PI);
		if (abs(q.y) > w) discard;
		across = q.y;
		u = 0.5 - 0.5 * sense * q.y / max(w, 0.1);
		edge = w - abs(q.y);
		n = soft(vec2(q.y * 0.55 + seed * 7.0, along * 0.016 + seed * 3.0)) * 0.75 + soft(vec2(q.y * 1.3, along * 0.05 + seed)) * 0.25;
		if (n > 0.40 + s * 0.75) discard;
	} else {
		vec2 d = vec2(cos(mid), sin(mid));
		vec2 q = vec2(dot(p, d), dot(p, vec2(-d.y, d.x)));
		if (mode == 5) q.x += reach * 0.5;
		s = q.x / (reach * (mode == 5 ? 1.0 : grow));
		if (s < 0.0 || s > 1.0) discard;
		long = reach;
		along = s * long;
		float w = band * 0.5;
		if (mode == 1) w *= smoothstep(0.0, 0.55, s) * (s > 0.80 ? (1.0 - s) / 0.20 : 1.0) + 0.02;
		else if (mode == 5) w *= (s < 0.38 ? s / 0.38 : (1.0 - s) / 0.62) * (1.0 - ph * 0.7);
		else w *= (0.45 + 0.55 * s) * sqrt(max(0.0, 1.0 - pow(max(0.0, (s - 0.72) / 0.28), 2.0)));
		across = q.y;
		u = 1.0 - abs(q.y) / max(w, 0.1);
		if (u < 0.0) discard;
		edge = w - abs(q.y);
		if (mode == 5 && rag(q.y * 2.0, along * 1.4) < 0.20 + 0.45 * ph + 0.22 * (1.0 - s)) discard;
		if (mode == 2) u = clamp((s - 0.45) / 0.55, 0.0, 1.0);
		n = rag(q.y * 1.35, along * 0.9);
	}
	if (!hairs && blade) {
		// хвост растрёпан всегда, изнутри дуга рваная
		if (n > 0.18 + s * 2.1) discard;
		if (arc && u < 0.30 && n > 0.42 + u * 1.6) discard;
		// лохмотья: держатся светлый край и клочья у головы
		float torn = smoothstep(0.42, 1.0, ph);
		if (torn > 0.0 && n < torn * (1.12 - (u > 0.80 ? 0.34 : 0.0) - 0.16 * s) + 0.12) discard;
		if (split > 1.0) {
			float cut = abs(fract(u * split) - 0.5);
			if (cut > 0.36 && u < 0.97 && u > 0.03) discard;
		}
	}
	vec4 c = u > 0.76 ? rim : (u > 0.36 ? body : deep);
	if (arc && head > 0.0 && u < 1.0 - head) c = u > (1.0 - head) * 0.5 ? haft : deep;
	if (blade && !hairs) {
		// струи вдоль маха
		if (n > 0.60 && u <= 0.76 && u > 0.36) c = mix(c, rim, 0.45);
		if (n < 0.30 && u > 0.36) c = mix(c, deep, 0.5);
		if (trait == 1 && u < 0.80) {
			// булат: тёмные и светлые жилки текут по клинку
			float vein = sin(across * 1.15 + 5.0 * soft(vec2(across * 0.10, along * 0.06) + seed));
			c = vein > 0.55 ? mix(c, rim, 0.55) : (vein < -0.45 ? mix(c, deep, 0.75) : c);
		} else if (trait == 2 && u > 0.34 && u < 0.72) {
			// вязь: золотые штрихи по середине
			vec2 cell = vec2(floor(along / 4.5), floor((u - 0.34) / 0.38 * 4.0));
			if (h2(cell + floor(seed)) > (cell.y == 0.0 ? 0.25 : 0.52)) c = gem * 1.08;
			else c = deep;
		} else if (trait == 3) {
			vec2 cell = floor(p / 13.5);
			vec2 z = abs(p - (cell + 0.5) * 13.5);
			if (h2(cell + floor(seed * 9.0)) > 0.52 && min(z.x, z.y) < 1.0 && max(z.x, z.y) < 4.0) c = gem * 1.3;
		} else if (trait == 5 && abs(u - 0.52) < 0.07) c = deep;
		else if (trait == 6 && u < 0.76) c = mix(c, gem, step(0.52, n) * 0.8);
	}
	if (segs > 0.0 && ph < 0.6) {
		float f = fract(s * segs + (arc ? (1.0 - u) * 0.22 : 0.0));
		if (f * long / segs < 2.2) c.rgb = mix(deep.rgb, vec3(0.07, 0.05, 0.10), 0.45);
	}
	if (edge < 1.5 && mode != 5) c.rgb = ink;
	if (hairs) c.rgb = strand;
	if (blade) {
		vec2 z = (p - thief) / (own ? vec2(24.0, 42.0) : vec2(15.0, 34.0));
		if (dot(z, z) < 1.0 && (hairs || u < (own ? 0.80 : 0.66))) discard;
	}
	COLOR = vec4(c.rgb * COLOR.rgb, 1.0);
}
