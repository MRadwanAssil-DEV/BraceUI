import view;
import style;
import bindbc.sdl;

class Button : View {
    public void delegate() onClickCallback;
    public void delegate() onHoverCallback;
    public void delegate() onActiveCallback;
    public void delegate() onNoEventCallback;
    public bool delegate() canInteractCallback;

    private bool hovered = false;
    private bool pressed = false;

    public Button canInteract(bool delegate() callback) {
        this.canInteractCallback = callback;
        return this;
    }

    public void onClick() {
        return;
    }

    public Button onClick(this This)(void delegate(This button) callback) {
        auto self = cast(This) this;
        this.onClickCallback = () { callback(self); };
        return this;
    }

    public void onNoEvent() {
        return;
    }

    public Button onNoEvent(this This)(void delegate(This button) callback) {
        auto self = cast(This) this;
        this.onNoEventCallback = () { callback(self); };
        return self;
    }
    
    public void onActive() {
        return;
    }

    public Button onActive(this This)(void delegate(This button) callback) {
        auto self = cast(This) this;
        this.onActiveCallback = () { callback(self); };
        return self;
    }

    public void onHover() {
        return;
    }

    public Button onHover(this This)(void delegate(This button) callback) {
        auto self = cast(This) this;
        this.onHoverCallback = () { callback(self); };
        return self;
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
            return;
        }

        if (hovered) {
            this.onHover();
            if (this.onHoverCallback !is null) {
                this.onHoverCallback();
            }
        }
    }

    override public void eachEvent(SDL_Event event) {
        if (!interactionAllowed()) {
            hovered = false;
            pressed = false;
            return;
        }

        if (event.type == SDL_EVENT_MOUSE_BUTTON_DOWN && event.button.button == SDL_BUTTON_LEFT) {
            pressed = hitTest(event.button.x, event.button.y);
            if (pressed) {
                if (onActiveCallback !is null) {
                    this.onActiveCallback();
                }
                this.onActive();
            }
        } else if (event.type == SDL_EVENT_MOUSE_BUTTON_UP && event.button.button == SDL_BUTTON_LEFT) {
            bool wasPressed = pressed;
            pressed = false;
            hovered = hitTest(event.button.x, event.button.y);
            if (wasPressed && hovered) {
                this.onClick();
                if (onClickCallback !is null) {
                    this.onClickCallback();
                }
            }
        } else if (event.type != SDL_EVENT_MOUSE_MOTION) {
            if (this.onNoEventCallback !is null) {
                this.onNoEventCallback();
            }
            this.onNoEvent();
        }
    }
}
