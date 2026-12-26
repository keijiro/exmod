using Rvm.CoreML;
using UnityEngine;

namespace Rvm.Demo {

// Runs inference in lock-step with presentation: a frame is shown only once its own
// matte is ready, and frames arriving in the meantime collapse into the latest one.
[RequireComponent(typeof(MatteGenerator))]
public sealed class PresentationPipeline : MonoBehaviour
{
    MatteGenerator _generator;
    FrameProcessor _processor;
    RenderTexture _pendingFrame;
    RenderTexture _submittedFrame;
    ulong _submittedOutputVersion;
    string _handledInferenceError;

    internal void Initialize(FrameProcessor processor)
    {
        _generator = GetComponent<MatteGenerator>();
        _processor = processor;
        _handledInferenceError = null;
    }

    internal void Release()
    {
        ReleaseFrames();
        _generator = null;
        _processor = null;
    }

    internal void Enqueue(Texture source)
    {
        var previous = _pendingFrame != null ? _pendingFrame : _submittedFrame;
        if (previous != null &&
            (previous.width != source.width || previous.height != source.height))
            ResetSynchronization();

        // The source textures are mutable camera/video surfaces. A private copy
        // gives presentation and RVM the exact same frame even when the source
        // advances asynchronously.
        if (_pendingFrame == null)
            _pendingFrame = RenderTexture.GetTemporary(
                source.width,
                source.height,
                0,
                RenderTextureFormat.ARGB32,
                RenderTextureReadWrite.sRGB
            );
        Graphics.Blit(source, _pendingFrame);
    }

    internal void Tick()
    {
        if (HandleInferenceError()) return;
        TryPresentSubmittedFrame();
        TrySubmitPendingFrame();
    }

    // The last processed frame stays until the next one, so that a video loop
    // does not blink the person out.
    internal void ResetSynchronization()
    {
        _generator?.Reset();
        ReleaseFrames();
        _processor?.ResetHistory();
    }

    bool HandleInferenceError()
    {
        var error = _generator.LastError;
        if (string.IsNullOrEmpty(error))
        {
            _handledInferenceError = null;
            return false;
        }
        if (error == _handledInferenceError) return false;

        _handledInferenceError = error;
        Debug.LogError($"RVM inference failed: {error}", this);
        if (_submittedFrame == null) return false;

        ResetSynchronization();
        return true;
    }

    void TryPresentSubmittedFrame()
    {
        // OutputVersion advances when the package queues the matching output blit.
        // Compositing afterwards is ordered behind that blit on Unity's graphics
        // stream, so no CPU/GPU stall is needed here.
        if (_submittedFrame == null ||
            _generator.OutputVersion == _submittedOutputVersion)
            return;

        _processor.Process(_submittedFrame, _generator.Output);
        ReleaseFrame(ref _submittedFrame);
    }

    void TrySubmitPendingFrame()
    {
        if (_submittedFrame != null || _pendingFrame == null ||
            !_generator.Process(_pendingFrame))
            return;

        _submittedOutputVersion = _generator.OutputVersion;
        (_submittedFrame, _pendingFrame) = (_pendingFrame, null);
    }

    void ReleaseFrames()
    {
        ReleaseFrame(ref _pendingFrame);
        ReleaseFrame(ref _submittedFrame);
    }

    static void ReleaseFrame(ref RenderTexture frame)
    {
        if (frame == null) return;
        RenderTexture.ReleaseTemporary(frame);
        frame = null;
    }
}

} // namespace Rvm.Demo
