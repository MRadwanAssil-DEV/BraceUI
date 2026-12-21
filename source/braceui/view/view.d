module braceui.view.view;

import std.algorithm.comparison : clamp;
import std.math : isNaN;

import braceui.brace_renderer.brace_renderer;
import braceui.style.style;

import bindbc.sdl;

public abstract class View {
    protected void delegate(SDL_Renderer* renderer) eachFrameCallback;
    protected void delegate(SDL_Event event) eachEventCallback;
    protected void delegate(SDL_Event event) eachMotionEventCallback;
    
    public Style style;

    abstract Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY);

    public void render(SDL_Renderer* renderer) {
        BraceRenderer.renderStyle(renderer, this.style);
    }

    public Frame calculateOwnFrame(BoxConstraints boxConstraints) {
        Frame contentFrame = this.calculateContentFrame(boxConstraints,
            this.style.frame.beginX, this.style.frame.beginY
        );

        float baseWidth = !isNaN(this.style.frame.width) ?
            this.style.frame.width :
            (!isNaN(contentFrame.width) ? contentFrame.width : 0.0f);

        float baseHeight = !isNaN(this.style.frame.height) ?
            this.style.frame.height :
            (!isNaN(contentFrame.height) ? contentFrame.height : 0.0f);

        float marginAll = !isNaN(this.style.margin.all) ? this.style.margin.all : 0.0f;
        float paddingAll = !isNaN(this.style.padding.all) ? this.style.padding.all : 0.0f;

        float totalWidth = baseWidth + paddingAll + marginAll;
        float totalHeight = baseHeight + paddingAll + marginAll;

        float minW = !isNaN(boxConstraints.minWidth) ? boxConstraints.minWidth : 0.0f;
        float maxW = !isNaN(boxConstraints.maxWidth) ? boxConstraints.maxWidth : float.infinity;
        float minH = !isNaN(boxConstraints.minHeight) ? boxConstraints.minHeight : 0.0f;
        float maxH = !isNaN(boxConstraints.maxHeight) ? boxConstraints.maxHeight : float.infinity;

        Frame frame;
        frame.beginX = !isNaN(contentFrame.beginX) ? contentFrame.beginX : 0.0f;
        frame.beginY = !isNaN(contentFrame.beginY) ? contentFrame.beginY : 0.0f;
        frame.width = clamp(totalWidth, minW, maxW);
        frame.height = clamp(totalHeight, minH, maxH);

        return frame;
    }
}
