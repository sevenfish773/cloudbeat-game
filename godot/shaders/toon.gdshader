shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform vec4 base_color : source_color = vec4(0.3, 0.65, 0.8, 1.0);
void fragment() {
    ALBEDO = base_color.rgb;
    ROUGHNESS = 1.0;
}
void light() {
    float intensity = dot(NORMAL, LIGHT);
    float band = intensity > 0.55 ? 1.0 : (intensity > 0.0 ? 0.55 : 0.18);
    DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * band * ATTENUATION;
}
