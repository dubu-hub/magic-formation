shader_type canvas_item;

// Keep the print's four-stop gold across a whole line, not each glyph's atlas UV.
uniform vec2 text_bounds = vec2(16.0, 60.0);
varying float line_y;

void vertex() {
	line_y = (VERTEX.y - text_bounds.x) / text_bounds.y;
}

void fragment() {
	vec3 gold = mix(vec3(1.0, 0.97, 0.83), vec3(1.0, 0.875, 0.63), smoothstep(0.0, 0.4, line_y));
	gold = mix(gold, vec3(0.94, 0.725, 0.40), smoothstep(0.4, 0.65, line_y));
	gold = mix(gold, vec3(1.0, 0.885, 0.61), smoothstep(0.65, 1.0, line_y));
	COLOR.rgb *= gold;
}
