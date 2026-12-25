float4 _Hands;

float2 Hand(float2 sourceUV)
{
    float2 q = (sourceUV - _Crop.xy) / _Crop.zw;
    return clamp(q, -0.46, 0.46) * float2(Aspect, 1);
}

float Segment(float2 p, float2 a, float2 b)
{
    float2 axis = b - a;
    float t = saturate(dot(p - a, axis) / max(0.00001, dot(axis, axis)));
    return length(p - a - axis * t);
}

float4 FragClap(float2 p : TEXCOORD0) : SV_Target
{
    float a = length(p - Hand(_Hands.xy));
    float b = length(p - Hand(_Hands.zw));
    float t = _Clock * 0.12 + Rise * 0.31;
    float x = Stripe(4.5 * (a - t), 0.47);
    float y = Stripe(4.5 * (b - t), 0.47);
    float3 c = lerp(_Paper, _Accent, abs(x - y));
    float2 f = Portrait(p);
    c = lerp(c, lerp(_Ink, _Paper, Edge(0.59 - f.x)), f.y);
    return Print(lerp(c, _Accent, Edge(min(a, b) - 0.044 - _Decay * 0.1)));
}

float4 FragString(float2 p : TEXCOORD0) : SV_Target
{
    float2 a = Hand(_Hands.xy);
    float2 b = Hand(_Hands.zw);
    float2 axis = (b - a) / max(length(b - a), 0.001);
    float2 q = Project(p - a, axis);
    float t = saturate(q.x / max(length(b - a), 0.001));
    float end = max(-q.x, q.x - length(b - a));
    float3 c = lerp(_Ink, _Accent, Mask(p));
    [unroll] for (int i = -2; i <= 2; i++)
    {
        float wave = sin(t * Tau * 2 + _Clock * 5 + i);
        float y = sin(t * Tau * 0.5) * (wave * (0.058 + 0.28 * _Decay) + i * 0.045);
        float d = max(end, abs(q.y - y) - 0.007);
        c = lerp(c, _Paper, Edge(d));
    }
    float d = min(length(p - a), length(p - b));
    c = lerp(c, _Paper, Edge(d - 0.052));
    return Print(lerp(c, _Ink, Edge(d - 0.02)));
}

float4 FragMobile(float2 p : TEXCOORD0) : SV_Target
{
    float2 a = Hand(_Hands.xy);
    float2 b = Hand(_Hands.zw);
    float2 h = Anchor();
    float d = min(Segment(p, h, a), Segment(p, h, b));
    d = min(d, Segment(p, a, b));
    float2 f = Portrait(p);
    float3 c = lerp(_Paper, Duotone(f.x), f.y);
    c = lerp(c, _Ink, Edge(d - 0.009));
    float angle = 0.74 * _Clock + _Decay * 2;
    float square = Box(Turn(p - a, angle), 0.071 + 0.12 * _Decay);
    float disk = length(p - b) - 0.114 - 0.23 * _Decay;
    c = lerp(c, _Accent, Edge(min(square, disk)));
    return Print(lerp(c, _Ink, Edge(abs(length(p - h) - 0.104) - 0.014)));
}

float Star(float2 p, float rays, float angle)
{
    float k = atan2(p.y, p.x) / Tau + angle;
    float r = 0.48 + abs(Saw(k * rays));
    return length(p) - r;
}

float4 FragSpark(float2 p : TEXCOORD0) : SV_Target
{
    float2 f = Portrait(p);
    float3 c = lerp(_Accent, lerp(_Ink, _Paper, Edge(0.48 - f.x)), f.y);
    float size = 0.21 + _Decay * 0.46;
    float a = Star((p - Hand(_Hands.xy)) / size, 12, _Clock * 0.056);
    float b = Star((p - Hand(_Hands.zw)) / size, 8, -_Clock * 0.108);
    float d = min(a, b);
    c = lerp(c, _Ink, Edge(d - 0.05));
    c = lerp(c, _Paper, Edge(d));
    return Print(lerp(c, _Accent, Edge(d + 0.38)));
}

float4 FragSearchlight(float2 p : TEXCOORD0) : SV_Target
{
    float2 a = Hand(_Hands.xy);
    float2 b = Hand(_Hands.zw);
    float2 foot = float2(0.61, -0.58);
    float2 u = normalize(a - foot);
    float2 v = normalize(b - float2(-foot.x, foot.y));
    float2 s = Project(p - a, u);
    float2 t = Project(p - b, v);
    float w = 0.088 + 0.15 * _Decay + 0.025 * sin(_Clock * 4);
    float beamA = Edge(abs(s.y) - w * max(0, s.x + length(a - foot)));
    float beamB = Edge(abs(t.y) - w * max(0, t.x + length(b + float2(0.61, 0.58))));
    float3 c = lerp(_Ink, _Accent, max(beamA, beamB));
    c = lerp(c, _Paper, beamA * beamB);
    float2 f = Portrait(p);
    float3 fg = lerp(_Paper, _Ink, max(beamA, beamB) * Edge(f.x - 0.56));
    return Print(lerp(c, fg, f.y));
}

float4 FragElasticBand(float2 p : TEXCOORD0) : SV_Target
{
    float2 a = Hand(_Hands.xy);
    float2 b = Hand(_Hands.zw);
    float d = Segment(p, a, b);
    float stepSize = 0.074 + _Decay * 0.19;
    float phase = d / stepSize - _Clock;
    float3 c = lerp(_Paper, _Ink, Stripe(phase, 0.3));
    float2 f = Portrait(p);
    c = lerp(c, lerp(_Ink, _Accent, Edge(0.32 - f.x)), f.y);
    c = lerp(c, _Paper, Edge(d - 0.035));
    return Print(lerp(c, _Accent, Edge(d - 0.019)));
}

float4 FragGravity(float2 p : TEXCOORD0) : SV_Target
{
    float2 a = p - Hand(_Hands.xy);
    float2 b = p - Hand(_Hands.zw);
    float h = 8 - 5 * _Decay;
    float2 force = a * exp(-h * length(a)) + b * exp(-h * length(b));
    float2 q = p - force * (1.2 + 0.32 * sin(_Clock * 4));
    float grid = max(Stripe(q.x * 11, 0.061), Stripe(q.y * 11, 0.061));
    float3 c = lerp(_Ink, _Paper, grid);
    float2 f = Portrait(q);
    return Print(lerp(c, lerp(_Accent, _Paper, Edge(0.58 - f.x)), f.y));
}

float4 FragTargets(float2 p : TEXCOORD0) : SV_Target
{
    float2 a = p - Hand(_Hands.xy);
    float2 b = p - Hand(_Hands.zw);
    float2 q = length(a) < length(b) ? a : b;
    float r = length(q);
    float k = atan2(q.y, q.x) / Tau;
    float radius = 0.139 + 0.33 * _Decay;
    float ring = Edge(abs(r - radius) - 0.005);
    float ticks = Stripe(k * 32 + _Clock * 1.6, 0.21);
    float scale = Edge(abs(r - radius * 0.81) - 0.015) * ticks;
    float guide = Edge(min(min(abs(a.x), abs(a.y)), min(abs(b.x), abs(b.y))) - 0.0016);
    float2 f = Portrait(p);
    float3 c = lerp(_Ink, Duotone(f.x), f.y);
    c = lerp(c, _Accent, max(guide, max(ring, scale)));
    return Print(lerp(c, _Paper, Edge(r - 0.016)));
}
