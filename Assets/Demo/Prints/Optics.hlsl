float4 FragFresnel(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = p - 0.19 * Axis;
    float r = length(q);
    float tick = r * 14 - _Clock * 1.25;
    float offset = Saw(tick) * (0.074 + 0.31 * _Decay);
    float2 f = Portrait(p + q * offset / max(0.002, r));
    float3 bg = lerp(_Paper, _Accent, frac(tick + 0.5));
    return Print(lerp(bg, lerp(_Ink, _Paper, Edge(0.49 - f.x)), f.y));
}

float4 FragCheckmate(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, Axis.y * 0.6);
    q *= 1 + (0.36 + _Decay * 2.2) * dot(q, q);
    q += float2(0.07, 0.04) * _Clock;
    float2 cells = sin(q * 20);
    float tile = Edge(cells.x * cells.y);
    float3 bg = lerp(_Ink, _Paper, tile);
    float2 f = Portrait(p * (0.93 + 0.16 * sin(5 * length(p) + _Clock)));
    float3 fg = lerp(_Accent, _Ink, Edge(f.x - 0.24) * tile);
    return Print(lerp(bg, fg, f.y));
}

float4 FragPinwheel(float2 p : TEXCOORD0) : SV_Target
{
    float a = atan2(p.y, p.x) / Tau + 0.025 * _Clock;
    float r = length(p);
    float v = Saw(a * 8 + 0.28 * _Decay);
    float angle = abs(v) * Tau / 8;
    float2 q = float2(sin(angle), cos(angle)) * r;
    q -= float2(0.11, 0.34 + 0.16 * _Decay);
    float2 f = Portrait(q * 1.4 + Anchor());
    float3 bg = lerp(_Accent, _Paper, Stripe(r * 5 - _Clock, 0.42));
    float3 fg = Poster(f.x);
    return Print(lerp(bg, fg, f.y));
}

float4 FragMoire(float2 p : TEXCOORD0) : SV_Target
{
    float2 center = Axis * (0.054 + _Decay * 0.46);
    float a = Stripe(length(p + center) * 48 - _Clock * 0.7, 0.48);
    float b = Stripe(length(p - center) * 47 + _Clock * 0.7, 0.48);
    float3 bg = lerp(_Ink, _Paper, abs(a - b));
    float2 f = Portrait(p);
    float3 fg = lerp(_Accent, _Ink, Dots(Turn(p, 0.52) * 63, 0.61 * (1 - f.x)));
    return Print(lerp(bg, fg, f.y));
}

float4 FragVortex(float2 p : TEXCOORD0) : SV_Target
{
    float r = length(p);
    float a = atan2(p.y, p.x) / Tau;
    float spiral = Stripe(5 * a + r * 6.5 - _Clock, 0.65 - r * 0.45);
    float3 bg = lerp(_Accent, _Paper, spiral);
    float angle = (1 - smoothstep(0, 0.9, r)) * (_Decay * 3.5 + 0.26 * sin(_Clock * 3));
    float2 f = Portrait(Turn(p, angle));
    return Print(lerp(bg, lerp(_Ink, _Paper, Edge(0.58 - f.x)), f.y));
}

float4 FragPrism(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Project(p, Axis);
    float u = q.x * 7 + _Clock * 0.25;
    float v = frac(u);
    float facet = abs(v * 2 - 1);
    float2 f = Portrait(p + Axis * ((facet - 0.5) * (0.064 + 0.32 * _Decay)));
    float3 bg = lerp(_Accent, _Ink, v);
    float3 fg = lerp(_Paper, _Ink, saturate(0.77 - f.x + 0.39 * facet));
    return Print(lerp(bg, fg, f.y));
}

float4 FragSlalom(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p, Axis.y * 0.7);
    float bend = sin(q.y * 15 + _Clock * 3);
    float x = q.x + 0.11 * bend;
    float3 bg = lerp(_Ink, _Accent, Stripe(x * 11, 0.5));
    float3 fg = lerp(_Paper, _Ink, Stripe((x - 0.045) * 11, 0.25));
    float m = Mask(p - float2(bend, 0) * (0.29 * _Decay + 0.022));
    return Print(lerp(bg, fg, m));
}

float4 FragHourglass(float2 p : TEXCOORD0) : SV_Target
{
    float h = p.y + sin(_Clock * 2) * 0.11;
    float squeeze = 0.55 + 0.42 * _Decay;
    float2 q = float2(p.x / (1 - squeeze * exp(-h * h * 21)), p.y);
    float bands = Stripe(q.x * 6, 0.36);
    float3 bg = lerp(_Paper, _Accent, bands);
    float2 f = Portrait(q);
    return Print(lerp(bg, lerp(_Ink, _Accent, Edge(0.62 - f.x)), f.y));
}
