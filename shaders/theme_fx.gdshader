shader_type canvas_item;
// Атмосферные эффекты лабиринтов поверх мира

uniform int mode = 0;
uniform vec2 res = vec2(1280.0, 720.0);
uniform vec2 cam = vec2(0.0);

void fragment() {
	vec2 uv = UV;
	vec2 p = uv * res + cam;
	float t = TIME;
	vec4 col = vec4(0.0);
	if (mode == 1) {
		// кровавый: пульсирующая красная виньетка и прожилки
		float v = distance(uv, vec2(0.5));
		float pulse = 0.5 + 0.5 * sin(t * 2.4);
		float veins = smoothstep(0.92, 1.0, sin(p.x * 0.05 + sin(p.y * 0.03 + t) * 2.0)) * 0.15;
		col = vec4(0.65, 0.0, 0.06, smoothstep(0.3, 0.8, v) * (0.35 + 0.3 * pulse) + veins);
	} else if (mode == 2) {
		// океан: каустика (свет сквозь воду)
		float c = sin(p.x * 0.021 + t * 1.3) * sin(p.y * 0.024 - t * 1.1) + sin((p.x + p.y) * 0.014 + t * 0.8);
		c += 0.5 * sin(length(p * 0.01 - vec2(t * 0.3)) * 6.0);
		float a = smoothstep(0.9, 1.7, c) * 0.22;
		col = vec4(0.55, 0.9, 1.0, a + 0.06);
	} else if (mode == 3) {
		// рай: золотые лучи света
		float r = sin(uv.x * 12.0 + uv.y * 5.0 + t * 0.5) * 0.5 + 0.5;
		r = pow(r, 8.0);
		float sparkle = step(0.997, fract(sin(dot(floor(p / 6.0), vec2(12.9898, 78.233))) * 43758.5453 + t * 0.2));
		col = vec4(1.0, 0.93, 0.65, r * 0.18 * (1.2 - uv.y) + sparkle * 0.5);
	} else if (mode == 4) {
		// растения: пятна света сквозь листву
		float c = sin(p.x * 0.013 + t * 0.4) * sin(p.y * 0.017 + t * 0.3) + 0.4 * sin(p.x * 0.031 - t * 0.7);
		float v = distance(uv, vec2(0.5));
		col = vec4(0.75, 1.0, 0.45, smoothstep(0.5, 1.1, c) * 0.13);
		col = mix(col, vec4(0.0, 0.12, 0.02, 0.3), smoothstep(0.45, 0.9, v));
	} else {
		// обычный: мягкая виньетка
		float v = distance(uv, vec2(0.5));
		col = vec4(0.0, 0.0, 0.0, smoothstep(0.4, 0.9, v) * 0.25);
	}
	COLOR = col;
}
