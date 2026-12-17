module view;

import std.algorithm.comparison : min;
import std.math : isNaN;
import renderer;
import style_builder;
import bindbc.sdl;

public interface IView {
    void calculateLayout();
    void render(SDL_Renderer* renderer);
}

public class View(T) : StyleBuilder!T, IView {
    protected View[] children;

    public this(View[] children...) {
        this.children = children.dup;
        if (auto child = this.content()) {
            this.children ~= child;
        }
    }

    public this(View child) {
        if (child !is null) {
            this.children ~= child;
        }
        if (auto ownContent = this.content()) {
            this.children ~= ownContent;
        }
    }

    public T opCall(View[] children...) {
        this.children ~= children;
        return cast(T) this;
    }

    public T opCall(View child) {
        if (child !is null) {
            this.children ~= child;
        }
        return cast(T) this;
    }

    public T opCall() {
        return cast(T) this;
    }

    public T setReference(ref T view) {
        view = cast(T) this;
        return cast(T) this;
    }

    override public void calculateLayout() {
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

    override public void render(SDL_Renderer* renderer) {
        Renderer.renderStyle(renderer, this.style);
        foreach (child; this.children) {
            if (child !is null) {
                child.render(renderer);
            }
        }
    }

    public IView content() {
        return null;
    }
}

public class Container : View!Container { }