module braceui.view.views.wrapper_view;

import std.math : isNaN;

import braceui.brace_renderer.brace_renderer;
import braceui.style.style;
import braceui.view.view;

import bindbc.sdl;

public class WrapperView : View {
    protected View child;

    public this(View child = null) {
        this.child = child;
        View content = this.content();
        this.child = (content is null) ? child : content ;
        super();
    }

    public override void renderWithContent(SDL_Renderer* renderer) {
        this.render(renderer);
        if (this.child !is null) {
            this.child.renderWithContent(renderer);
        }
    }

    public override void calculateRenderStyleWithContent() {
        this.calculateRenderStyle();
        if (this.child !is null) {
            this.child.calculateRenderStyleWithContent();
        }
    }

    public override void runEachEventWithContent(SDL_Event event) {
        this.eachEvent(event);
        if (this.child !is null) {
            this.child.runEachEventWithContent(event);
        }
    }

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        this.eachFrame(renderer);
        if (this.child !is null) {
            this.child.runEachFrameWithContent(renderer);
        }
    }

    public override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        if (this.child is null) {
            return Frame(beginX, beginY, 0.0f, 0.0f);
        }

        Frame childFrame = this.child.calculateOwnFrame(boxConstraints, beginX, beginY);

        float childW = !isNaN(childFrame.width) ? childFrame.width : 0.0f;
        float childH = !isNaN(childFrame.height) ? childFrame.height : 0.0f;

        return Frame(
            beginX,
            beginY,
            childW,
            childH,
        );
    }

    public View content() {
        return null;
    }
}