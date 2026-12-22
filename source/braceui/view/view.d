module braceui.view.view;

import std.algorithm.comparison : clamp, max;
import std.math : isNaN;

import braceui.brace_renderer.brace_renderer;
import braceui.style.style;

import bindbc.sdl;

public abstract class View {
    protected BraceRenderer braceRenderer;

    public Style style;
    protected BoxFrame boxFrame;

    public this(Style style) {
        this.style = style;
        this.braceRenderer = new BraceRenderer();
    }

    abstract Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY);

    abstract void renderWithContent(SDL_Renderer* renderer);
    abstract void calculateRenderStyleWithContent();
    abstract void runEachFrameWithContent(SDL_Renderer* renderer);
    abstract void runEachEventWithContent(SDL_Event event);

    public void eachEvent(SDL_Event event) {
        return;
    }

    public void eachFrame(SDL_Renderer* renderer) {
        return;
    }

    public void render(SDL_Renderer* renderer) {
        this.braceRenderer.render(renderer, this.style);
    }

    public void calculateRenderStyle() {
        this.braceRenderer.calculateRenderStyle(this.style);
    }

    public Frame calculateOwnFrame(BoxConstraints boxConstraints, float beginX = 0.0f, float beginY = 0.0f) {
        float margin = this.style.margin.all;
        float padding = this.style.padding.all;

        float viewBeginX = beginX + margin;
        float viewBeginY = beginY + margin;

        float contentBeginX = viewBeginX + padding;
        float contentBeginY = viewBeginY + padding;

        Frame contentFrame = this.calculateContentFrame(
            boxConstraints,
            contentBeginX,
            contentBeginY
        );

        float viewWidth = contentFrame.width + padding * 2.0f;
        float viewHeight = contentFrame.height + padding * 2.0f;

        if (!isNaN(this.style.frame.width)) {
            viewWidth = this.style.frame.width;
        }
        if (!isNaN(this.style.frame.height)) {
            viewHeight = this.style.frame.height;
        }

        this.style.boxFrame = BoxFrame(
            beginX: viewBeginX,
            beginY: viewBeginY,
            width: viewWidth,
            height: viewHeight,
        );

        float totalWidth = viewWidth + margin * 2.0f;
        float totalHeight = viewHeight + margin * 2.0f;

        return Frame(
            width: totalWidth,
            height: totalHeight,
        );
    }
}