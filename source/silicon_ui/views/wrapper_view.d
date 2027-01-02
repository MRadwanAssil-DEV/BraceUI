module silicon_ui.views.wrapper_view;

import std.math : PI, abs, cos, floor, isFinite, isNaN, pow, round, sin, exp, sqrt;
import std.algorithm.comparison : max, min, clamp;

import silicon_ui.views.view;

import silicon_ui.style.style;

import silicon_ui.sdl.sdl3_c;

public class WrapperView : View {
    public View child;

    public this(View child = null) {
        super();
        this.child = child;
        View content = this.content();
        if (content !is null) this.child = content;
        if (this.child !is null) this.child.parentReference = this;
    }

    public View content() {
        return null;
    }

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        this.eachFrame(renderer);
        if (this.eachFrameHandler !is null) this.eachFrameHandler(renderer);
        if (this.child !is null) this.child.runEachFrameWithContent(renderer);
    }

    public override void runEachEventWithContent(SDL_Event event) {
        this.eachEvent(event);
        if (this.eachEventHandler !is null) this.eachEventHandler(event);
        if (this.child !is null) this.child.runEachEventWithContent(event);
    }

    public override void eachChild(scope void delegate(View child) visit) {
        if (this.child !is null) visit(this.child);
    }

    public override void runEachAnimationForEachChild(ulong ticks) {
        if (this.child !is null) {
            this.child.runEachAnimationForEachChild(ticks);
        }
    
        if (this.animations.length == 0) return;

        for (size_t i = 0; i < this.animations.length; ) {
            auto anim = &this.animations[i];
            anim.getValue(ticks);

            if (anim.isFinished) {
                this.animations = this.animations[0 .. i] ~ this.animations[i + 1 .. $];
            } else {
                i++;
            }
        }
    }

    public override Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        if (this.child is null) return Frame(beginX, beginY, 0.0f, 0.0f);

        immutable bool isHorizontal = this.layoutStyle.direction == AXIS.HORIZONTAL;

        float childMinW = 0.0f;
        float childMinH = 0.0f;

        immutable bool isStack = this.layoutStyle.direction == AXIS.STACK;
        immutable bool stretched = this.layoutStyle.crossAlignment == CROSS_ALIGNMENT.STRETCH;

        if (stretched && !isHorizontal && boxConstraints.maxWidth.isFinite
            && isNaN(this.child.layoutStyle.width) && isNaN(this.child.layoutStyle.percentWidth)) {
            childMinW = boxConstraints.maxWidth;
        }
        if (stretched && (isHorizontal || isStack) && boxConstraints.maxHeight.isFinite
            && isNaN(this.child.layoutStyle.height) && isNaN(this.child.layoutStyle.percentHeight)) {
            childMinH = boxConstraints.maxHeight;
        }

        immutable Frame childFrame = this.child.calculateOwnFrame(beginX, beginY,
            BoxConstraints(childMinW, childMinH, boxConstraints.maxWidth, boxConstraints.maxHeight));

        immutable float finalW = max(childFrame.width, boxConstraints.minWidth);
        immutable float finalH = max(childFrame.height, boxConstraints.minHeight);
        immutable float freeW = finalW - childFrame.width;
        immutable float freeH = finalH - childFrame.height;

        this.child.move(
            isHorizontal ? this.mainOffset(freeW) : this.crossOffset(freeW),
            isHorizontal ? this.crossOffset(freeH) : this.mainOffset(freeH));

        return Frame(beginX, beginY, finalW, finalH);
    }

    private float mainOffset(float free) const {
        final switch (this.layoutStyle.mainAlignment) {
            case MAIN_ALIGNMENT.START:
                return 0.0f;
            case MAIN_ALIGNMENT.CENTER:
            case MAIN_ALIGNMENT.SPACE_BETWEEN:
            case MAIN_ALIGNMENT.SPACE_AROUND:
            case MAIN_ALIGNMENT.SPACE_EVENLY:
                return free * 0.5f;
            case MAIN_ALIGNMENT.END:
                return free;
        }
    }

    private float crossOffset(float free) const {
        final switch (this.layoutStyle.crossAlignment) {
            case CROSS_ALIGNMENT.START:
            case CROSS_ALIGNMENT.STRETCH:
                return 0.0f;
            case CROSS_ALIGNMENT.CENTER:
                return free * 0.5f;
            case CROSS_ALIGNMENT.END:
                return free;
        }
    }
}
