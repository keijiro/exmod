using System.Collections.Generic;
using MoveNet.CoreML;
using UnityEngine;

namespace Exmod {

public enum Shot { Any, Wide, Medium, Close, Detail }

// Follows the body with MoveNet and picks crop rectangles that surely contain it.
// Positions are normalized frame coordinates with the origin at the bottom left.
[RequireComponent(typeof(PoseDetector))]
public sealed class SubjectTracker : MonoBehaviour
{
    // HasJoint in EffectPose.hlsl uses the same value.
    const float ConfidenceThreshold = 0.3f;

    // Closer crops would only magnify the limits of the matte resolution.
    const float MinimumCropHeight = 0.3f;

    // RVM always crops the center of a frame to this aspect ratio.
    const float FrameAspect = 16.0f / 9;

    // Public properties

    [field:SerializeField, Range(0, 1), Tooltip("How eagerly a crop follows the body after a cut.")]
    public float Follow { get; set; } = 0.5f;

    // Private members

    readonly Vector3[] _joints = new Vector3[17];
    readonly List<int> _candidates = new();
    PoseDetector _detector;
    ulong _handledVersion;
    Vector2 _cropScale = Vector2.one;
    (Shot type, int joint, float scale, Vector2 bias) _shot;
    (Vector2 center, float height) _framing = (Vector2.one * 0.5f, 1);

    internal void Initialize() => _detector = GetComponent<PoseDetector>();

    internal void Submit(Texture frame)
    {
        if (!_detector.Process(frame)) return;

        // Keypoints are relative to the whole source. This scale takes them to the
        // cropped frame, so it only changes along with a source that got accepted.
        var aspect = (float)frame.width / frame.height;
        _cropScale = aspect > FrameAspect ?
            new Vector2(FrameAspect / aspect, 1) : new Vector2(1, aspect / FrameAspect);
    }

    internal void ResetTracking() => _detector.ResetTracking();

    internal void Tick(float deltaTime)
    {
        ReceivePose();

        var target = Measure(_shot.type, _shot.joint, _shot.scale);
        var rate = 1 - Mathf.Exp(-6 * Follow * deltaTime);
        _framing.center = Vector2.Lerp(_framing.center, target.center, rate);
        _framing.height = Mathf.Lerp(_framing.height, target.height, rate);
    }

    // Picks a new shot of the subject.
    internal void Cut(Shot preference)
    {
        var type = ChooseType(preference);

        // Off-center framing, mostly sideways: there is little room above a head.
        var bias = new Vector2(Random.Range(-0.16f, 0.16f), Random.Range(-0.05f, 0.05f));
        _shot = (type, ChooseJoint(), Random.value, bias);
        _framing = Measure(_shot.type, _shot.joint, _shot.scale);
    }

    // Crop rectangle for a canvas with the given aspect ratio
    internal Rect GetCrop(float canvasAspect, float zoom)
    {
        var height = Mathf.Clamp(_framing.height / zoom, MinimumCropHeight, 1);
        var width = height * canvasAspect / FrameAspect;
        if (width > 1) (width, height) = (1, height / width);

        var size = new Vector2(width, height);
        var min = _framing.center + _shot.bias * size - size / 2;
        return new Rect(Vector2.Max(Vector2.zero, Vector2.Min(min, Vector2.one - size)), size);
    }

    // Joint position with its confidence in Z
    internal Vector3 GetJoint(BodyJoint joint) => _joints[(int)joint];

    internal bool TryGetHead(out Vector2 center, out float size)
    {
        (center, size) = (Vector2.zero, 0);
        var count = 0;
        for (var i = (int)BodyJoint.Nose; i <= (int)BodyJoint.RightEar; i++)
        {
            if (!IsVisible(i)) continue;
            center += (Vector2)_joints[i];
            count++;
        }
        if (count == 0) return false;
        center /= count;

        // Any single measure collapses at some angle, so the largest one wins.
        if (TryGetPair(BodyJoint.LeftShoulder, BodyJoint.RightShoulder, out var chest, out var span))
            size = Mathf.Max(span * 0.55f, Distance(center, chest) * 0.9f);
        if (TryGetPair(BodyJoint.LeftEar, BodyJoint.RightEar, out _, out var ears))
            size = Mathf.Max(size, ears * 1.4f);
        if (size == 0) size = 0.25f;
        return true;
    }

