module braceui.view.views.leaf_view;

import braceui.brace_renderer.brace_renderer;

import braceui.view.view;
import braceui.style.style;

import bindbc.sdl;

import std.math : isNaN;

public class LeafView : View {
    public override void renderWithContent(SDL_Renderer* renderer) {
        this.render(renderer);
    }

    public override void calculateRenderStyleWithContent() {
        this.calculateRenderStyle();
    }

    public override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        return Frame(beginX, beginY, width: 0, height: 0);
    }
}