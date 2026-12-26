using System;
using MoveNet.CoreML;
using UnityEngine;

namespace Rvm.Demo {

// Follows the pose of the person in the presented frames.
[RequireComponent(typeof(PoseDetector))]
public sealed class PoseTracker : MonoBehaviour
{
    // Rate at which the focus points approach a new pose, per second. It hides
    // the jitter between detections.
    const float FocusRate = 12;

    readonly Vector3[] _joints = new Vector3[17];
    PoseDetector _detector;
    ulong _version;

    // xy: position in frame UV, z: confidence
    internal ReadOnlySpan<Vector3> Joints => _joints;
    // Smoothed positions of the head and the torso in frame UV
    internal Vector2 Head { get; private set; } = new(0.5f, 0.65f);
    internal Vector2 Torso { get; private set; } = new(0.5f, 0.45f);

    internal void Initialize()
    {
        _detector = GetComponent<PoseDetector>();
        _detector.TrackPose = true;
        // Play mode can start without reloading the scene, keeping the last pose.
        ResetTracking();
    }

    // The detector ignores frames while it is busy.
    internal void Submit(Texture frame) => _detector.Process(frame);

    internal void ResetTracking()
    {
        if (_detector == null) return;
        _detector.ResetTracking();
        Array.Clear(_joints, 0, _joints.Length);
        _version = _detector.OutputVersion;
    }

    // MonoBehaviour implementation

    void Update()
    {
        if (_detector == null) return;

        if (_detector.OutputVersion != _version)
        {
            _version = _detector.OutputVersion;
            var points = _detector.Keypoints;
            for (var i = 0; i < _joints.Length; i++)
            {
                var (position, confidence) = (points[i].Position, points[i].Confidence);
                _joints[i] = new Vector3(position.x, position.y, confidence);
            }
        }

        if (!PersonMeasure.TryMeasure(_joints, out var person)) return;
        var follow = 1 - Mathf.Exp(-FocusRate * Time.deltaTime);
        Head = Vector2.Lerp(Head, person.Head, follow);
        Torso = Vector2.Lerp(Torso, person.Torso, follow);
    }
}

} // namespace Rvm.Demo
