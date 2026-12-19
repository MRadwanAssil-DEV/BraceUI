import view;
import style;
import bindbc.sdl;

class GestureDetector : View {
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
    private bool isHolding = false;
    private SDL_FingerID activeFingerId = 0;
    private bool hasActiveTouch = false;

    public this(View[] children...) {
        super(children);
    }

    public GestureDetector canInteract(bool delegate() callback) {
        this.canInteractCallback = callback;
        return this;
    }

    public void onPressIn(SDL_Event event) {
        return;
    }

    public GestureDetector onPressIn(this This)(void delegate(SDL_Event event, This gestureDetector) callback) {
        auto self = cast(This) this;
        this.onPressInCallback = (SDL_Event event) { callback(event, self); };
        return this;
    }

    public void onRelease(SDL_Event event) {
        return;
    }

    public GestureDetector onRelease(this This)(void delegate(SDL_Event event, This gestureDetector) callback) {
        auto self = cast(This) this;
        this.onReleaseCallback = (SDL_Event event) { callback(event, self); };
        return this;
    }

    public void onHover(SDL_Event event) {
        return;
    }

    public GestureDetector onHover(this This)(void delegate(SDL_Event event, This gestureDetector) callback) {
        auto self = cast(This) this;
        this.onHoverCallback = (SDL_Event event) { callback(event, self); };
        return this;
    }

    public void onHoverIn(SDL_Event event) {
        return;
    }

    public GestureDetector onHoverIn(this This)(void delegate(SDL_Event event, This gestureDetector) callback) {
        auto self = cast(This) this;
        this.onHoverInCallback = (SDL_Event event) { callback(event, self); };
        return this;
    }

    public void onHoverOut(SDL_Event event) {
        return;
    }

    public GestureDetector onHoverOut(this This)(void delegate(SDL_Event event, This gestureDetector) callback) {
        auto self = cast(This) this;
        this.onHoverOutCallback = (SDL_Event event) { callback(event, self); };
        return this;
    }

    public void onHold(SDL_Event event) {
        return;
    }

