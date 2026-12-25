#ifndef EXMOD_EFFECT_SOLID_INCLUDED
#define EXMOD_EFFECT_SOLID_INCLUDED

// Effects that combine the subject with 3D shapes

// Blends the key colors with the weights that the renderer put in the texture.
float3 SolidColor(float3 back, float4 solid)
{
    float3 paint = Key0 * solid.x + Key1 * solid.y + Key2 * solid.z;
    return lerp(back, paint, solid.w);
}

float3 SolidDots(float2 p, float4 solid, float3 light, float3 dark, float pitch)
{
    return lerp(light, dark, Dots(p, 1.08 - solid.x, pitch, 0.5));
}

// Posterized subject on a bending lattice in front of a deformed sphere
float4 FragLatticeSphere(float4 position : SV_Position,
                         float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float4 solid = SolidSample(p);
    float3 color = lerp(Key0, SolidDots(p, solid, Key2, Ink, 0.02), solid.w);

    float2 warp = Noise2(p * RandRange(0, 2, 4) + 8, 10) * (0.45 * Hit(4.5));
    warp += Noise2(p * 3 + _Beat.y * 0.3, 20) * 0.012;
    float2 q = p + warp;
    float d = PersonDistance(q);
    color = lerp(color, Ink, Fill(d - 0.008));
    color = lerp(color, Poster(PersonTone(q).x, Ink, Key1, Paper), Fill(d));
    return float4(color, 1);
}

// A wobbling hoop that passes both behind and in front of the subject
float4 FragOrbitHoop(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float4 solid = SolidSample(p);
    float3 hoop = SolidDots(p, solid, Key2, Ink, 0.016);

    float3 color = VividMix(Key0, Key1, saturate(p.y + 0.5 + 0.8 * Hit(4)));
    color = lerp(color, hoop, solid.w);
    float d = PersonDistance(p);
    float dots = Dots(p, 1.1 - PersonTone(p).x, 0.013, 0.2);
    color = lerp(color, lerp(Paper, Ink, dots), Fill(d));
    return float4(lerp(color, hoop, solid.w * solid.y), 1);
}

// Three-color cube twisting back into shape
float4 FragTwistCube(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float3 back = lerp(Paper, Ink, Stripes(p.y + _Beat.y * 0.03, 0.04, 0.5 * Rise(4)));
    float3 color = SolidColor(back, SolidSample(p));

    float2 q = p + float2(RandSign(0) * 0.8 * Hit(6), 0);
    float d = PersonDistance(q);
    float dots = Dots(q, 1.1 - PersonTone(q).x, 0.014, 0.6);
    color = lerp(color, Ink, Fill(d - 0.012));
    return float4(lerp(color, lerp(Paper, Ink, dots), Fill(d)), 1);
}

// Tumbling three-color cubes
float4 FragCubeStorm(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float glow = length(p - _Focus.xy) - 0.75 * Rise(4);
    float3 color = lerp(Ink, Paper, Fill(glow));
    color = SolidColor(color, SolidSample(p));

    float d = PersonDistance(p);
    float2 tone = PersonTone(p);

    // One outline for the ink background and another for the paper disc
    color = lerp(color, Paper, Fill(d - 0.02));
    color = lerp(color, Ink, Fill(d - 0.008));
    return float4(lerp(color, Poster(tone.x, Ink, Key1, Paper), Fill(d)), 1);
}

// Halftone balls floating around the subject
float4 FragBallPit(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float4 solid = SolidSample(p);
    float3 ball = lerp(Key1, Key2, Dots(p, 1.1 - solid.x * 1.1, 0.018, 0.4));
    ball = lerp(ball, Ink, Above(solid.z, 0.8));

    float3 color = lerp(Key0, ball, solid.w);
    float d = PersonDistance(p);
    float2 tone = PersonTone(p);
    color = lerp(color, Ink, Fill(d - 0.009));
    float3 figure = lerp(Paper, Ink, max(Above(-tone.x, -0.42), Lines(tone.y)));
    color = lerp(color, figure, Fill(d));
    return float4(lerp(color, ball, solid.w * solid.y), 1);
}

// Candy-striped knot
float4 FragCandyKnot(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);

    // The rings grow in width. Fading them in went through a flat gray.
    float rings = Stripes(length(p) - _Beat.y * 0.03, 0.06, 0.3 * Rise(3));
    float4 solid = SolidSample(p);
    float4 shadow = SolidSample(p + float2(-0.03, 0.03));
    float3 color = lerp(Paper, Ink, max(rings, shadow.w));
    color = SolidColor(color, solid);

    float d = PersonDistance(p);
    float tone = PersonTone(p).x;
    float lines = LineScreen(p, 1.15 - tone * 1.2, 0.013, 0.6);
    color = lerp(color, Ink, Fill(d - 0.012));
    return float4(lerp(color, lerp(Paper, Ink, lines), Fill(d)), 1);
}

#endif
