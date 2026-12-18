import std.algorithm.comparison : min;
import std.math : isNaN;
import renderer;
import style_builder;
import bindbc.sdl;

public class View : StyleBuilder {
    protected View[] children;
    protected void delegate (SDL_Renderer* renderer) eachFrameCallback;
    protected void delegate (SDL_Event event) eachEventCallback;

    public this(View[] children...) {
        this.children = children.dup;
        if (auto child = this.content()) {
            this.children ~= child;
        }
    }

    public View content() {
        return null;
    }

    public This setReference(this This, V)(ref V view) if (is(This : V)) {
        view = cast(This) this;
        return cast(This) this;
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

    public void eachFrame(this This)(SDL_Renderer* renderer) {
        return;
    }

    public void eachEvent(this This)(SDL_Event event) {
        return;
    }

    public This eachFrame(this This)(void delegate(SDL_Renderer* renderer, This view) callback) {
        auto self = cast(This) this;
        this.eachFrameCallback = (SDL_Renderer* renderer) {
            callback(renderer, self);
        };
        return self;
    }

    public This eachEvent(this This)(void delegate(SDL_Event event, This view) callback) {
        auto self = cast(This) this;
        this.eachEventCallback = (SDL_Event event) {
            callback(event, self);
        };
        return self;
    }

    public void runEachEventForEachChild(SDL_Event event) {
        if (this.eachEventCallback !is null) {
            this.eachEventCallback(event);
        }
        this.eachEvent(event);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEachEventForEachChild(event);
            }
        }
    }

    public void runEachFrameForEachChild(SDL_Renderer* renderer) {
        this.render(renderer);
        if (this.eachFrameCallback !is null) {
            this.eachFrameCallback(renderer);
        }
        this.eachFrame(renderer);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEachFrameForEachChild(renderer);
            }
        }
    }

    public void render(SDL_Renderer* renderer) {
        Renderer.renderStyle(renderer, this.style);
        foreach (child; this.children) {        
            if (child !is null) {
                child.render(renderer);         
            }
        }
    }
}