    public GestureDetector onHold(this This)(void delegate(SDL_Event event, This gestureDetector) callback) {
        auto self = cast(This) this;
        this.onHoldCallback = (SDL_Event event) { callback(event, self); };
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

    private void resetInteractionState() {
        this.hovered = false;
        this.pressed = false;
        this.isHolding = false;
        this.hasActiveTouch = false;
        this.activeFingerId = 0;
        this.runnedHoverInAction = false;
    }

    private float touchToScreenX(float normX, SDL_Renderer* renderer = null) const {
        int w = 0, h = 0;
        if (renderer !is null && SDL_GetRenderOutputSize(renderer, &w, &h) && w > 0) {
            return normX * cast(float) w;
        }
        return normX * this.computedWidth;
    }

    private float touchToScreenY(float normY, SDL_Renderer* renderer = null) const {
        int w = 0, h = 0;
        if (renderer !is null && SDL_GetRenderOutputSize(renderer, &w, &h) && h > 0) {
            return normY * cast(float) h;
        }
        return normY * this.computedHeight;
    }

    private bool hitTest(float x, float y) const {
        immutable Spacing pad = this.style.padding;
        immutable float bx = this.beginX + this.transformX + pad.left;
        immutable float by = this.beginY + this.transformY + pad.top;
        immutable float innerW = this.computedWidth - pad.left - pad.right;
        immutable float innerH = this.computedHeight - pad.top - pad.bottom;

        if (innerW <= 0 || innerH <= 0) {
            return false;
        }

        return x >= bx && x <= bx + innerW
            && y >= by && y <= by + innerH;
    }

    private bool interactionAllowed() const {
        return this.canInteractCallback is null || this.canInteractCallback();
    }

    override public void eachMotionEvent(SDL_Event event) {
        if (!interactionAllowed()) {
            resetInteractionState();
            return;
        }

        if (event.type == SDL_EVENT_MOUSE_MOTION) {
            hovered = hitTest(event.motion.x, event.motion.y);

            if (!hovered) {
                pressed = false;
                if (this.runnedHoverInAction) {
                    runOnHoverOutAction(event);
                }
                this.runnedHoverInAction = false;
            } else {
                this.runOnHoverAction(event);
                if (!this.runnedHoverInAction) {
                    runOnHoverInAction(event);
                    this.runnedHoverInAction = true;
                }
            }

            if (isHolding) {
                runOnHoldAction(event);
            }
        } else if (event.type == SDL_EVENT_FINGER_MOTION) {
            if (this.hasActiveTouch && event.tfinger.fingerID != this.activeFingerId) {
                return;
            }

            immutable float tx = touchToScreenX(event.tfinger.x);
            immutable float ty = touchToScreenY(event.tfinger.y);
            hovered = hitTest(tx, ty);

            if (!hovered) {
                pressed = false;
                if (this.runnedHoverInAction) {
                    runOnHoverOutAction(event);
                }
                this.runnedHoverInAction = false;
            } else {
                this.runOnHoverAction(event);
                if (!this.runnedHoverInAction) {
                    runOnHoverInAction(event);
                    this.runnedHoverInAction = true;
                }
            }

            if (isHolding) {
                runOnHoldAction(event);
            }
        }
    }

    override public void eachFrame(SDL_Renderer* renderer) {
        if (!interactionAllowed()) {
            resetInteractionState();
            return;
        }

        if (this.hasActiveTouch) {
            if (!this.isHolding) {
                this.isHolding = true;
            }
            return;
        }

        if (SDL_GetMouseState(null, null) & SDL_BUTTON_LMASK) {
            if (this.hovered && !this.isHolding) {
                this.isHolding = true;
            }
        } else {
            this.isHolding = false;
            this.pressed = false;
        }
    }

    override public void eachEvent(SDL_Event event) {
        if (!interactionAllowed()) {
            resetInteractionState();
            return;
        }

        if (event.type == SDL_EVENT_MOUSE_BUTTON_DOWN) {
            if (hovered) {
                this.pressed = true;
                this.isHolding = true;
                runOnPressInAction(event);
            }
        } else if (event.type == SDL_EVENT_MOUSE_BUTTON_UP) {
            immutable bool wasPressed = this.pressed;
            this.pressed = false;
            this.isHolding = false;
            if (hovered && wasPressed) {
                runOnReleaseAction(event);
            }
        } else if (event.type == SDL_EVENT_FINGER_DOWN) {
            immutable float tx = touchToScreenX(event.tfinger.x);
            immutable float ty = touchToScreenY(event.tfinger.y);
            this.hovered = hitTest(tx, ty);

            if (hovered) {
                this.hasActiveTouch = true;
                this.activeFingerId = event.tfinger.fingerID;
                this.pressed = true;
                this.isHolding = true;
                if (!this.runnedHoverInAction) {
                    runOnHoverInAction(event);
                    this.runnedHoverInAction = true;
                }
                runOnPressInAction(event);
            }
        } else if (event.type == SDL_EVENT_FINGER_UP) {
            if (this.hasActiveTouch && event.tfinger.fingerID != this.activeFingerId) {
                return;
            }

            immutable float tx = touchToScreenX(event.tfinger.x);
            immutable float ty = touchToScreenY(event.tfinger.y);
            this.hovered = hitTest(tx, ty);

            immutable bool wasPressed = this.pressed;
            this.pressed = false;
            this.isHolding = false;
            this.hasActiveTouch = false;
            this.activeFingerId = 0;

            if (hovered && wasPressed) {
                runOnReleaseAction(event);
            }

            if (!hovered && this.runnedHoverInAction) {
                runOnHoverOutAction(event);
                this.runnedHoverInAction = false;
            }
        }
    }
}