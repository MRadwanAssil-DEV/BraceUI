import view;
import style;
import bindbc.sdl;

class Button : View {
    public bool delegate() canInteractCallback;

    public void delegate(SDL_Event event) onHoverCallback;
    public void delegate(SDL_Event event) onHoverInCallback;
    public void delegate(SDL_Event event) onHoverOutCallback;

    public void delegate(SDL_Event event) onPressInCallback;
    public void delegate(SDL_Event event) onReleaseCallback;

    public void delegate(SDL_Event event) onHoldCallback;

    private bool hovered = false;
    private bool pressed = false;
    private bool runnedHoverInAction = false;

    public this(View[] children...) {
        super(children);
    }

    public Button canInteract(bool delegate() callback) {
        this.canInteractCallback = callback;
        return this;
    }

    public void onPressIn(SDL_Event event) {
        return;
    }

    public Button onPressIn(this This)(void delegate(SDL_Event event, This button) callback) {
        auto self = cast(This) this;
        this.onPressInCallback = () { callback(self); };
        return this;
    }

    public void onRelease(SDL_Event event) {
        return;
    }

    public Button onRelease(this This)(void delegate(SDL_Event event, This button) callback) {
        auto self = cast(This) this;
        this.onReleaseCallback = () { callback(self); };
        return this;
    }

    public void onHover(SDL_Event event) {
        return;
    }

    public Button onHover(this This)(void delegate(SDL_Event event, This button) callback) {
        auto self = cast(This) this;
        this.onHoverCallback = () { callback(self); };
        return this;
    }

    public void onHoverIn(SDL_Event event) {
        return;
    }

    public Button onHoverIn(this This)(void delegate(SDL_Event event, This button) callback) {
        auto self = cast(This) this;
        this.onHoverInCallback = () { callback(self); };
        return this;
    }

    public void onHoverOut(SDL_Event event) {
        return;
    }

    public Button onHoverOut(this This)(void delegate(SDL_Event event, This button) callback) {
        auto self = cast(This) this;
        this.onHoverOutCallback = () { callback(self); };
        return this;
    }

    public void onHold(SDL_Event event) {
        return;
    }

    public Button onHold(this This)(void delegate(SDL_Event event, This button) callback) {
        auto self = cast(This) this;
        this.onHoldCallback = () { callback(self); };
        return this;
    }



    public void runOnPressInAction(SDL_Event event) {
        this.onPressIn(event);
        if (this.onPressInCallback !is null) {
            this.onPressInCallback(event);
        }
    }

    public void runOnReleaseAction(SDL_Event event) {
        this.onRelease(event);
        if (this.onReleaseCallback !is null) {
            this.onReleaseCallback(event);
        }
    }

    public void runOnHoverInAction(SDL_Event event) {
        this.onHoverIn(event);
        if (this.onHoverInCallback !is null) {
            this.onHoverInCallback(event);
        }
    }

    public void runOnHoverOutAction(SDL_Event event) {
        this.onHoverOut(event);
        if (this.onHoverOutCallback !is null) {
            this.onHoverOutCallback(event);
        }
    }

    public void runOnHoldAction(SDL_Event event) {
        this.onHold(event);
        if (this.onHoldCallback !is null) {
            this.onHoldCallback(event);
        }
    }

    public void runOnHoverAction(SDL_Event event) {
        this.onHover(event);
        if (this.onHoverCallback !is null) {
            this.onHoverCallback(event);
        }
    }


    private bool hitTest(float x, float y) const {
        immutable float bx = this.beginX + this.transformX;
        immutable float by = this.beginY + this.transformY;
        return x >= bx && x <= bx + this.computedWidth
            && y >= by && y <= by + this.computedHeight;
    }

    private bool interactionAllowed() const {
        return this.canInteractCallback is null || this.canInteractCallback();
    }

    override public void eachMotionEvent(SDL_Event event) {
        if (!interactionAllowed()) {
            hovered = false;
            pressed = false;
            return;
        }

        hovered = hitTest(event.motion.x, event.motion.y);

        if (!hovered) {
            pressed = false;
            if (this.runnedHoverInAction) {
                runOnHoverOutAction(event);
            }
            this.runnedHoverInAction = false;
            return;
        }

        if (hovered) {
            this.runOnHoverAction(event);
            if (!this.runnedHoverInAction) {
                runOnHoverInAction(event);
                this.runnedHoverInAction = true;
            }
            if (event.type == SDL_EVENT_MOUSE_BUTTON_DOWN) {
                runOnHoldAction(event);
            }
        }
    }

    override public void eachEvent(SDL_Event event) {
        if (!interactionAllowed()) {
            this.hovered = false;
            this.pressed = false;
            return;
        }

        if (!hovered) return;

        if (event.type == SDL_EVENT_MOUSE_BUTTON_DOWN) {
            this.pressed = true;
            runOnPressInAction(event);
        } else if (event.type == SDL_EVENT_MOUSE_BUTTON_UP) {
            runOnReleaseAction(event);
        }
    }
}
