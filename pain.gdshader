shader_type canvas_item;
render_mode unshaded;
// Вору больно: края экрана вспыхивают красным, с той стороны, откуда ударили, сильнее. Числа ставит pain.gd.
uniform float k = 0.0;               // 1 удар только что, 0 прошло
uniform vec2 side = vec2(0.0);       // откуда ударили: длина 0..1
uniform float deep = 0.0;            // 1 осталось последнее сердце
const float PIX = 3.0;

float bayer2(vec2 a) { a = floor(a); return fract(a.x * 0.5 + a.y * a.y * 0.75); }
float bayer(vec2 p) { return bayer2(p * 0.5) * 0.25 + bayer2(p); }

void fragment() {
	vec2 size = vec2(1280.0, 720.0);
	vec2 cell = floor(UV * size / PIX);
	vec2 q = cell / (size / PIX) - 0.5;
	// рамка с круглыми углами: середина экрана всегда чистая, драку видно
	vec2 a = abs(q) * 2.0;
	float edge = pow(pow(a.x, 5.0) + pow(a.y, 5.0), 0.2);
	float near = max(0.0, dot(normalize(q + vec2(0.0001)), side));
	float from = mix(0.92, 0.60 - 0.08 * deep, k) - 0.20 * near * k;
	float v = smoothstep(from, 1.06, edge) * (0.55 + 0.45 * k) * (0.72 + 0.28 * near + 0.15 * deep);
	v *= smoothstep(0.0, 0.18, k);
	float d = bayer(cell);
	v = clamp(floor(v * 7.0 + d * 0.95) / 7.0, 0.0, 1.0);
	// у самой кромки ярче, внутрь темнеет
	vec3 ink = mix(vec3(0.42, 0.05, 0.10), vec3(0.86, 0.16, 0.17), smoothstep(0.35, 0.9, v));
	COLOR = vec4(ink, v * 0.80);
}
