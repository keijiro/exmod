#ifndef EXMOD_EFFECT_SILHOUETTE_INCLUDED
#define EXMOD_EFFECT_SILHOUETTE_INCLUDED

// Effects that multiply or extend the outline of the subject

// Black and white halftone over a color silhouette that slides in from a side.
// The background stripes grow from nothing.
float4 FragSlideShadow(float4 position : SV_Position,
                       float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float pitch = RandRange(0, 0.07, 0.16);
    float x = dot(p, Direction(Rand(1) * PI)) + _Beat.y * pitch * 0.5;
    float3 color = lerp(Key0, Key1, Stripes(x, pitch, 0.5 * Rise(4.5)));

    float side = RandSign(2);
    float2 slide = float2(side * (0.09 + 1.6 * Hit(6)), 0.012 * sin(_Beat.y * PI));
    color = lerp(color, Key2, Fill(PersonDistance(p - slide)));

    float dots = Dots(p, 1.05 - PersonTone(p).x, 0.014, 0.7);
    color = lerp(color, lerp(Paper, Ink, dots), Fill(PersonDistance(p)));
    return float4(color, 1);
}

// Contour bands that keep radiating from the silhouette
float4 FragContourRings(float4 position : SV_Position,
                        float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float d = PersonDistance(p);
    float width = RandRange(0, 0.05, 0.1) * lerp(0.15, 1, Rise(5));
    float3 color = KeyBands(d / width - _Beat.y - 3 * Rise(4), width);

    float tone = PersonTone(p).x;
    float3 figure = Poster(tone, Ink, Ink, Paper);
    figure = lerp(figure, Ink, Dots(p, 1.25 - tone, 0.016, 0.4));
    color = lerp(color, Ink, Fill(d - 0.008));
    color = lerp(color, figure, Fill(d));
    return float4(color, 1);
}

// A fan of silhouettes that springs out from behind the subject
float4 FragEchoStack(float4 position : SV_Position,
                     float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    // Upward or sideways, as the bottom of the subject is often out of the frame
    float2 dir = Direction(RandRange(0, -0.1, 1.1) * PI + sin(_Beat.y * PI / 2) * 0.2);
    float gap = RandRange(1, 0.045, 0.08) * Rise(4.5);
    float chase = floor(_Beat.y * 2);

    bool dark = Rand(2) < 0.5;
    float3 color = dark ? Ink : Paper;
    for (int i = 10; i > 0; i--)
    {
        float d = PersonDistance(p - dir * gap * i);
        color = lerp(color, KeyAt(i - chase), Fill(d));
    }

    float d = PersonDistance(p);
    float dots = Dots(p, 1.1 - PersonTone(p).x, 0.014, 0.7);

    // Dark hair would merge with the ink background without an outline.
    color = lerp(color, dark ? Paper : Ink, Fill(d - 0.008));
    color = lerp(color, lerp(Paper, Ink, dots), Fill(d));
    return float4(color, 1);
}

// Enlarged silhouettes that zoom outward forever, twisted by the beat
float4 FragZoomTunnel(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float phase = _Beat.y * 0.5 + 2.5 * Rise(4);
    float shift = frac(phase);
    float index = floor(phase);
    float twist = RandSign(0) * (0.16 * Hit(5) + 0.03 * sin(_Beat.y * PI / 4));

    float3 color = KeyAt(9 - index);
    for (int i = 8; i > 0; i--)
    {
        float scale = pow(1.32, i - 1 + shift);
        float2 q = _Focus.xy + Rotate(p - _Focus.xy, twist * (i - 1 + shift)) / scale;
        color = lerp(color, KeyAt(i - index), Fill(PersonDistance(q) * scale));
    }

    float dots = Dots(p, 1.1 - PersonTone(p).x, 0.015, 0.3);
    color = lerp(color, lerp(Paper, Ink, dots), Fill(PersonDistance(p)));
    return float4(color, 1);
}

