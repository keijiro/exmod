using System;
using MoveNet.CoreML;
using UnityEngine;

namespace Rvm.Demo {

sealed class PortraitFraming
{
    // The face and shoulders remain visible in both seated portraits and
    // full-body shots. Wrists and ankles can move much faster than the torso.
    Vector2 _head;
    Vector2 _chest;
    float _span;
    Hand _left, _right;

    static Vector2 Map(Keypoint key, Vector2 scale) =>
        (key.Position - Vector2.one * 0.5f) * scale + Vector2.one * 0.5f;

    struct Hand
    {
        Vector2 _point;
        float _weight;

        public void Update(Keypoint key, Vector2 scale, float follow)
        {
            var p = Map(key, scale);
            var visible = key.Confidence > 0.24f && p.x >= 0 && p.x <= 1 &&
                          p.y >= 0 && p.y <= 1;
            if (visible) _point = Vector2.Lerp(_point, p, _weight > 0.1f ? follow : 1);
            _weight = Mathf.Lerp(_weight, visible ? 1 : 0, follow);
        }

        public Vector2 Position(Vector2 fallback, float tracking) =>
            Vector2.Lerp(fallback, _point, tracking * _weight);
    }

    double _lastSeen = double.NegativeInfinity;

    public void Observe(ReadOnlySpan<Keypoint> points, Vector2 scale, double time)
    {
        var face = Vector2.zero;
        var shoulders = Vector2.zero;
        var faceWeight = 0f;
        var shoulderWeight = 0f;
        for (var i = 0; i <= (int)BodyJoint.RightShoulder; i++)
        {
            var (p, w) = (Map(points[i], scale), points[i].Confidence);
            if (w < 0.25f || p.x < 0 || p.x > 1 || p.y < 0 || p.y > 1) continue;
            if (i < (int)BodyJoint.LeftShoulder)
            {
                face += p * w;
                faceWeight += w;
            }
            else
            {
                shoulders += p * w;
                shoulderWeight += w;
            }
        }
        if (shoulderWeight < 0.4f && faceWeight < 0.65f) return;

        var head = faceWeight > 0 ? face / faceWeight : shoulders / shoulderWeight;
        var chest = shoulderWeight > 0 ? shoulders / shoulderWeight : head;
        var left = points[(int)BodyJoint.LeftShoulder];
        var right = points[(int)BodyJoint.RightShoulder];
        var span = Mathf.Min(left.Confidence, right.Confidence) > 0.25f ?
            Mathf.Abs(left.Position.x - right.Position.x) * scale.x : 0;
        // A tight crop needs more room for a nearby subject. This also
        // prevents an entire screen of solid ink on a close-up.
        var follow = 1 - Mathf.Exp(-16 * (float)(time - _lastSeen));
        _head = Vector2.Lerp(_head, head, follow);
        _chest = Vector2.Lerp(_chest, chest, follow);
        var size = Mathf.Max(span * 2.4f, Mathf.Abs(head.y - chest.y) * 3.6f);
        _span = Mathf.Lerp(_span, size, 1 - Mathf.Exp(-5 * (float)(time - _lastSeen)));
        var handFollow = 1 - Mathf.Exp(-38 * (float)(time - _lastSeen));
        _left.Update(points[(int)BodyJoint.LeftWrist], scale, handFollow);
        _right.Update(points[(int)BodyJoint.RightWrist], scale, handFollow);
        _lastSeen = time;
    }

    public Vector2 Focus(double time) =>
        Vector2.Lerp(Vector2.Lerp(_chest, _head, 0.65f), Vector2.one * 0.5f, Lost(time));

    public Vector4 Hands(double time)
    {
        // A waist-up camera often cannot see both wrists. Ease the loose
        // end of the graphic back out to the side of the figure.
        var focus = Focus(time);
        var tracking = 1 - Lost(time);
        var left = _left.Position(focus + new Vector2(0.19f, -0.17f), tracking);
        var right = _right.Position(focus - new Vector2(0.19f, 0.09f), tracking);
        return new Vector4(left.x, left.y, right.x, right.y);
    }

    float Lost(double time) =>
        Mathf.SmoothStep(0, 1, (float)(time - _lastSeen - 0.18) * 4);

    public Vector4 Crop(BeatSequence beat, double time)
    {
        // Hold through a few missed detections, then pull back to the full
        // image. Restrict the pan in screen units, not source units.
        var lost = Lost(time);
        var near = Mathf.Clamp(_span, 0.3f, 0.78f);
        var far = Mathf.Clamp(_span + 0.51f, 0.75f, 0.97f);
        var scale = Mathf.Lerp(near, far, beat.Scale);
        scale *= 1 - beat.Decay * 0.12f;
        scale = Mathf.Lerp(scale, 1, lost);
        var focus = Vector2.Lerp(_head, _chest, beat.Variation.w * 0.58f);
        var center = focus + (beat.Offset + Vector2.down * 0.09f) * scale;
        center.y = Mathf.Max(center.y, _head.y - scale * 0.26f);
        var half = scale * 0.5f;
        center.x = Mathf.Clamp(center.x, half, 1 - half);
        center.y = Mathf.Clamp(center.y, half, 1 - half);
        return new Vector4(center.x, center.y, scale, scale);
    }
}

} // namespace Rvm.Demo
