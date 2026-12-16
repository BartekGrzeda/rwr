shader_type spatial;
render_mode specular_disabled;

// The plane spans 20 m. Filter the inlay and joints at grazing angles.
void fragment() {
    vec2 p = UV * 20.0;
    vec2 edge = abs(fract(p) - 0.5);
    float seam = 0.5 - max(edge.x, edge.y);
    float aa = max(fwidth(p.x), fwidth(p.y)) * 0.5 + 0.0001;
    float tile = fract(dot(floor(p), vec2(0.37, 0.73)));
    vec3 stone = mix(vec3(0.69, 0.64, 0.57), vec3(0.81, 0.76, 0.67), tile);
    float border = max(abs(p.x - 10.0), abs(p.y - 10.0));
    if (border > 9.0) {
        stone = mix(vec3(0.24, 0.36, 0.39), vec3(0.33, 0.46, 0.48), tile);
    }
    float stripe = min(abs(border - 9.15), abs(border - 9.24));
    stone = mix(vec3(0.95, 0.66, 0.23), stone, smoothstep(0.018-aa, 0.018+aa, stripe));
    float joint = (1.0-smoothstep(0.008-aa, 0.008+aa, seam)) * (1.0-smoothstep(0.02, 0.1, aa));
    ALBEDO = mix(stone, vec3(0.40, 0.36, 0.32), joint);
    ROUGHNESS = 1.0;
}
