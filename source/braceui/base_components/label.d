module braceui.base_components.label;

import std.algorithm.comparison : max;

import braceui.style.style;
import braceui.view.views.leaf_view;

import bindbc.sdl;

class Label : LeafView {
    private string text = "";
    private SDL_Color textColor = SDL_Color(255, 255, 255, 255);
    private float scale = 1.0f;

    public this(
        Style style = Style(),
        string text = "",
        float scale = 1.0f,
        SDL_Color textColor = SDL_Color(255, 255, 255, 255)
    ) {
        super(style);
        this.text = text;
        this.scale = scale;
        this.textColor = textColor;
        this.calculateRenderStyle();
    }

    override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        return Frame(
            width: this.braceRenderer.measureTextWidth(text, scale),
            height: this.braceRenderer.measureTextHeight(text, scale)
        );
    }

    override public void calculateRenderStyle() {
        this.braceRenderer.calculateRenderStyle(this.style);
        this.braceRenderer.calculateText(text, scale, textColor);
    }

    override public void render(SDL_Renderer* renderer) {
        this.braceRenderer.render(renderer, this.style);
        this.braceRenderer.renderText(renderer, this.style);
    }
}