    // Pose

    void ReceivePose()
    {
        if (_detector.OutputVersion == _handledVersion) return;
        _handledVersion = _detector.OutputVersion;

        var points = _detector.Keypoints;
        var center = Vector2.one * 0.5f;
        for (var i = 0; i < points.Length; i++)
        {
            Vector3 next = (points[i].Position - center) / _cropScale + center;
            next.z = points[i].Confidence;

            // Smooths the jitter of a still pose, but follows quick moves at once.
            var rate = IsVisible(i) ? 0.35f + Distance(_joints[i], next) * 20 : 1;
            _joints[i] = Vector3.Lerp(_joints[i], next, rate);
        }
    }

    bool IsVisible(int index) => _joints[index].z >= ConfidenceThreshold;

    // Distance in frame heights
    float Distance(Vector2 a, Vector2 b)
    {
        var delta = a - b;
        delta.x *= FrameAspect;
        return delta.magnitude;
    }

    bool TryGetPair(BodyJoint a, BodyJoint b, out Vector2 center, out float span)
    {
        var (p1, p2) = (_joints[(int)a], _joints[(int)b]);
        center = (p1 + p2) / 2;
        span = Distance(p1, p2);
        return IsVisible((int)a) && IsVisible((int)b);
    }

    // Shot selection

    static Shot ChooseType(Shot preference)
    {
        var dice = Random.value;
        return preference switch
        {
            Shot.Wide => dice < 0.65f ? Shot.Wide : Shot.Medium,
            Shot.Close => dice < 0.6f ? Shot.Close : Shot.Medium,
            Shot.Any => dice < 0.3f ? Shot.Wide :
                        dice < 0.65f ? Shot.Medium :
                        dice < 0.9f ? Shot.Close : Shot.Detail,
            _ => preference
        };
    }

    // Arms only. A crop around a knee or an ankle hardly reads as a person.
    int ChooseJoint()
    {
        _candidates.Clear();
        for (var i = (int)BodyJoint.LeftElbow; i <= (int)BodyJoint.RightWrist; i++)
            if (IsVisible(i)) _candidates.Add(i);
        return _candidates.Count > 0 ? _candidates[Random.Range(0, _candidates.Count)] : -1;
    }

    // Falls back to the whole body when the joints that a shot needs are not visible.
    (Vector2 center, float height) Measure(Shot type, int joint, float scale)
    {
        if (TryGetHead(out var head, out var size))
        {
            if (type == Shot.Detail && joint >= 0)
                return (Vector2.Lerp(_joints[joint], head, 0.35f), size * Mathf.Lerp(2.5f, 4, scale));

            if (type == Shot.Close)
                return (head, size * Mathf.Lerp(1.8f, 2.8f, scale));

            if (type == Shot.Medium &&
                TryGetPair(BodyJoint.LeftShoulder, BodyJoint.RightShoulder, out var chest, out _))
            {
                var hasHips = TryGetPair(BodyJoint.LeftHip, BodyJoint.RightHip, out var hips, out _);
                var low = hasHips ? hips : chest + (chest - head) * 0.8f;
                var top = head + (head - chest) * 0.7f;
                return ((top + low) / 2, Distance(top, low) * Mathf.Lerp(1.1f, 1.6f, scale));
            }
        }
        return MeasureBody(size, scale);
    }

    (Vector2 center, float height) MeasureBody(float headSize, float scale)
    {
        var (min, max) = (Vector2.one, Vector2.zero);
        for (var i = 0; i < _joints.Length; i++)
        {
            if (!IsVisible(i)) continue;
            min = Vector2.Min(min, _joints[i]);
            max = Vector2.Max(max, _joints[i]);
        }

        // No body in the frame: stay around the center, where the subject of a
        // video most likely comes back.
        if (min.x > max.x) return (Vector2.one * 0.5f, Mathf.Lerp(0.75f, 1, scale));

        var height = (max.y - min.y + headSize) * Mathf.Lerp(1.1f, 1.5f, scale);
        return ((min + max) / 2, height);
    }
}

} // namespace Exmod
