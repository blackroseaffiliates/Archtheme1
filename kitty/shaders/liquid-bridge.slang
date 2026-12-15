#language slang 2026
import kitty_custom_shader_types;

float2 center_px(float4 edges, float2 dims) {
    return float2(edges.x + edges.y, edges.z + edges.w) * dims * 0.5;
}

public float4 fragment_main(float4 color, KittyTextures t, KittyCustomShaderData d) {
    const float pause = 0.08;
    const float settle = 0.21;
    float age = d.cursor_trail_history_age[0].x;
    if (age < 0.0 || age >= pause + settle) return color;
    float2 dims = max(float2(d.viewport_size_pixels) * t.viewport.zw, float2(1.0));
    float4 current = d.cursor_trail_history_to[0];
    float2 head = center_px(current, dims);
    float2 p = t.pos * dims;
    if (abs(p.x - head.x) > 162.0 || abs(p.y - head.y) > 32.0) return color;

    // Join recent same-line cursor moves; avoid streaks across line wraps and panes.
    float2 origin = center_px(d.cursor_trail_history_from[0], dims);
    float prev_age = age;
    if (abs(origin.y - head.y) > 3.0 || abs(origin.x - head.x) > 160.0) return color;
    for (int i = 1; i < 8; i++) {
        float older = d.cursor_trail_history_age[i / 4][i % 4];
        if (older < 0.0 || older - prev_age > 0.095) break;
        float2 candidate = center_px(d.cursor_trail_history_from[i], dims);
        if (abs(candidate.y - head.y) > 3.0 || abs(candidate.x - head.x) > 160.0) break;
        origin = candidate;
        prev_age = older;
    }

    // There is no physical key-up uniform. A pause in motion triggers the spring.
    float progress = saturate((age - pause) / settle);
    float spring = saturate(exp(-5.4 * progress) * cos(progress * 5.8));
    float tail = lerp(head.x, origin.x, spring);
    float span = abs(head.x - tail);
    if (span < 1.0) return color;
    float along = saturate((p.x - tail) / (head.x - tail));
    float reach = abs(p.x - lerp(tail, head.x, along));
    float cell_height = abs(current.z - current.w) * dims.y;
    float radius = max(1.0, cell_height * (0.16 + 0.19 * abs(2.0 * along - 1.0)));
    float coverage = 1.0 - smoothstep(radius - 0.55, radius + 0.55, length(float2(reach, p.y - head.y)));
    // Keep the real cursor and its inverse glyph untouched.
    if (t.pos.x >= current.x && t.pos.x <= current.y && t.pos.y <= current.z && t.pos.y >= current.w)
        return color;
    float opacity = coverage * (1.0 - progress) * (0.26 + 0.30 * along);
    return float4(lerp(color.rgb, d.cursor_color.rgb, opacity), color.a);
}
