shader_type canvas_item;
// De letters van het logo: van crème naar goud, met een harde glans in het midden

uniform float top = -110.0;
uniform float bottom = 0.0;
varying float height;

void vertex() {
	height = (VERTEX.y - top) / (bottom - top);
}

void fragment() {
	vec3 color = height < 0.52 ? mix(vec3(1.0, 0.97, 0.86), vec3(1.0, 0.82, 0.36), height / 0.52)
		: mix(vec3(0.93, 0.5, 0.13), vec3(1.0, 0.77, 0.3), (height - 0.52) / 0.48);
	COLOR.rgb = color * COLOR.rgb;
}
