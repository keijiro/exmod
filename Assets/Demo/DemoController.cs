using System.Collections;
using Exmod;
using UnityEngine;

namespace Rvm.Demo {

public sealed class DemoController : MonoBehaviour
{
    [SerializeField] DemoInput _source = null;
    [SerializeField] PresentationPipeline _presentation = null;
    [SerializeField] EffectDirector _effects = null;
    [SerializeField] DemoView _view = null;

    // MonoBehaviour implementation

    void OnEnable()
    {
        _effects.Initialize();
        _presentation.Initialize(_effects);
        _source.SynchronizationResetRequested += OnSynchronizationResetRequested;

        _view.SourceSelectionChanged += OnSourceSelectionChanged;
        _view.Initialize();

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
        _effects.Tick();
        _view.SetImage(_effects.Output);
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
        if (_effects != null) _effects.Release();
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
        // The texture goes away with its source, while a loop goes on in the same one.
        if (!loop) _view.SetInput(null);
        _presentation.ResetSynchronization();
    }
}

} // namespace Rvm.Demo
