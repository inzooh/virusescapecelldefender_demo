shader_type canvas_item;

uniform float time_scale = 0.25;
uniform float density = 5.0;
uniform float pulse_strength = 0.15;

uniform vec4 bg_color : source_color = vec4(0.03, 0.06, 0.07, 1.0);
uniform vec4 cell_color : source_color = vec4(0.2, 0.7, 0.6, 1.0);

float rand(vec2 p){
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p){
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);

    return mix(
        mix(rand(i), rand(i + vec2(1.0, 0.0)), u.x),
        mix(rand(i + vec2(0.0, 1.0)), rand(i + vec2(1.0, 1.0)), u.x),
        u.y
    );
}

void fragment(){
    vec2 uv = UV * density;
    float t = TIME * time_scale;

    uv += vec2(
        noise(uv + t),
        noise(uv - t)
    ) * 0.3;

    float n = noise(uv);
    float pulse = sin(t + n * 6.28) * pulse_strength;

    float mask = smoothstep(0.45, 0.65, n + pulse);

    vec4 color = mix(bg_color, cell_color, mask * 0.7);
    COLOR = color;
}