// Flower made of mirrored silhouettes
float4 FragKaleidoscope(float4 position : SV_Position,
                        float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float sector = TAU / (2 * RandInt(0, 3, 6));
    float spin = RandSign(1) * (_Beat.y * 0.12 + 1.5 * Hit(4));
    float reach = 0.42 * Rise(5);

    float3 color = Key0;
    for (int i = 0; i < 3; i++)
    {
        float scale = 1.5 - 0.42 * i;
        float2 q = Rotate(p, i == 1 ? -spin : spin);
        float a = atan2(q.y, q.x);
        a = abs(a - sector * round(a / sector));
        q = (length(p) * Direction(a)).yx / scale - float2(0, reach);
        float d = PersonDistance(q + _Focus.xy) * scale;
        color = lerp(color, i == 0 ? Key1 : i == 1 ? Key2 : Key0, Fill(d));
    }

    float d = PersonDistance(p);
    color = lerp(color, Paper, Fill(d - 0.014 * Rise(8)));
    color = lerp(color, Poster(PersonTone(p).x, Ink, Key1, Paper), Fill(d));
    return float4(color, 1);
}

// Flat design long shadow, traced through the distance field
float4 FragLongShadow(float4 position : SV_Position,
                      float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float angle = -PI * (Rand(0) < 0.5 ? 0.25 : 0.75) + sin(_Beat.y * PI / 4) * 0.25;
    float2 dir = Direction(angle);
    float reach = 1.8 * Rise(3.5);

    float x = 0;
    float nearest = 1;
    for (int i = 0; i < 48 && x < reach; i++)
    {
        float d = PersonDistance(p - dir * x);

        // The first hit lands right below the contour, where Fill is still partial.
        // Taking its distance as it is left streaks in the shadow.
        nearest = d < 0 ? -1 : min(nearest, d);
        if (d < 0) break;
        x += max(d, 0.01);
    }
    float shadow = Fill(nearest);

    // The shadow dissolves into dots toward its end.
    float fade = Dots(p, 1.5 - dot(p - _Focus.xy, dir), 0.03, 0.2);
    float3 color = lerp(Key0, Key1, shadow * fade);
    float2 tone = PersonTone(p);
    float3 figure = lerp(Paper, Ink, Dots(p, 1.1 - tone.x, 0.014, 0.3));
    color = lerp(color, figure, Fill(PersonDistance(p)));
    return float4(color, 1);
}

// The silhouette extruded toward a wandering vanishing point
float4 FragExtrude(float4 position : SV_Position,
                   float2 texCoord : TEXCOORD0) : SV_Target
{
    const int steps = 40;
    float2 p = ToCanvas(texCoord);
    float2 center = float2(RandSign(0) * 0.35 * _Canvas.x, RandSign(1) * 0.35);
    center += Direction(_Beat.y * PI / 4) * 0.08;
    float depth = 0.55 * Rise(5);

    // Slices from the front to the back
    float covered = 0;
    float hit = 1;
    for (int i = 0; i < steps; i++)
    {
        float x = (i + 0.5) / steps;
        float scale = 1 - depth * x;
        float c = Fill(PersonDistance(center + (p - center) / scale) * scale);
        if (c > covered)
        {
            hit = covered > 0.5 ? hit : x;
            covered = c;
        }
    }

    bool rays = frac(atan2(p.y - center.y, p.x - center.x) / TAU * 16) < 0.5;
    float3 color = Key0 * (rays ? 1 : 0.72);
    float3 side = VividMix(Key1, Key2, saturate(hit * 1.2));
    side = lerp(side, Ink, step(frac(hit * 5 - _Beat.y * 0.5), 0.16));
    color = lerp(color, side, covered);

    float d = PersonDistance(p);
    float dots = Dots(p, 1.1 - PersonTone(p).x, 0.014, 0.8);
    color = lerp(color, lerp(Paper, Ink, dots), Fill(d));
    color = lerp(color, Ink, Stroke(d, 0.007));
    return float4(color, 1);
}

#endif
