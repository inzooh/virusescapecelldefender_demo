shader_type canvas_item;

uniform float time_scale = 0.6;
uniform float cell_density = 8.0;
uniform float pulse_strength = 0.4;

uniform vec4 bg_color : source_color = vec4(0.05, 0.1, 0.08, 1.0);
uniform vec4 cell_color : source_color = vec4(0.2, 0.9, 0.6, 1.0);
uniform vec4 virus_color : source_color = vec4(0.9, 0.3, 0.3, 1.0);

float random(vec2 st){
    return fract(sin(dot(st.xy, vec2(12.9898,78.233))) * 43758.5453123);
}

float noise(vec2 st){
    vec2 i = floor(st);
    vec2 f = fract(st);

    float a = random(i);
    float b = random(i + vec2(1.0, 0.0));
    float c = random(i + vec2(0.0, 1.0));
    float d = random(i + vec2(1.0, 1.0));

    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(a, b, u.x) +
           (c - a) * u.y * (1.0 - u.x) +
           (d - b) * u.x * u.y;
}

void fragment(){
    vec2 uv = UV * cell_density;
    float t = TIME * time_scale;

    // Gerakan cair
    uv += vec2(
        noise(uv + t),
        noise(uv - t)
    ) * 0.5;

    // Bentuk sel
    float cell = noise(uv);
    float pulse = sin(t + cell * 6.283) * pulse_strength;

    float cell_mask = smoothstep(0.4, 0.6, cell + pulse);

    // Virus spot (lebih tajam & kontras)
    float virus = smoothstep(0.75, 0.85, noise(uv * 1.8 + 12.0));

    vec4 color = bg_color;
    color = mix(color, cell_color, cell_mask * 0.8);
    color = mix(color, virus_color, virus * 0.9);

    COLOR = color;
}
