shader_type canvas_item;
// Поле зрения: всё за пределами радиуса вокруг героя скрыто туманом

uniform vec2 center = vec2(640.0, 360.0);
uniform vec2 res = vec2(1280.0, 720.0);
uniform float radius = 260.0;
uniform float soft = 90.0;
uniform vec4 fog_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);

void fragment() {
	vec2 p = UV * res;
	vec2 d = p - center;
	float ang = atan(d.y, d.x);
	float wob = sin(ang * 7.0 + TIME * 1.5) * 6.0 + sin(ang * 3.0 - TIME * 0.9) * 5.0;
	float a = smoothstep(radius - soft, radius + wob, length(d));
	COLOR = vec4(fog_color.rgb, fog_color.a * a);
}
