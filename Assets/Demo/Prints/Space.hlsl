float4 FragSaturn(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p - Anchor() * 0.54, Axis.x * 0.53 + sin(_Clock) * 0.2);
    float r = length(q * float2(1, 3.5 + 0.8 * cos(_Clock)));
    float radius = 0.54 + _Decay * 0.54;
    float d = abs(r - radius);
    float band = Edge(d - 0.068) + Edge(abs(d - 0.107) - 0.012);
    float3 c = lerp(_Ink, _Accent, Edge(length(q) - 0.38));
    float3 ring = lerp(_Paper, _Ink, Stripe(r * 56, 0.18));
    c = lerp(c, ring, band);
    float2 f = Portrait(p);
    c = lerp(c, lerp(_Ink, _Paper, Dots(Turn(p, 0.54) * 75, f.x)), f.y);
    return Print(lerp(c, ring, band * Edge(q.y)));
}

float4 FragGlobe(float2 p : TEXCOORD0) : SV_Target
{
    float2 center = float2(Axis.x >= 0 ? -0.43 : 0.43, 0);
    float2 q = (p - center) / (0.44 + _Decay * 0.54);
    float z = 1 - dot(q, q);
    float3 n = float3(q, sqrt(saturate(z)));
    n.xy = Turn(n.xy, 0.48);
    n.yz = Turn(n.yz, 0.42 * sin(_Clock));
    float u = atan2(n.x, n.z) / Tau;
    float v = asin(clamp(n.y, -1, 1)) / Tau;
    float meridian = Stripe(u * 22 - _Clock * 1.4 - _Decay * 4, 0.085);
    float parallel = Stripe(v * 24, 0.08);
    float3 globe = lerp(_Paper, _Ink, max(meridian, parallel));
    float3 c = lerp(_Accent, globe, Edge(-z));
    float2 f = Portrait(p + float2(Anchor().x + center.x * 0.62, 0));
    float3 fg = lerp(_Ink, _Paper, Edge(0.47 - f.x));
    return Print(lerp(c, fg, f.y));
}

float4 FragRunway(float2 p : TEXCOORD0) : SV_Target
{
    float horizon = 0.12 + 0.18 * _Decay;
    float z = 0.28 / max(horizon - p.y, 0.001);
    float2 q = float2(p.x * z, z - _Clock * 0.45 - 2 * _Decay) * 5;
    float2 lines = float2(Stripe(q.x, 0.05), Stripe(q.y, 0.065));
    float fade = 1 - smoothstep(1.1, 3, z);
    float3 floorColor = lerp(_Ink, _Paper, max(lines.x, lines.y) * fade);
    float3 sky = lerp(_Accent, _Paper, smoothstep(0.08, 0.54, p.y));
    float3 bg = lerp(sky, floorColor, Edge(p.y - horizon));
    float2 f = Portrait(p);
    float3 fg = lerp(_Ink, _Accent, Edge(0.3 - f.x));
    fg = lerp(fg, _Paper, Edge(0.69 - f.x));
    return Print(lerp(bg, fg, f.y));
}

float4 FragHelix(float2 p : TEXCOORD0) : SV_Target
{
    float x = p.x - Anchor().x * 0.7;
    float phase = p.y * 15 + 1.8 * _Clock + _Decay * 4;
    float radius = 0.43 + 0.32 * _Decay;
    float2 f = Portrait(p);
    float3 c = lerp(_Paper, lerp(_Ink, _Accent, Edge(0.36 - f.x)), f.y);
    [unroll] for (int i = 0; i < 2; i++)
    {
        float a = phase + i * Tau * 0.5;
        float z = sin(a);
        float d = x - radius * cos(a);
        float w = 0.028 + 0.078 * abs(z);
        float band = Edge(abs(d) - w);
        float3 face = lerp(_Ink, _Accent, saturate(z * 0.65 + 0.5));
        face = lerp(face, _Paper, Edge(abs(d + 0.51 * w) - 0.1 * w));
        c = lerp(c, face, band * (1 - f.y * step(z, 0)));
    }
    return Print(c);
}

