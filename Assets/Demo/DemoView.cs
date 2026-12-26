using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UIElements;

namespace Rvm.Demo {

[RequireComponent(typeof(PanelRenderer))]
public sealed class DemoView : MonoBehaviour
{
    const float MobileReferenceDpi = 160;

    readonly List<string> _sourceChoices = new();
    PanelRenderer _panelRenderer;
    VisualElement _screen;
    Image _compositeImage;
    Image _inputImage;
    VisualElement _sourceControl;
    DropdownField _sourceDropdown;
    Texture _compositeTexture;
    Texture _inputTexture;
    bool _isControlHidden;
    int _uiVersion = -1;
    int _selectedSourceIndex = -1;

    internal event Action<int> SourceSelectionChanged;

    internal void Initialize()
    {
        _uiVersion = -1;
        _panelRenderer = GetComponent<PanelRenderer>();

        // The panel's 96 DPI reference suits a desktop display, but an iPhone
        // 15 Pro Max reports 460 DPI, which scales the layout 4.8x and leaves
        // it a 580 x 270 canvas. Treating a UI pixel as an iOS point (about
        // 1/160 inch) gives the layout room. The check is false in the Editor,
        // so the shared asset is never modified there.
        if (Application.platform == RuntimePlatform.IPhonePlayer)
            _panelRenderer.panelSettings.referenceDpi = MobileReferenceDpi;

        _panelRenderer.RegisterUIReloadCallback(OnUIReload);
    }

    internal void Release()
    {
        if (_panelRenderer != null)
            _panelRenderer.UnregisterUIReloadCallback(OnUIReload);
        _panelRenderer = null;
        _inputTexture = null;
        UnbindUI();
    }

    internal void SetSources(IReadOnlyList<string> choices, int selectedIndex)
    {
        _sourceChoices.Clear();
        if (choices != null)
        {
            for (var index = 0; index < choices.Count; index++)
                _sourceChoices.Add(choices[index]);
        }
        _selectedSourceIndex = selectedIndex;
        BindSourceDropdown();
    }

    internal void SetSelectedSource(int index)
    {
        _selectedSourceIndex = index;
        if (_sourceDropdown == null) return;
        if (index >= 0 && index < _sourceChoices.Count)
            _sourceDropdown.SetValueWithoutNotify(_sourceChoices[index]);
        else
            _sourceDropdown.SetValueWithoutNotify(string.Empty);
    }

    internal void SetImage(Texture composite)
    {
        _compositeTexture = composite;
        if (_compositeImage == null) return;
        _compositeImage.image = composite;

        // The texture's contents change without the element noticing.
        _compositeImage.MarkDirtyRepaint();
    }

    internal void SetInput(Texture input)
    {
        _inputTexture = input;
        if (_inputImage == null) return;
        _inputImage.image = input;
        if (input == null) return;
        _inputImage.style.aspectRatio = (float)input.width / input.height;
        _inputImage.MarkDirtyRepaint();
    }

    void OnUIReload(PanelRenderer renderer, VisualElement root, int version)
    {
        if (root == null || version == _uiVersion) return;
        _uiVersion = version;

        UnbindUI();
        _screen = root.Q("root");
        _compositeImage = root.Q<Image>("compositeImage");
        _inputImage = root.Q<Image>("inputImage");
        _sourceControl = root.Q("sourceControl");
        _sourceDropdown = root.Q<DropdownField>("sourceDropdown");

        _compositeImage.scaleMode = ScaleMode.ScaleToFit;
        _screen.RegisterCallback<ClickEvent>(OnScreenClicked);
        UpdateControlVisibility();
        BindSourceDropdown();
        SetImage(_compositeTexture);
        SetInput(_inputTexture);
    }

    void UnbindUI()
    {
        if (_sourceDropdown != null)
            _sourceDropdown.UnregisterValueChangedCallback(OnSourceDropdownChanged);
        _screen?.UnregisterCallback<ClickEvent>(OnScreenClicked);
        _screen = null;
        _sourceControl = null;
        _sourceDropdown = null;
        _compositeImage = null;
        _inputImage = null;
    }

    void BindSourceDropdown()
    {
        if (_sourceDropdown == null) return;

        _sourceDropdown.UnregisterValueChangedCallback(OnSourceDropdownChanged);
        _sourceDropdown.choices = new List<string>(_sourceChoices);
        _sourceDropdown.SetEnabled(_sourceChoices.Count > 0);
        SetSelectedSource(_selectedSourceIndex);
        _sourceDropdown.RegisterValueChangedCallback(OnSourceDropdownChanged);
    }

    void UpdateControlVisibility() =>
        _sourceControl.style.display =
            _isControlHidden ? DisplayStyle.None : DisplayStyle.Flex;

    // The images ignore the pointer, so a click on an empty area hits the screen itself.
    // Clicks on the dropdown bubble up here with another target.
    void OnScreenClicked(ClickEvent click)
    {
        if (click.target != _screen) return;
        _isControlHidden = !_isControlHidden;
        UpdateControlVisibility();
    }

    void OnSourceDropdownChanged(ChangeEvent<string> change)
    {
        _selectedSourceIndex = _sourceDropdown.index;
        SourceSelectionChanged?.Invoke(_selectedSourceIndex);
    }
}

} // namespace Rvm.Demo
