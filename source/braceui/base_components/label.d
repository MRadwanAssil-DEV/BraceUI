module braceui.base_components.label;

import std.algorithm.comparison : max;
import std.math : round;
import std.string : toStringz;

import braceui.style.style;
import braceui.view.views.leaf_view;

import bindbc.sdl;

class Label : LeafView {
    private string _text = "";
    private SDL_Color _textColor = SDL_Color(255, 255, 255, 255);
    private float _scale = 1.0f;

    private float _charW = 8.0f;
    private float _charH = 8.0f;

    public this(
        string text = "",
        float scale = 1.0f,
        SDL_Color textColor = SDL_Color(255, 255, 255, 255)
    ) {
        super();
        this._text = text;
        this.scale = scale;
        this._textColor = textColor;
    }

    @property public string text() const {
        return _text;
    }

    @property public void text(string value) {
        _text = value;
    }

    @property public float scale() const {
        return _scale;
    }

    @property public void scale(float value) {
        _scale = max(0.1f, value);
    }

    @property public SDL_Color textColor() const {
        return _textColor;
    }

    @property public void textColor(SDL_Color value) {
        _textColor = value;
    }

    private float measureScaledWidth() const {
        if (_text.length == 0) return 0.0f;
        return cast(float) _text.length * _charW * _scale;
    }

    private float measureScaledHeight() const {
        if (_text.length == 0) return 0.0f;
        return _charH * _scale;
    }

    override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        return Frame(
            width: measureScaledWidth(),
            height: measureScaledHeight()
        );
    }

    override void eachFrame(SDL_Renderer* renderer) {
        if (renderer is null || _text.length == 0) {
            return;
        }

        float boxX = this.style.boxFrame.beginX;
        float boxY = this.style.boxFrame.beginY;
        float boxW = this.style.boxFrame.width;
        float boxH = this.style.boxFrame.height;

        if (boxW <= 0.0f || boxH <= 0.0f) {
            return;
        }

        float textW = measureScaledWidth();
        float textH = measureScaledHeight();

        float targetX = round(boxX + (boxW - textW) * 0.5f);
        float targetY = round(boxY + (boxH - textH) * 0.5f);

        float prevScaleX = 1.0f;
        float prevScaleY = 1.0f;
        SDL_GetRenderScale(renderer, &prevScaleX, &prevScaleY);

        SDL_SetRenderScale(renderer, _scale, _scale);
        scope(exit) SDL_SetRenderScale(renderer, prevScaleX, prevScaleY);

        SDL_SetRenderDrawColor(renderer, _textColor.r, _textColor.g, _textColor.b, _textColor.a);
        SDL_RenderDebugText(renderer, targetX / _scale, targetY / _scale, _text.toStringz());
    }
}