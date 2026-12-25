UNITY_DECLARE_TEX2DARRAY(_History);
float3 _Ring;

float2 Past(float2 p, float delay)
{
    float age = clamp(round(delay), 0, _Ring.y);
    float layer = fmod(_Ring.x + _Ring.z - age, _Ring.z);
    float2 uv = Source(p);
    float4 c = UNITY_SAMPLE_TEX2DARRAY(_History, float3(uv, layer));
    float inside = all(abs(uv - 0.5) <= 0.5);
    return float2(Lightness(c.rgb), Cut(c.a) * inside);
}

float4 FragAfterimage(float2 p : TEXCOORD0) : SV_Target
{
    float2 stepUV = Turn(Axis, sin(_Clock) * 0.2) * (0.073 + 0.12 * _Decay);
    float3 c = _Paper;
    [unroll] for (int i = 4; i >= 1; i--)
    {
        float m = Past(p - stepUV * i, i * 2 - 1).y;
        c = lerp(c, i % 2 == 0 ? _Accent : _Ink, m);
    }
    float2 f = Portrait(p);
    return Print(lerp(c, lerp(_Paper, _Accent, Edge(f.x - 0.4)), f.y));
}

float4 FragChronograph(float2 p : TEXCOORD0) : SV_Target
{
    float band = floor(Canvas(p).x * _Ring.z);
    float phase = band / _Ring.z;
    float delay = Axis.x > 0 ? band : _Ring.z - band - 1;
    float2 q = p + float2(0, sin(phase * Tau + _Clock) * (0.042 + _Decay * 0.47));
    float2 f = Past(q, delay);
    float3 bg = lerp(_Paper, _Accent, phase);
    float3 fg = lerp(_Ink, _Paper, Edge(0.54 - f.x));
    return Print(lerp(bg, fg, f.y));
}

float4 FragParade(float2 p : TEXCOORD0) : SV_Target
{
    float lane = round(p.x / 0.36);
    float2 q = float2(p.x - lane * 0.36, p.y);
    float swing = sin(lane + _Clock * 2);
    q.y += swing * (0.05 + 0.53 * _Decay);
    float2 f = Past(q + float2(Anchor().x, 0), (lane + 2) * 1.75);
    float flag = frac(lane * 0.5) * 2;
    float3 bg = lerp(_Accent, _Ink, flag);
    float3 fg = lerp(_Ink, _Accent, flag);
    return Print(lerp(bg, lerp(fg, _Paper, Edge(0.37 - f.x)), f.y));
}

float4 FragDifference(float2 p : TEXCOORD0) : SV_Target
{
    float2 f = Portrait(p);
    float2 a = Past(p + Axis * (0.016 + _Decay * 0.35), 6);
    float same = min(f.y, a.y);
    float changed = smoothstep(0.07, 0.19, abs(f.x - a.x));
    float3 c = lerp(_Ink, _Accent, max(f.y, a.y));
    float3 overlap = lerp(_Ink, _Paper, max(changed, Stripe(p.y * 55 + _Clock, f.x)));
    return Print(lerp(c, overlap, same));
}

float4 FragSlitScan(float2 p : TEXCOORD0) : SV_Target
{
    float y = dot(p, Axis);
    float t = 0.5 + 0.5 * sin(y * (7 + 26 * _Decay) + _Clock * 4);
    float2 q = p + Perp(Axis) * (t - 0.5) * (0.09 + 0.52 * _Decay);
    float2 f = Past(q, t * (_Ring.z - 1));
    float3 bg = lerp(_Ink, _Accent, step(0.5, t));
    float3 fg = lerp(_Paper, _Accent, Edge(f.x - 0.23) * step(t, 0.5));
    return Print(lerp(bg, fg, f.y));
}

float4 FragEchoChamber(float2 p : TEXCOORD0) : SV_Target
{
    float3 c = _Ink;
    float2 q = p - Anchor();
    [unroll] for (int i = 3; i >= 1; i--)
    {
        float a = i * (0.09 * sin(_Clock * 2) + 0.28 * _Decay);
        float2 uv = Turn(q, a) / (1 + i * 0.54) + Anchor();
        float m = Past(uv, i * 2).y;
        c = lerp(c, i == 2 ? _Accent : _Paper, m);
    }
    float2 f = Portrait(p);
    return Print(lerp(c, lerp(_Ink, _Accent, Edge(0.48 - f.x)), f.y));
}

float4 FragBlink(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Canvas(p) * 2;
    float2 cell = floor(q);
    float2 uv = (frac(q) - 0.5) * float2(Aspect, 1);
    float parity = abs(cell.x - cell.y);
    float delay = cell.y * 4 + cell.x * 3;
    uv.x += (2 * parity - 1) * 0.62 * _Decay;
    float2 f = Past(uv, delay);
    float3 bg = lerp(_Paper, _Ink, parity);
    float3 fg = lerp(_Ink, _Paper, parity);
    float dots = Dots(Turn(p, 0.4 * parity) * 93, f.x + 0.04 * sin(_Clock * 6));
    return Print(lerp(bg, lerp(fg, _Accent, dots), f.y));
}

float4 FragUndertow(float2 p : TEXCOORD0) : SV_Target
{
    float surface = -0.12 + sin(p.x * 9 + _Clock * 3) * 0.019 + _Decay * 0.27;
    float depth = surface - p.y;
    float2 q = float2(p.x, surface + depth);
    q.x += sin(p.y * 93 + _Clock * 6) * (0.011 + depth * 0.076);
    float2 echo = Past(q, depth * 16);
    float lines = Stripe(p.y * 65 + _Clock, 0.38);
    float3 reflection = lerp(_Ink, lerp(_Paper, _Accent, lines), echo.y);
    float2 f = Portrait(p);
    float3 top = lerp(_Paper, lerp(_Ink, _Accent, Edge(0.55 - f.x)), f.y);
    return Print(lerp(top, reflection, Edge(-depth)));
}
