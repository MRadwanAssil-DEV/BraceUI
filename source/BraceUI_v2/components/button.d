import view;
import style;
import bindbc.sdl;

class Button : View {
    public bool delegate() canInteractCallback;

    public void delegate() onHoverInCallback;
    public void delegate() onHoverOutCallback;

    public void delegate() onPressInCallback;
    public void delegate() onReleaseCallback;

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

    public void onPressIn() {
        return;
    }

    public Button onPressIn(this This)(void delegate(This button) callback) {
        auto self = cast(This) this;
        this.onPressInCallback = () { callback(self); };
        return this;
    }

    public void onRelease() {
        return;
    }

    public Button onRelease(this This)(void delegate(This button) callback) {
        auto self = cast(This) this;
        this.onReleaseCallback = () { callback(self); };
        return this;
    }

    public void onHoverIn() {
        return;
    }

    public Button onHoverIn(this This)(void delegate(This button) callback) {
        auto self = cast(This) this;
        this.onHoverInCallback = () { callback(self); };
        return this;
    }

    public void onHoverOut() {
        return;
    }

    public Button onHoverOut(this This)(void delegate(This button) callback) {
        auto self = cast(This) this;
        this.onHoverOutCallback = () { callback(self); };
        return this;
    }


    public void runOnPressInAction() {
        this.onPressIn();
        if (this.onPressInCallback !is null) {
            this.onPressInCallback();
        }
    }

    public void runOnReleaseAction() {
        this.onRelease();
        if (this.onReleaseCallback !is null) {
            this.onReleaseCallback();
        }
    }

    public void runOnHoverInAction() {
        this.onHoverIn();
        if (this.onHoverInCallback !is null) {
            this.onHoverInCallback();
        }
    }

    public void runOnHoverOutAction() {
        this.onHoverOut();
        if (this.onHoverOutCallback !is null) {
            this.onHoverOutCallback();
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
                runOnHoverOutAction();
            }
            this.runnedHoverInAction = false;
            return;
        }

        if (hovered) {
            if (!this.runnedHoverInAction) {
                runOnHoverInAction();
                this.runnedHoverInAction = true;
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
            runOnPressInAction();
        } else if (event.type == SDL_EVENT_MOUSE_BUTTON_UP) {
            runOnReleaseAction();
        }
    }
}
