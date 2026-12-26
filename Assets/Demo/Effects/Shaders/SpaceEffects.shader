Shader "Hidden/RVM/Effects/Space"
{
    Properties
    {
        _MainTex("Frame", 2D) = "black" {}
    }

HLSLINCLUDE

#include "Common.hlsl"

// Cubic B-spline weights
float4 Spline(float t)
{
    float t2 = t * t;
    float t3 = t2 * t;
    return float4(1 - 3 * t + 3 * t2 - t3, 4 - 6 * t2 + 3 * t3,
                  1 + 3 * t + 3 * t2 - 3 * t3, t3) / 6;
}

// Free-form deformation: random offsets on a lattice, blended with B-splines so
// that the warp stays smooth across cells.
float2 Lattice(float2 p, float amount)
{
    const float spacing = 0.22;
    float2 g = p / spacing;
    float2 i = floor(g);
    float4 wx = Spline(g.x - i.x);
    float4 wy = Spline(g.y - i.y);
    float2 offset = 0;
    for (int y = 0; y < 4; y++)
    {
        for (int x = 0; x < 4; x++)
        {
            float2 node = i + float2(x - 1, y - 1);
            float2 jump = Hash22(node + _Seed.xy * 13) - 0.5;
            offset += wx[x] * wy[y] * jump * amount;
        }
    }
    return p + offset;
}

// A sphere twisting about its axis and rippling, unlike the lattice
float OrbSdf(float3 q)
{
    q.xz = Rotate(q.xz, _Clock * 0.7 + q.y * 7 * _Env);
    q.yz = Rotate(q.yz, 0.5);
    float ripple = sin(q.x * 18) * sin(q.y * 18 + _Clock * 3) * sin(q.z * 18);
    return (length(q) - 0.42 + ripple * (0.012 + 0.06 * _Env)) * 0.6;
}

// Brightness of the orb where the ray through p hits it, or -1 off the orb
float OrbLight(float2 p)
{
    float3 origin = float3(0, 0, 2.5);
    float3 direction = normalize(float3(p, -2.5));
    // March only inside the bounding sphere.
    float b = dot(origin, direction);
    float h = b * b - dot(origin, origin) + 0.52 * 0.52;
    if (h < 0) return -1;

    float t = -b - sqrt(h);
    [loop]
    for (int i = 0; i < 48; i++)
    {
        float3 q = origin + direction * t;
        float d = OrbSdf(q);
        if (d < 0.001)
        {
            const float2 e = float2(0.002, -0.002);
            float3 n = normalize(e.xyy * OrbSdf(q + e.xyy) + e.yyx * OrbSdf(q + e.yyx) +
                                 e.yxy * OrbSdf(q + e.yxy) + e.xxx * OrbSdf(q + e.xxx));
            return saturate(dot(n, normalize(float3(-0.6, 0.6, 0.5))) * 0.5 + 0.55);
        }
        t += d;
        if (t > 3.2) break;
    }
    return -1;
}

// A posterized figure warping on a lattice before a halftone orb that ripples
// its own way
float4 FragLatticeOrb(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float3 color = lerp(_ColorA, _ColorB, saturate(p.y * 0.9 + 0.45));

    // One ray per dot: the light at the dot's center sizes it.
    float cell = 0.016;
    float2 node = (floor(p / cell) + 0.5) * cell;
    float2 orbit = float2((_Seed.z < 0.5 ? -0.42 : 0.42) + 0.03 * sin(_Clock), 0.07);
    float light = OrbLight(node - orbit);
    float radius = light < 0 ? cell * 0.09 : cell * 0.53 * sqrt(light);
    float3 ink = light < 0 ? lerp(color, _Ink, 0.35) : lerp(_ColorC, _Paper, smoothstep(0.75, 0.95, light));
    color = lerp(color, ink, Fill(length(p - node) - radius));

    float2 q = Lattice(p, 0.7 * _Env);
    float d = PersonDistance(q);
    color = lerp(color, _Ink, Fill(d - 0.012));
    color = lerp(color, Posterize(Tone(q), _Ink, _ColorC, _Paper), Fill(d));
    return float4(color, 1);
}

static const float3 IcoVertices[12] =
{
    float3(-1, 1.618, 0), float3(1, 1.618, 0), float3(-1, -1.618, 0), float3(1, -1.618, 0),
    float3(0, -1, 1.618), float3(0, 1, 1.618), float3(0, -1, -1.618), float3(0, 1, -1.618),
    float3(1.618, 0, -1), float3(1.618, 0, 1), float3(-1.618, 0, -1), float3(-1.618, 0, 1)
};

static const int2 IcoEdges[30] =
{
    int2(0, 11), int2(0, 5), int2(0, 1), int2(0, 7), int2(0, 10),
    int2(5, 11), int2(1, 5), int2(1, 7), int2(7, 10), int2(10, 11),
    int2(1, 9), int2(5, 9), int2(4, 5), int2(4, 11), int2(2, 11),
    int2(2, 10), int2(6, 10), int2(6, 7), int2(7, 8), int2(1, 8),
    int2(3, 9), int2(3, 4), int2(2, 3), int2(3, 6), int2(3, 8),
    int2(4, 9), int2(2, 4), int2(2, 6), int2(6, 8), int2(8, 9)
};

// A wireframe icosahedron turning around the figure, with its far edges behind
float4 FragPolyhedron(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float2 center = _Focus.zw;
    float radius = 0.4 * (1 + 0.6 * _Env);
    float spin = _Clock * 0.8 + (1 - _Env) * 2.5;
    float tilt = _Clock * 0.45 + _Seed.x * Tau;

    float2 points[12];
    float depth[12];
    for (int i = 0; i < 12; i++)
    {
        float3 v = normalize(IcoVertices[i]);
        v.xz = Rotate(v.xz, spin);
        v.yz = Rotate(v.yz, tilt);
        points[i] = center + v.xy * radius * 3 / (3 - v.z);
        depth[i] = v.z;
    }

    float back = 0;
    float front = 0;
    for (int e = 0; e < 30; e++)
    {
        int2 k = IcoEdges[e];
        float z = (depth[k.x] + depth[k.y]) * 0.5;
        float d = SdSegment(p, points[k.x], points[k.y]);
        if (z < 0) back = max(back, Fill(d - 0.003));
        else front = max(front, Fill(d - 0.004 - 0.005 * z));
    }
    for (int m = 0; m < 12; m++)
    {
        float d = length(p - points[m]) - 0.014 * (1 + 0.4 * depth[m]);
        if (depth[m] < 0) back = max(back, Fill(d));
        else front = max(front, Fill(d));
    }

    float3 color = lerp(_Ink, _Dark, saturate(p.y + 0.6));
    color = lerp(color, _Mid, back);
    float d = PersonDistance(p);
    color = lerp(color, _Ink, Fill(d - 0.014));
    color = lerp(color, Posterize(Tone(p), _Dark, _Mid, _Paper), Fill(d));
    color = lerp(color, _Light, front);
    return float4(color, 1);
}

// Signed distance to a pointy-top hexagon with the given inradius
float SdHexagon(float2 p, float inradius)
{
    p = abs(p);
    return max(p.x, dot(p, float2(0.5, 0.8660254))) - inradius;
}

// Tumbling blocks that pop up in a wave from the figure
float4 FragIsoCubes(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    const float radius = 0.09; // circumradius of the hexagons
    float2 size = float2(1.7320508, 3) * radius;
    float2 drift = float2(0, _Clock * 0.03);
    float2 s = p + drift;
    float2 a = (frac(s / size) - 0.5) * size;
    float2 b = (frac(s / size + 0.5) - 0.5) * size;
    float2 q = dot(a, a) < dot(b, b) ? a : b;
    float2 node = s - q - drift;

    float reach = length(node - _Focus.zw);
    float grow = saturate(1 - _Env * (0.6 + 1.5 * reach));
    float inradius = radius * 0.866 * grow;
    float3 top = frac(reach * 2 - _Clock * 0.6) > 0.75 ? _Paper : _Light;
    float3 face = q.y > abs(q.x) * 0.57735 ? top : q.x < 0 ? _Mid : _Dark;
    float3 color = lerp(_Ink, face, Fill(SdHexagon(q, inradius - 0.002)));

    // The edges between the faces
    float corner = radius * grow;
    float edges = min(SdSegment(q, 0, float2(0.866, 0.5) * corner),
                      min(SdSegment(q, 0, float2(-0.866, 0.5) * corner),
                          SdSegment(q, 0, float2(0, -1) * corner)));
    color = lerp(color, _Ink, Stroke(edges, 0.004) * step(0.01, grow));

    float d = PersonDistance(p);
    color = lerp(color, _Ink, Fill(d - 0.026));
    color = lerp(color, _Paper, Fill(d - 0.016));
    color = lerp(color, Posterize(Tone(p), _Ink, _ColorA, _Paper), Fill(d));
    return float4(color, 1);
}

// A corridor of turning frames rushing at the viewer, faster on the beat
float4 FragTunnel(float4 position : SV_Position,
                  float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float3 inks[3] = { _ColorA, _ColorB, _ColorC };
    float2 center = _Focus.xy * 0.5;
    float travel = _Clock * 1.4 + (1 - _Env) * 3.5;
    float first = floor(travel);
    float twist = (_Seed.x - 0.5) * 0.5 + 0.3 * _Env;

    float3 color = _Ink;
    // Largest first; each frame keeps its color as it approaches.
    for (int i = 0; i < 11; i++)
    {
        float level = i - (travel - first);
        float size = 1.6 * pow(0.75, level);
        float2 q = Rotate(p - center, twist * level + _Clock * 0.2);
        float d = SdBox(q, float2(size, size * 0.62) * 0.9) - size * 0.1;
        uint k = (uint)(first + i) % 3;
        color = lerp(color, _Ink, Fill(d));
        color = lerp(color, inks[k], Fill(d + size * 0.028));
    }

    float d = PersonDistance(p);
    color = lerp(color, _Ink, Fill(d - 0.022));
    color = lerp(color, _Paper, Fill(d - 0.012));
    color = lerp(color, Posterize(Tone(p), _Ink, _Mid, _Paper), Fill(d));
    return float4(color, 1);
}

// A kaleidoscope of the figure that winds up on the beat and keeps turning
float4 FragKaleido(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float sector = Pi / (3 + floor(_Seed.x * 3)); // 6, 8 or 10 reflections
    float angle = atan2(p.y, p.x) + _Clock * 0.25 + 1.6 * _Env;
    float mirrored = abs(frac(angle / (2 * sector) + 0.5) - 0.5) * 2 * sector;
    float len = length(p) * (1 + 0.5 * _Env);
    // The wedge looks up from the torso, toward the head.
    float heading = mirrored - sector / 2 + Pi / 2 + 0.3 * sin(_Clock * 0.7);
    float2 s = _Focus.zw + len * float2(cos(heading), sin(heading));

    float d = PersonDistance(s);
    float rings = Fill((abs(frac(len * 7 - _Clock) - 0.5) - 0.25) / 7);
    float3 color = lerp(_ColorA, _ColorB, rings);
    color = lerp(color, Posterize(Tone(s), _Ink, _ColorC, _Paper), Fill(d));
    color = lerp(color, _Ink, Stroke(d, 0.007));
    float seam = min(mirrored, sector - mirrored) * len;
    color = lerp(color, _Paper, Stroke(seam, 0.004));
    return float4(color, 1);
}

// Manga focus lines rushing in around the figure on the beat, then boiling
float4 FragSpeedLines(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float2 r = p - _Focus.xy;
    float len = length(r);
    float turns = atan2(r.y, r.x) / Tau;
    const float count = 110;
    float sector = floor(turns * count);
    float boil = floor(_Clock * 12);
    float a = Hash21(float2(sector, boil));
    float b = Hash21(float2(sector, boil + 17));

    float inner = 0.3 + 0.3 * a + 1.1 * _Env;
    float width = (0.2 + 0.7 * b) * saturate((len - inner) * 2.5);
    float across = (abs(frac(turns * count) - 0.5) - width * 0.5) * Tau * len / count;
    float3 ink = frac(sector * 0.37) < 0.3 ? _Paper : _Ink;
    float3 color = lerp(_ColorA, ink, Fill(across) * step(inner, len));

    float d = PersonDistance(p);
    color = lerp(color, _Ink, Fill(d - 0.034));
    color = lerp(color, _Paper, Fill(d - 0.022));
    color = lerp(color, Posterize(Tone(p), _Ink, _ColorB, _Paper), Fill(d));
    return float4(color, 1);
}

// A synthwave horizon: a striped sun rises behind the figure over a grid that
// rushes forward.
float4 FragHorizon(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    const float horizon = -0.12;
    float3 color = lerp(_ColorA, _Ink, saturate((p.y - horizon) * 1.5));

    // Sun, with slits that widen toward its foot
    float2 sun = float2(0, horizon + 0.25 - 0.5 * _Env);
    float cut = saturate((sun.y + 0.1 - p.y) * 3);
    float slit = (abs(frac(p.y * 22 + _Clock * 0.8) - 0.5) - (0.5 - 0.35 * cut)) / 22;
    float disc = max(length(p - sun) - 0.3, slit);
    float3 sunColor = lerp(_ColorB, _ColorC, saturate((p.y - sun.y) * 1.8 + 0.5));
    color = lerp(color, sunColor, Fill(disc) * Fill(horizon - p.y));

    // Perspective grid
    float below = horizon - p.y;
    float z = 0.12 / max(below, 1e-3);
    float2 grid = float2(p.x * z * 5, z * 2.5 + _Clock * 2 + (1 - _Env) * 3);
    float2 aa = max(fwidth(grid), 1e-4);
    float2 lines = saturate((0.045 - abs(frac(grid + 0.5) - 0.5)) / aa + 0.5);
    float grille = max(lines.x, lines.y) * saturate(below * 14);
    float3 ground = lerp(_Ink, _ColorC, grille);
    color = lerp(color, ground, Fill(-below));
    color = lerp(color, _ColorC, Stroke(below, 0.006));

    // The figure, backlit
    float d = PersonDistance(p);
    color = lerp(color, _Light, Fill(d - 0.013));
    color = lerp(color, lerp(_Ink, _Dark, Above(Tone(p), 0.5)), Fill(d));
    return float4(color, 1);
}

float SdTriangle(float2 p, float radius)
{
    const float k = 1.7320508;
    p.x = abs(p.x) - radius;
    p.y += radius / k;
    if (p.x + k * p.y > 0) p = float2(p.x - k * p.y, -k * p.x - p.y) / 2;
    p.x -= clamp(p.x, -2 * radius, 0);
    return -length(p) * sign(p.y);
}

// Memphis-style confetti: discs, rings, triangles, squares, crosses, zigzags
float SdConfetti(float2 p, int kind, float size)
{
    if (kind == 0) return length(p) - size;
    if (kind == 1) return abs(length(p) - size) - size * 0.3;
    if (kind == 2) return SdTriangle(p, size * 1.15);
    if (kind == 3) return SdBox(p, size * 0.8);
    if (kind == 4) return min(SdBox(p, float2(size, size * 0.3)), SdBox(p, float2(size * 0.3, size)));
    float wave = p.y - (abs(frac(p.x / size) - 0.5) - 0.25) * size * 1.6;
    return max(abs(wave) - size * 0.2, abs(p.x) - size * 1.4);
}

// Confetti pops in and turns around a halftone figure.
float4 FragConfetti(float4 position : SV_Position,
                    float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    const float spacing = 0.15;
    float2 g = (p + float2(_Clock * 0.025, 0)) / spacing;
    float2 index = floor(g);
    float h = Hash21(index + _Seed.xy * 57);
    float2 jitter = (Hash22(index + _Seed.zw * 31) - 0.5) * 0.35;
    float2 local = (g - index - 0.5 - jitter) * spacing;
    float2 q = Rotate(local, _Clock * (h - 0.5) * 3 + h * Tau);
    float size = 0.036 * saturate(1 - _Env * (0.5 + 1.5 * h));
    int kind = (int)(Hash21(index + 7.7) * 6);

    float3 inks[4] = { _ColorB, _ColorC, _Paper, _Ink };
    int k = (int)(Hash21(index + 3.1) * 4);
    float shape = Fill(SdConfetti(q, kind, size)) * step(0.001, size);
    float3 color = lerp(_ColorA, inks[k], shape);

    float d = PersonDistance(p);
    float cell = 0.011;
    float ink = 0;
    for (int i = 0; i < 4; i++)
    {
        float2 spot = DotCenter(p, cell, Pi / 12, i);
        ink = max(ink, HalftoneDot(p, spot, cell, 1.05 - 1.1 * Tone(spot)));
    }
    color = lerp(color, _Ink, Fill(d - 0.026));
    color = lerp(color, _Paper, Fill(d - 0.017));
    color = lerp(color, lerp(_Paper, _Dark, ink), Fill(d));
    return float4(color, 1);
}

// A spiral spins behind the figure, which unwinds from a twist on the beat.
float4 FragSwirl(float4 position : SV_Position,
                 float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ScreenPoint(texCoord);
    float2 center = _Focus.zw;
    float2 r = p - center;
    float len = max(length(r), 0.01);
    float turns = atan2(r.y, r.x) / Tau;
    float pitch = 5 + 14 * _Env;
    float spiral = turns * 10 + len * pitch - _Clock * 1.5;
    float band = (abs(frac(spiral) - 0.5) - 0.25) / length(float2(10 / (Tau * len), pitch));
    float3 color = lerp(_ColorA, _ColorB, Fill(band));

    float2 q = center + Rotate(r, 5 * _Env * exp(-len * 3));
    float d = PersonDistance(q);
    color = lerp(color, _Paper, Fill(d - 0.03));
    color = lerp(color, _Ink, Fill(d - 0.016));
    float3 fill = lerp(_ColorC, _Light, saturate(q.y - center.y + 0.5));
    color = lerp(color, Posterize(Tone(q), _Ink, fill, _Paper), Fill(d));
    return float4(color, 1);
}

ENDHLSL

    SubShader
    {
        Tags { "RenderType" = "Opaque" "RenderPipeline" = "UniversalPipeline" }
        ZTest Always
        ZWrite Off
        Cull Off

        Pass
        {
            Name "LatticeOrb"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragLatticeOrb
            ENDHLSL
        }

        Pass
        {
            Name "Polyhedron"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragPolyhedron
            ENDHLSL
        }

        Pass
        {
            Name "IsoCubes"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragIsoCubes
            ENDHLSL
        }

        Pass
        {
            Name "Tunnel"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragTunnel
            ENDHLSL
        }

        Pass
        {
            Name "Kaleido"
            Tags { "Framing" = "Tight" }
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragKaleido
            ENDHLSL
        }

        Pass
        {
            Name "SpeedLines"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSpeedLines
            ENDHLSL
        }

        Pass
        {
            Name "Horizon"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragHorizon
            ENDHLSL
        }

        Pass
        {
            Name "Confetti"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragConfetti
            ENDHLSL
        }

        Pass
        {
            Name "Swirl"
            HLSLPROGRAM
            #pragma vertex VertEffect
            #pragma fragment FragSwirl
            ENDHLSL
        }
    }
}
