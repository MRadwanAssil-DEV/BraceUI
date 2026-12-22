module braceui.view.views.leaf_view;

import braceui.brace_renderer.brace_renderer;

import braceui.view.view;
import braceui.style.style;

import bindbc.sdl;

import std.math : isNaN;

public class LeafView : View {
    public this(Style style = Style()) {
        super(style);
    }

    public override void renderWithContent(SDL_Renderer* renderer) {
        this.render(renderer);
    }

    public override void calculateRenderStyleWithContent() {
        this.calculateRenderStyle();
    }

    public override void runEachEventWithContent(SDL_Event event) {
        this.eachEvent(event);
    }

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        this.eachFrame(renderer);
    }

    public override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        return Frame(beginX, beginY, width: 0, height: 0);
    }
}