using System;
using MoveNet.CoreML;
using UnityEngine;
using Random = UnityEngine.Random;

namespace Rvm.Demo {

// A 16:9 region of the frame, by its center and its size as a fraction of the
// frame.
internal readonly struct Framing
{
    // Beyond about 3.5x, the 720p source gets visibly soft.
    const float MinSize = 0.28f;

    internal Vector2 Center { get; }
    internal float Size { get; }

    internal Framing(Vector2 center, float size)
    {
        Size = Mathf.Clamp(size, MinSize, 1);
        var half = Size / 2;
        Center = new Vector2(
            Mathf.Clamp(center.x, half, 1 - half),
            Mathf.Clamp(center.y, half, 1 - half)
        );
    }

    internal static Framing Full => new(new Vector2(0.5f, 0.5f), 1);

    internal Vector4 ToVector() => new(Center.x, Center.y, Size, 0);

    // Frame UV to screen coordinates, which are in units of the output height.
    internal Vector2 ToScreen(Vector2 uv) =>
        Vector2.Scale(uv - Center, new Vector2(16f / 9, 1)) / Size;
}

// The person as read from a pose. Positions are in frame UV, lengths are
// fractions of the frame height.
internal readonly struct PersonMeasure
{
    // Confidence below which MoveNet's guess of a joint is not used.
    const float Threshold = 0.3f;

    internal Vector2 Head { get; }
    internal Vector2 Shoulders { get; }
    internal Vector2 Torso { get; }
    internal Rect Body { get; }
    internal float HeadSize { get; }
    internal float ShoulderSpan { get; }
    internal Vector2? LeftHand { get; }
    internal Vector2? RightHand { get; }

    PersonMeasure(ReadOnlySpan<Vector3> joints, Rect body)
    {
        var shoulders = Average(joints, BodyJoint.LeftShoulder, BodyJoint.RightShoulder);
        var hips = Average(joints, BodyJoint.LeftHip, BodyJoint.RightHip);
        var head = Average(
            joints,
            BodyJoint.Nose,
            BodyJoint.LeftEye,
            BodyJoint.RightEye,
            BodyJoint.LeftEar,
            BodyJoint.RightEar
        );

        Head = head ?? (shoulders ?? body.center) + new Vector2(0, 0.12f);
        Shoulders = shoulders ?? Head - new Vector2(0, 0.12f);
        Torso = hips.HasValue ? (Shoulders + hips.Value) / 2 : Shoulders;

        // No single pair of joints is always visible, so the head size is the
        // largest estimate available.
        var ears = Span(joints, BodyJoint.LeftEar, BodyJoint.RightEar);
        var eyes = Span(joints, BodyJoint.LeftEye, BodyJoint.RightEye);
        ShoulderSpan = Span(joints, BodyJoint.LeftShoulder, BodyJoint.RightShoulder);
        var size = Mathf.Max(ears * 1.5f, eyes * 3, ShoulderSpan * 0.6f);
        if (shoulders.HasValue && head.HasValue)
            size = Mathf.Max(size, Length(Head - Shoulders) * 0.8f);
        HeadSize = size > 0 ? Mathf.Clamp(size, 0.06f, 0.5f) : 0.15f;

        // The pose has no point above the eyes.
        body.yMax = Mathf.Min(1, Mathf.Max(body.yMax, Head.y + HeadSize * 0.7f));
        Body = body;

        LeftHand = Find(joints, BodyJoint.LeftWrist);
        RightHand = Find(joints, BodyJoint.RightWrist);
    }

    internal static bool TryMeasure(ReadOnlySpan<Vector3> joints, out PersonMeasure person)
    {
        var count = 0;
        var min = Vector2.one;
        var max = Vector2.zero;
        foreach (var joint in joints)
        {
            if (joint.z < Threshold) continue;
            // Joints in the model's padding lie outside the frame.
            var p = new Vector2(Mathf.Clamp01(joint.x), Mathf.Clamp01(joint.y));
            min = Vector2.Min(min, p);
            max = Vector2.Max(max, p);
            count++;
        }
        person = default;
        if (count < 4) return false;
        person = new PersonMeasure(joints, Rect.MinMaxRect(min.x, min.y, max.x, max.y));
        return true;
    }

    static Vector2? Find(ReadOnlySpan<Vector3> joints, BodyJoint joint)
    {
        var j = joints[(int)joint];
        return j.z >= Threshold ? new Vector2(j.x, j.y) : null;
    }

    static Vector2? Average(ReadOnlySpan<Vector3> joints, params BodyJoint[] members)
    {
        var sum = Vector2.zero;
        var count = 0;
        foreach (var member in members)
        {
            if (Find(joints, member) is not Vector2 p) continue;
            sum += p;
            count++;
        }
        return count > 0 ? sum / count : null;
    }

    static float Span(ReadOnlySpan<Vector3> joints, BodyJoint a, BodyJoint b) =>
        Find(joints, a) is Vector2 p && Find(joints, b) is Vector2 q ? Length(p - q) : 0;

    static float Length(Vector2 delta) => new Vector2(delta.x * 16 / 9, delta.y).magnitude;
}

// Chooses random framings that still show the person.
internal static class CropPlanner
{
    internal static Framing Plan(ReadOnlySpan<Vector3> joints)
    {
        if (!PersonMeasure.TryMeasure(joints, out var person))
        {
            var center = new Vector2(0.5f, 0.5f) + Random.insideUnitCircle * 0.1f;
            return new Framing(center, Random.Range(0.75f, 1));
        }

        var roll = Random.value;
        if (roll < 0.15f) return Framing.Full;
        if (roll < 0.4f) return Body(person);
        if (roll < 0.6f) return Bust(person);
        if (roll < 0.74f) return Face(person);
        if (roll < 0.84f) return Hand(person);
        return Thirds(person);
    }

    internal static Framing Body(ReadOnlySpan<Vector3> joints) =>
        PersonMeasure.TryMeasure(joints, out var person) ? Body(person) : Framing.Full;

    internal static Framing Face(ReadOnlySpan<Vector3> joints) =>
        PersonMeasure.TryMeasure(joints, out var person) ? Face(person) : Framing.Full;

    static Framing Body(in PersonMeasure p) =>
        new(p.Body.center, Mathf.Max(p.Body.width, p.Body.height) * 1.15f);

    static Framing Bust(in PersonMeasure p) =>
        new(Vector2.Lerp(p.Head, p.Shoulders, 0.6f),
            Mathf.Max(p.HeadSize * 4, p.ShoulderSpan * 1.4f));

    static Framing Face(in PersonMeasure p)
    {
        var size = p.HeadSize * 2.3f;
        return new Framing(p.Head + Random.insideUnitCircle * size * 0.08f, size);
    }

    static Framing Hand(in PersonMeasure p)
    {
        var hand = Random.value < 0.5f ? p.LeftHand ?? p.RightHand : p.RightHand ?? p.LeftHand;
        if (hand is not Vector2 h) return Bust(p);
        return new Framing(Vector2.Lerp(h, p.Head, 0.3f), Mathf.Max(p.HeadSize * 2.5f, 0.36f));
    }

    // The head on a third of the screen, leaving room to one side
    static Framing Thirds(in PersonMeasure p)
    {
        var size = Random.Range(0.55f, 0.85f);
        var side = Random.value < 0.5f ? -1 : 1;
        var center = p.Head + new Vector2(side * size / 6, -size * Random.Range(0.1f, 0.22f));
        return new Framing(center, size);
    }
}

} // namespace Rvm.Demo
