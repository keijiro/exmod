// Block letters drawn as thick strokes. BlockFont lays out the shot's word into
// these arrays.
#ifndef RVM_DEMO_EFFECT_TEXT_INCLUDED
#define RVM_DEMO_EFFECT_TEXT_INCLUDED

#include "Common.hlsl"

float4 _Strokes[64];    // Segment ends in cap heights, local to the letter
float4 _Letters[8];     // x: left edge, y: width, z: first stroke, w: count
float _LetterCount;
float _WordWidth;       // In cap heights
float _StrokeHalfWidth; // In cap heights

// A segment thickened into a box with square ends
float SdStroke(float2 p, float2 a, float2 b)
{
    float2 d = b - a;
    float len = length(d);
    float2 t = len > 0 ? d / len : float2(1, 0);
    float2 r = p - (a + b) * 0.5;
    float2 q = float2(dot(r, t), dot(r, float2(-t.y, t.x)));
    return SdBox(q, float2(len * 0.5 + _StrokeHalfWidth, _StrokeHalfWidth));
}

// Signed distance to the word in cap heights. The baseline is at y = 0, the cap
// line at y = 1, and the word starts at x = 0.
float SdWord(float2 p)
{
    float best = 1e3;
    [loop]
    for (int i = 0; i < (int)_LetterCount; i++)
    {
        float4 letter = _Letters[i];
        float2 local = p - float2(letter.x, 0);
        float2 extent = float2(letter.y, 1) * 0.5;
        float cell = SdBox(local - extent, extent);
        if (cell >= best) continue;

        float strokes = 1e3;
        int first = (int)letter.z;
        [loop]
        for (int j = first; j < first + (int)letter.w; j++)
            strokes = min(strokes, SdStroke(local, _Strokes[j].xy, _Strokes[j].zw));

        // The cell clips the square ends of diagonal strokes flat.
        best = min(best, max(strokes, cell));
    }
    return best;
}

// The word centered at the origin with the given cap height, in screen units
float SdCenteredWord(float2 p, float height)
{
    return SdWord(p / height + float2(_WordWidth * 0.5, 0.5)) * height;
}

// The word repeated along x with one blank of the given width between copies
float SdWordRow(float2 p, float height, float blank)
{
    float period = (_WordWidth + blank) * height;
    p.x = (frac(p.x / period) - 0.5) * period;
    return SdCenteredWord(p, height);
}

#endif
