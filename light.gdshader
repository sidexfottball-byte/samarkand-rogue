shader_type canvas_item;
// Освещение комнаты: тёмная плёнка с «дырами» света от факелов, героя и пуль.
// Свет ступенчатый с дизерингом, чтобы выглядел как пиксель-арт.

uniform vec4 lights[24];
uniform int light_count = 0;
uniform vec4 dark_color : source_color = vec4(0.02, 0.01, 0.06, 1.0);
uniform vec4 warm : source_color = vec4(1.0, 0.62, 0.28, 1.0);
uniform float ambient = 0.52;
uniform vec2 screen_size = vec2(1280.0, 720.0);
uniform float sky_power = 0.0;
uniform vec4 sky_color : source_color = vec4(1.0);
uniform float pix = 3.0;

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return m[x + y * 4] / 16.0;
}

void fragment() {
	vec2 sp = floor(UV * screen_size / pix);
	vec2 pos = (sp + 0.5) * pix;
	float l = 0.0;
	for (int i = 0; i < light_count; i++) {
		vec4 L = lights[i];
		float d = length((pos - L.xy) * vec2(1.0, 1.3));
		float t = clamp(1.0 - d / L.z, 0.0, 1.0);
		l += t * t * L.w;
	}
	l = clamp(l, 0.0, 1.0);
	float q = clamp(floor(l * 7.0 + bayer(sp) - 0.5) / 7.0, 0.0, 1.0);
	float a_dark = ambient * (1.0 - q);
	float vig = length((UV - 0.5) * vec2(1.25, 1.0));
	a_dark = clamp(a_dark + vig * vig * 0.5, 0.0, 0.93);
	float a_warm = q * 0.11;
	float a = a_dark + a_warm * (1.0 - a_dark);
	vec3 rgb = (dark_color.rgb * a_dark + warm.rgb * a_warm * (1.0 - a_dark)) / max(a, 0.001);
	float veil = sky_power * (0.85 + 0.15 * bayer(sp));
	float opacity = a + veil * (1.0-a);
	COLOR = vec4((rgb*a*(1.0-veil)+sky_color.rgb*veil)/max(opacity,0.001),opacity);
}
