import std.algorithm.comparison : min;
import std.math : isNaN;
import renderer;
import style_builder;
import bindbc.sdl;

public class ViewBase(T) : StyleBuilder!T {
    protected View[] children;

    public this(View[] children...) {
        this.children = children.dup;
        if (auto child = this.content()) {
            this.children ~= child;
        }
    }

    public View content() {
        return null;
    }

    public T setReference(ref ViewBase viewBase) {
        viewBase = cast(T) this;
        return cast(T) this;
    }

    public void calculateLayout() {
        float contentWidth = 0;
        float contentHeight = 0;

        foreach (child; this.children) {
            if (child is null) continue;
            child.calculateLayout();
            if (!child.width.isNaN) contentWidth += child.width;
            if (!child.height.isNaN) contentHeight += child.height;
        }

        if (this.width.isNaN) {
            float computedWidth = contentWidth;
            if (this.minimumWidth >= 0) {
                computedWidth = min(computedWidth, this.minimumWidth);
            }
            this.width(computedWidth);
        }

        if (this.height.isNaN) {
            float computedHeight = contentHeight;
            if (this.minimumHeight >= 0) {
                computedHeight = min(computedHeight, this.minimumHeight);
            }
            this.height(computedHeight);
        }
    }

    public void render(SDL_Renderer* renderer) {
        Renderer.renderStyle(renderer, this.style);
        foreach(child; this.children) {
            if (child !is null) {
                child.render(renderer);
            }
        }
    }
}

public class View : ViewBase!View {

}