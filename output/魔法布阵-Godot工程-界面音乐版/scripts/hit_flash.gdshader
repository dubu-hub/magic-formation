shader_type canvas_item;
render_mode unshaded;
void fragment() {
    COLOR.rgb = mix(COLOR.rgb, vec3(1.0, 0.985, 0.94), 0.78);
}
