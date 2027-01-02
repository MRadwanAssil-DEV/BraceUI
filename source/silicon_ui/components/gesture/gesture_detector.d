module silicon_ui.components.gesture.gesture_detector;

import silicon_ui.views.view;
import silicon_ui.views.wrapper_view;
import silicon_ui.pointer_router.pointer_router;
import silicon_ui.style.style;

import silicon_ui.sdl.sdl3_c;

public class GestureDetector : WrapperView {
    public float touchSlop = 10.0f;
    public ulong longPressMillis = 500;
    public bool holdDuringDrag = true;

    private bool delegate() canInteractHandler;
    private bool hovered;
    private bool pressed;
    private bool tracking;
    private bool dragging;
    private bool dragOccurred;
    private bool longPressFired;
    private bool hasStartEvent;
    private PointerEvent startEvent;
    private PointerEvent lastEvent;

    private void delegate(PointerEvent) onPressInHandler;
    private void delegate(PointerEvent) onPressOutHandler;
    private void delegate(PointerEvent) onTapHandler;
    private void delegate(PointerEvent) onLongPressHandler;
    private void delegate(PointerEvent) onDragHandler;
    private void delegate(PointerEvent) onHoldHandler;
    private void delegate(PointerEvent) onCancelHandler;
    private void delegate(PointerEvent) onHoverInHandler;
    private void delegate(PointerEvent) onHoverHandler;
    private void delegate(PointerEvent) onHoverOutHandler;

    private bool onDragHasHandler = false;
    private bool onTapHasHandler = false;

