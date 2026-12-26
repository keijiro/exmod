using System.Collections;
using UnityEngine;

namespace Rvm.Demo {

public sealed class DemoController : MonoBehaviour
{
    [SerializeField] DemoInput _source = null;
    [SerializeField] PresentationPipeline _presentation = null;
    [SerializeField] FrameProcessor _processor = null;
    [SerializeField] PoseTracker _pose = null;
    [SerializeField] EffectDirector _director = null;
    [SerializeField] DemoView _view = null;

    // MonoBehaviour implementation

    void OnEnable()
    {
        _processor.Initialize();
        _presentation.Initialize(_processor);
        _pose.Initialize();
        _director.Initialize(_processor, _pose);
        _source.SynchronizationResetRequested += OnSynchronizationResetRequested;

        _view.SourceSelectionChanged += OnSourceSelectionChanged;
        _view.Initialize();

        StartCoroutine(InitializeSource());
    }

    void Update()
    {
        if (_source.TryGetFrame(out var frame))
            _presentation.Enqueue(frame);

        var version = _processor.Version;
        _presentation.Tick();
        // Pose detection follows the presented frames, skipping them while busy.
        if (_processor.Version != version) _pose.Submit(_processor.ColorTexture);

        _director.Tick();
        _view.SetImage(_director.Output);
        // The processed frame rather than the latest one from the source, so that
        // the preview shows the same moment as the effects.
        _view.SetInput(_processor.ColorTexture);
    }

    void OnDisable()
    {
        if (_view != null)
        {
            _view.SourceSelectionChanged -= OnSourceSelectionChanged;
            _view.Release();
        }

        if (_source != null)
        {
            _source.SynchronizationResetRequested -= OnSynchronizationResetRequested;
            _source.Release();
        }

        _presentation?.Release();
        if (_director != null) _director.Release();
        if (_processor != null) _processor.Release();
    }

    // Source initialization

    IEnumerator InitializeSource()
    {
        // iOS lists no cameras until the user grants access, so the prompt must come
        // before the source catalog is built. Other platforms defer it until a camera
        // is actually selected.
        if (Application.platform == RuntimePlatform.IPhonePlayer &&
            !Application.HasUserAuthorization(UserAuthorization.WebCam))
            yield return Application.RequestUserAuthorization(UserAuthorization.WebCam);

        _source.Initialize();
        _view.SetSources(_source.SourceNames, _source.SelectedSourceIndex);
        _source.SelectSource(_source.SelectedSourceIndex);
    }

    // Event handlers

    void OnSourceSelectionChanged(int index)
    {
        _source.SelectSource(index);
        _view.SetSelectedSource(_source.SelectedSourceIndex);
    }

    void OnSynchronizationResetRequested()
    {
        _presentation.ResetSynchronization();
        _pose.ResetTracking();
    }
}

} // namespace Rvm.Demo
