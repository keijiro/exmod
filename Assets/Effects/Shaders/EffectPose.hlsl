#ifndef EXMOD_EFFECT_POSE_INCLUDED
#define EXMOD_EFFECT_POSE_INCLUDED

// Effects built on the body keypoints. The indices are those of MoveNet's BodyJoint:
// 5 to 10 are the arms from the shoulders to the wrists, and 11 to 16 the legs. Left
// ones are odd.

static const int2 Bones[12] =
{
    int2(5, 6), int2(11, 12), int2(5, 11), int2(6, 12),
    int2(5, 7), int2(7, 9), int2(6, 8), int2(8, 10),
    int2(11, 13), int2(13, 15), int2(12, 14), int2(14, 16)
};

// SubjectTracker uses the same threshold.
bool HasJoint(int index)
{
    return _Joints[index].z > 0.3;
}

// Puppet made of bars and discs over the flat silhouette
float4 FragPuppet(float4 position : SV_Position,
                  float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float scale = clamp(_Focus.z, 0.06, 0.5);

    float2 c = p - float2(0.3 * RandSign(0), -0.05);
    float3 color = lerp(Key0, Paper, Fill(SdBox(Rotate(c, _Beat.y * 0.15 + 2 * Hit(4)), 0.34 * Rise(6))));
    color = lerp(color, Key1, Fill(PersonDistance(p)));

    float bar = 1;
    float bone = scale * 0.13 * Rise(7);
    for (int i = 0; i < 12; i++)
    {
        int2 b = Bones[i];
        if (!HasJoint(b.x) || !HasJoint(b.y)) continue;
        bar = min(bar, SdSegment(p, _Joints[b.x].xy, _Joints[b.y].xy) - bone);
    }
    color = lerp(color, Ink, Fill(bar));

    float pulse = 0.5 + 0.5 * cos(_Beat.y * TAU);
    for (uint j = 5; j < 17; j++)
    {
        if (!HasJoint(j)) continue;
        float d = length(p - _Joints[j].xy) - scale * lerp(0.3, 0.36, pulse) * (1 + 2.5 * Hit(5)) * Rise(9);
        color = lerp(color, Ink, Fill(d));
        color = lerp(color, j % 2 ? Key2 : Paper, Fill(d + scale * 0.09));
    }

    float head = length(p - _Focus.xy) - scale * 0.85 * (1 + 0.8 * Hit(6));
    color = lerp(color, Ink, Fill(head));
    float2 q = Rotate(p - _Focus.xy, _Beat.y * 0.8);
    float3 face = lerp(Key2, Paper, Stripes(q.x, scale * 0.4, 0.5));
    return float4(lerp(color, face, Fill(head + scale * 0.1)), 1);
}

// Interfering ripples from the head and both hands
float4 FragJointRipples(float4 position : SV_Position,
                        float2 texCoord : TEXCOORD0) : SV_Target
{
    float2 p = ToCanvas(texCoord);
    float pitch = RandRange(0, 0.09, 0.14) * (1 + 2 * Hit(4.5));
    float2 fallback = float2(0.4 * _Canvas.x, -0.3);
    float2 centers[3] =
    {
        _Focus.xy,
        HasJoint(9) ? _Joints[9].xy : fallback,
        HasJoint(10) ? _Joints[10].xy : fallback * float2(-1, 1)
    };

    float v = 0;
    for (int i = 0; i < 3; i++)
    {
        float s = Stripes(length(p - centers[i]) - _Beat.y * pitch, pitch, 0.5);
        v = v * (1 - s) + s * (1 - v);
    }
    float3 color = lerp(Key0, Key1, v);

    float d = PersonDistance(p);
    float2 tone = PersonTone(p);
    float3 figure = lerp(Key2, Ink, max(Above(-tone.x, -0.36), Lines(tone.y)));
    figure = lerp(figure, Paper, Above(tone.x, 0.7));
    color = lerp(color, Ink, Fill(d - 0.012));
    return float4(lerp(color, figure, Fill(d)), 1);
}

#endif