    public auto ref onPressIn(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onPressInHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onPressOut(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onPressOutHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onTap(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onTapHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        this.onTapHasHandler = (cb !is null);
        return cast(This) this;
    }
    public auto ref onLongPress(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onLongPressHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onDrag(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onDragHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        this.onDragHasHandler = (cb !is null);
        return cast(This) this;
    }
    public auto ref onHold(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onHoldHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onCancel(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onCancelHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onHoverIn(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onHoverInHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onHover(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onHoverHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onHoverOut(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onHoverOutHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }

    public this(View child = null) {
        super(child);
        this.pointerEvents(POINTER_EVENTS.BLOCK);
    }

    public This canInteract(this This)(bool delegate() callback) {
        auto self = cast(This) this;
        GestureDetector base = self;
        if (base !is null) base.canInteractHandler = callback;
        return self;
    }

    public bool isPressed() const { return this.pressed; }
    public bool isHovered() const { return this.hovered; }
    public bool isDragging() const { return this.dragging; }
    public bool isTracking() const { return this.tracking; }

    protected bool canInteractOverride() { return true; }
    protected bool hasDragOverride() const { return false; }
    protected bool hasTapOverride() const { return false; }
    protected void onPressIn(PointerEvent event) {}
    protected void onPressOut(PointerEvent event) {}
    protected void onTap(PointerEvent event) {}
    protected void onLongPress(PointerEvent event) {}
    protected void onDrag(PointerEvent event) {}
    protected void onHold(PointerEvent event) {}
    protected void onCancel(PointerEvent event) {}
    protected void onHoverIn(PointerEvent event) {}
    protected void onHover(PointerEvent event) {}
    protected void onHoverOut(PointerEvent event) {}

    public override void handlePointer(PointerEvent event) {
        if (!this.interactionAllowed()) {
            this.cancel(event);
            return;
        }

        if (event.phase == POINTER_PHASE.DOWN) {
            if (this.tracking || !event.inside) return;
            this.tracking = true;
            this.dragging = false;
            this.dragOccurred = false;
            this.longPressFired = false;
            this.hasStartEvent = true;
            this.startEvent = event;
            this.lastEvent = event;
            this.setPressed(true, event);
            return;
        }

        if (!this.tracking || !this.hasStartEvent || event.pointer != this.startEvent.pointer) return;

        final switch (event.phase) {
            case POINTER_PHASE.DOWN:
                break;
            case POINTER_PHASE.MOVE: {
                const float totalX = event.x - this.startEvent.x;
                const float totalY = event.y - this.startEvent.y;
                if (!this.dragging
                    && totalX * totalX + totalY * totalY > this.touchSlop * this.touchSlop) {
                    this.dragging = true;
                    this.dragOccurred = true;
                }

                PointerEvent moveEvent = event;
                moveEvent.deltaX = event.x - this.lastEvent.x;
                moveEvent.deltaY = event.y - this.lastEvent.y;
                this.lastEvent = moveEvent;

                if (this.dragging) {
                    this.onDrag(moveEvent);
                    this.emit(this.onDragHandler, moveEvent);
                }
                break;
            }
            case POINTER_PHASE.UP: {
                PointerEvent upEvent = event;
                upEvent.deltaX = event.x - this.lastEvent.x;
                upEvent.deltaY = event.y - this.lastEvent.y;

                const bool hadDrag = this.dragOccurred
                    && (this.onDragHasHandler || this.hasDragOverride());
                const bool hasTap = this.onTapHasHandler || this.hasTapOverride();
                const bool tapped = this.pressed && event.inside
                    && !hadDrag && (!this.longPressFired || hasTap);

                this.tracking = false;
                this.dragging = false;
                this.hasStartEvent = false;
                this.setPressed(false, upEvent);
                if (tapped) {
                    this.onTap(upEvent);
                    this.emit(this.onTapHandler, upEvent);
                }
                this.dragOccurred = false;
                break;
            }
            case POINTER_PHASE.CANCEL:
                this.cancel(event);
                break;
        }
    }

    public override void handleHover(bool inside, PointerEvent event) {
        const bool next = inside && this.interactionAllowed();
        if (next != this.hovered) {
            this.hovered = next;
            if (next) {
                this.onHoverIn(event);
                this.emit(this.onHoverInHandler, event);
            } else {
                this.onHoverOut(event);
                this.emit(this.onHoverOutHandler, event);
            }
        } else if (next) {
            this.onHover(event);
            this.emit(this.onHoverHandler, event);
        }
    }

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        if (this.tracking && !this.interactionAllowed()) {
            this.cancel(this.hasStartEvent ? this.lastEvent : PointerEvent.init);
        } else if (this.tracking && this.pressed && this.hasStartEvent) {
            if (this.holdDuringDrag || !this.dragging) {
                this.onHold(this.lastEvent);
                this.emit(this.onHoldHandler, this.lastEvent);
            }
            if (!this.dragging && !this.longPressFired
                && SDL_GetTicks() - this.startEvent.time >= this.longPressMillis) {
                this.longPressFired = true;
                if (!this.onTapHasHandler && !this.hasTapOverride()) {
                    this.onLongPress(this.lastEvent);
                    this.emit(this.onLongPressHandler, this.lastEvent);
                }
            }
        }
        super.runEachFrameWithContent(renderer);
    }

    private bool interactionAllowed() {
        if (!this.canInteractOverride()) return false;
        return this.canInteractHandler is null || this.canInteractHandler();
    }

    private void setPressed(bool value, PointerEvent event) {
        if (value == this.pressed) return;
        this.pressed = value;
        if (value) {
            this.onPressIn(event);
            this.emit(this.onPressInHandler, event);
        } else {
            this.onPressOut(event);
            this.emit(this.onPressOutHandler, event);
        }
    }

    private void cancel(PointerEvent event) {
        if (!this.tracking) return;
        this.tracking = false;
        this.dragging = false;
        this.dragOccurred = false;
        this.hasStartEvent = false;
        this.setPressed(false, event);
        this.onCancel(event);
        this.emit(this.onCancelHandler, event);
    }

    private void emit(void delegate(PointerEvent) handler, PointerEvent event) {
        if (handler !is null) handler(event);
    }
}