// Orthographic ray-box intersection in object space. The face that sets
// the latest entry time supplies the two texture axes.
float4 FragCube(float2 p : TEXCOORD0) : SV_Target
{
    float yaw = _Clock * 0.78 + 1.48 * _Decay;
    float tilt = 0.34 + sin(_Clock) * 0.23 + 0.42 * _Decay;
    float3 ro = float3(p, -2);
    float3 rd = float3(0, 0, 1);
    ro.xy = Turn(ro.xy, Axis.y * 0.2);
    ro.yz = Turn(ro.yz, tilt);
    rd.yz = Turn(rd.yz, tilt);
    ro.xz = Turn(ro.xz, yaw);
    rd.xz = Turn(rd.xz, yaw);
    float3 inv = (step(0, rd) * 2 - 1) / max(abs(rd), 0.00001);
    float3 a = (-0.284 - ro) * inv;
    float3 b = (0.284 - ro) * inv;
    float3 nearT = min(a, b);
    float3 farT = max(a, b);
    float enter = max(max(nearT.x, nearT.y), nearT.z);
    float exitT = min(min(farT.x, farT.y), farT.z);
    float3 hit = ro + rd * enter;
    float top = step(enter, nearT.y);
    float side = step(enter, nearT.x);
    float2 uv = top ? hit.xz : (side ? hit.zy : hit.xy);
    float2 f = Portrait(uv * 1.67 + float2(Anchor().x, 0));
    float3 stock = top ? _Accent : (side ? _Paper : _Ink);
    float3 ink = top ? _Paper : (side ? _Ink : _Accent);
    float3 face = lerp(stock, ink, f.y);
    face = lerp(face, top ? _Ink : _Paper, f.y * Edge(0.54 - f.x));
    face = lerp(face, _Paper, Edge(0.279 - max(abs(uv.x), abs(uv.y))));
    float3 bg = lerp(_Accent, _Ink, Stripe(dot(p, Axis) * 6 + _Clock * 0.5, 0.14));
    return Print(lerp(bg, face, Edge(enter - exitT)));
}

float4 FragOrbit(float2 p : TEXCOORD0) : SV_Target
{
    float2 f = Portrait(p);
    float3 c = lerp(_Accent, Duotone(f.x), f.y);
    [unroll] for (int i = 0; i < 7; i++)
    {
        float a = i * Tau / 7 + _Clock + 1.35 * _Decay;
        float3 position = float3(cos(a), sin(a) * 0.36, sin(a));
        float2 center = Turn(position.xy * (0.64 + _Decay * 0.25), Axis.x * 0.54);
        float2 q = (p - center) / (0.091 + 0.047 * position.z);
        float d = 1 - dot(q, q);
        float3 n = float3(q, sqrt(saturate(d)));
        float l = saturate(dot(n, float3(-0.52, 0.64, 0.54)));
        float3 ball = lerp(_Ink, _Paper, Dots(Turn(p, 0.7) * 94, l));
        c = lerp(c, ball, Edge(-d) * (1 - f.y * step(position.z, 0)));
    }
    return Print(c);
}

float4 FragSubway(float2 p : TEXCOORD0) : SV_Target
{
    float2 q = Turn(p - 0.14 * Axis, 0.11 * sin(_Clock) + _Decay * 0.74);
    float depth = max(abs(q.x) * 0.71, abs(q.y));
    float t = log2(max(depth, 0.001)) * 3 - _Clock * 1.2;
    float frame = Stripe(t, 0.24);
    float beam = Stripe((q.x + q.y) / max(depth, 0.001) * 4, 0.18);
    float3 c = lerp(_Ink, _Accent, frame);
    c = lerp(c, _Paper, beam * saturate(depth * 3));
    float2 f = Portrait(p * (1 - 0.39 * _Decay));
    float3 fg = lerp(_Accent, _Paper, Edge(0.26 - f.x));
    return Print(lerp(c, fg, f.y));
}

float4 FragPortals(float2 p : TEXCOORD0) : SV_Target
{
    float3 c = lerp(_Ink, _Accent, Canvas(p).y);
    [unroll] for (int i = -1; i <= 1; i++)
    {
        float a = _Clock * 1.4 + i * 2.1 + 2 * _Decay;
        float radius = i == 0 ? 0.427 : 0.31;
        float2 q = (p - float2(i * 0.61, 0.1 * sin(a))) / radius;
        float d = 1 - dot(q, q);
        float z = sqrt(saturate(d));
        float2 lens = q / (1 + z) * 0.68;
        lens.x *= i == 0 ? 1 : -1;
        float2 f = Portrait(lens + float2(Anchor().x, 0));
        float3 photo = lerp(i == 0 ? _Paper : _Accent, lerp(_Ink, _Paper, f.x), f.y);
        float glint = Edge(abs(length(q + 0.042) - 0.84) - 0.018) * Edge(q.x - q.y + 0.76);
        photo = lerp(photo, _Paper, glint);
        c = lerp(c, _Ink, Edge(-d - 0.042));
        c = lerp(c, photo, Edge(-d));
    }
    return Print(c);
}
