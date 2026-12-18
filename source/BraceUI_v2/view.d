import std.algorithm.comparison : max;
import std.math : isNaN;
import renderer;
import style;
import style_builder;
import bindbc.sdl;

public class View : StyleBuilder {
    protected View[] children;
    protected void delegate (SDL_Renderer* renderer) eachFrameCallback;
    protected void delegate (SDL_Event event) eachEventCallback;
    protected void delegate (SDL_Event event) eachMotionEventCallback;

    public this(View[] children...) {
        this.children = children.dup;
        if (auto child = this.content()) {
            if (!this.hasExplicitBackgroundColor) {
                this.style.backgroundColor = Color(0, 0, 0, 0);
            }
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

    protected void measureLayout() {
        immutable bool isRow = (this.flexDirection == FLEX_DIRECTION.ROW);

        float contentWidth = 0;
        float contentHeight = 0;

        foreach (child; this.children) {
            if (child is null) continue;
            child.measureLayout();

            immutable float outerW = child.layoutFrame.width + child.marginLeft + child.marginRight;
            immutable float outerH = child.layoutFrame.height + child.marginTop + child.marginBottom;

            if (isRow) {
                contentWidth += outerW;
                contentHeight = max(contentHeight, outerH);
            } else {
                contentWidth = max(contentWidth, outerW);
                contentHeight += outerH;
            }
        }

        immutable float paddingX = this.paddingLeft + this.paddingRight;
        immutable float paddingY = this.paddingTop + this.paddingBottom;

        float computedWidth = this.style.frame.width.isNaN
            ? contentWidth + paddingX
            : this.style.frame.width;
        if (this.minimumWidth >= 0) {
            computedWidth = max(computedWidth, this.minimumWidth);
        }
        this.layoutFrame.width = computedWidth;

        float computedHeight = this.style.frame.height.isNaN
            ? contentHeight + paddingY
            : this.style.frame.height;
        if (this.minimumHeight >= 0) {
            computedHeight = max(computedHeight, this.minimumHeight);
        }
        this.layoutFrame.height = computedHeight;
    }

    protected void layoutChildren() {
        immutable bool isRow = (this.flexDirection == FLEX_DIRECTION.ROW);
        immutable float originX = this.layoutFrame.beginX + this.paddingLeft + this.transformX;
        immutable float originY = this.layoutFrame.beginY + this.paddingTop + this.transformY;

        float cursorX = 0;
        float cursorY = 0;

        foreach (child; this.children) {
            if (child is null) continue;

            if (isRow) {
                child.begin(originX + cursorX + child.marginLeft, originY + child.marginTop);
                cursorX += child.marginLeft + child.layoutFrame.width + child.marginRight;
            } else {
                child.begin(originX + child.marginLeft, originY + cursorY + child.marginTop);
                cursorY += child.marginTop + child.layoutFrame.height + child.marginBottom;
            }

            child.layoutChildren();
        }
    }

    public void calculateLayout() {
        this.measureLayout();
        this.layoutChildren();
    }

    public void eachFrame(SDL_Renderer* renderer) {
        return;
    }

    public void eachEvent(SDL_Event event) {
        return;
    }

    public void eachMotionEvent(SDL_Event event) {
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

    public This eachMotionEvent(this This)(void delegate(SDL_Event event, This view) callback) {
        auto self = cast(This) this;
        this.eachMotionEventCallback = (SDL_Event event) {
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
        Renderer.renderStyle(renderer, this.style, this.layoutFrame);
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

    public void runEachMotionEventForEachChild(SDL_Event event) {
        if (this.eachMotionEventCallback !is null) {
            this.eachMotionEventCallback(event);
        }
        this.eachMotionEvent(event);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEachMotionEventForEachChild(event);
            }
        }
    }

    public void render(SDL_Renderer* renderer) {
        Renderer.renderStyle(renderer, this.style, this.layoutFrame);
        foreach (child; this.children) {        
            if (child !is null) {
                child.render(renderer);         
            }
        }
    }
}
