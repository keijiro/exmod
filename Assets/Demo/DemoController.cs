using System.Collections;
using UnityEngine;

namespace Rvm.Demo {

public sealed class DemoController : MonoBehaviour
{
    [SerializeField] DemoInput _source = null;
    [SerializeField] PresentationPipeline _presentation = null;
    [SerializeField] OutputDisplay _display = null;
    [SerializeField] DemoView _view = null;

    // MonoBehaviour implementation

    void OnEnable()
    {
        _display.Initialize();
        _presentation.Initialize(_display);
        _source.SynchronizationResetRequested += OnSynchronizationResetRequested;

        _view.SourceSelectionChanged += OnSourceSelectionChanged;
        _view.Initialize(_display);

        StartCoroutine(InitializeSource());
    }

    void Update()
    {
        if (_source.TryGetFrame(out var frame))
        {
            _view.SetInput(frame);
            _presentation.Enqueue(frame);
        }

        _presentation.Tick();
        _view.SetImage(_display.CompositeTexture);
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
        _display?.Release();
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

    void OnSynchronizationResetRequested(bool loop)
    {
        if (!loop) _view.SetInput(null);
        _presentation.ResetSynchronization(loop);
    }
}

} // namespace Rvm.Demo
