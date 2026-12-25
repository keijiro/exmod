using MoveNet.CoreML;
using Rvm.CoreML;
using UnityEngine;

namespace Rvm.Demo {

[RequireComponent(typeof(MatteGenerator), typeof(PoseDetector))]
public sealed class PresentationPipeline : MonoBehaviour
{
    MatteGenerator _generator;
    PoseDetector _detector;
    OutputDisplay _display;
    Texture _pendingFrame;
    Vector2Int _size;
    Vector2 _poseScale;
    ulong _outputVersion;
    bool _awaitingMatte;
    ulong _poseVersion;
    bool _awaitingPose;
    string _handledInferenceError;
    string _handledPoseError;

    internal void Initialize(OutputDisplay display)
    {
        _generator = GetComponent<MatteGenerator>();
        _detector = GetComponent<PoseDetector>();
        _display = display;
        _handledInferenceError = null;
        _handledPoseError = null;
        ResetSynchronization();
    }

    internal void Release()
    {
        _pendingFrame = null;
        _generator = null;
        _detector = null;
        _display = null;
    }

    // Camera and decoder surfaces already hold the latest frame. Process
    // snapshots it into RVM's own locked texture on a successful submission.
    internal void Enqueue(Texture source)
    {
        var size = new Vector2Int(source.width, source.height);
        if (_size != default && _size != size) ResetSynchronization();
        _size = size;
        _pendingFrame = source;
    }

    internal void Tick()
    {
        if (HandleInferenceError()) return;

        // RVM writes the matching RGB and alpha into one RGBA texture.
        // Don't advance the tracking points ahead of the visible picture.
        if (_awaitingMatte && _generator.OutputVersion != _outputVersion)
        {
            _awaitingMatte = false;
            _display.Present(_generator.Output);
        }
        if (!_awaitingMatte && _awaitingPose && _detector.OutputVersion != _poseVersion)
        {
            _display.Observe(_detector.Keypoints, _poseScale);
            _awaitingPose = false;
        }

        if (_pendingFrame != null && _generator.Process(_pendingFrame))
        {
            _outputVersion = _generator.OutputVersion;
            _awaitingMatte = true;

            // Run both models from the same source in parallel. MoveNet
            // reports original UVs, whereas RVM center-crops to 16:9.
            if (_detector.Process(_pendingFrame))
            {
                var ratio = (float)_size.x / _size.y * (9f / 16);
                _poseScale = new Vector2(Mathf.Max(1, ratio), Mathf.Max(1, 1 / ratio));
                _poseVersion = _detector.OutputVersion;
                _awaitingPose = true;
            }
            _pendingFrame = null;
        }

        _display.Render();
    }

    internal void ResetSynchronization(bool loop = false)
    {
        _generator.Reset();
        _detector.ResetTracking();
        _pendingFrame = null;
        _awaitingPose = false;
        _awaitingMatte = false;
        _size = default;
        _display.Clear(loop);
    }

    bool HandleInferenceError()
    {
        if (_detector.LastError != _handledPoseError)
        {
            _handledPoseError = _detector.LastError;
            if (!string.IsNullOrEmpty(_handledPoseError))
                Debug.LogWarning($"Using full framing: {_handledPoseError}", this);
        }

        var error = _generator.LastError;
        if (string.IsNullOrEmpty(error))
        {
            _handledInferenceError = null;
            return false;
        }
        if (error == _handledInferenceError) return false;

        _handledInferenceError = error;
        Debug.LogError($"RVM inference failed: {error}", this);
        ResetSynchronization();
        return true;
    }
}

} // namespace Rvm.Demo
