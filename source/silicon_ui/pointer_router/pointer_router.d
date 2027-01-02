module silicon_ui.pointer_router.pointer_router;

import silicon_ui.views.view;
import silicon_ui.sdl.sdl3_c;
import silicon_ui.style.style;

import std.algorithm.searching : any, canFind;

public class PointerRouter {
    private View[][PointerId] captures;
    private View[] hovered;

    public void handle(const ref SDL_Event event, View[] roots) {
        switch (event.type) {
            case SDL_EVENT_MOUSE_BUTTON_DOWN:
            case SDL_EVENT_MOUSE_BUTTON_UP: {
                if (event.button.which == SDL_TOUCH_MOUSEID || event.button.button != SDL_BUTTON_LEFT) break;
                const buttonPhase = event.type == SDL_EVENT_MOUSE_BUTTON_DOWN ? POINTER_PHASE.DOWN : POINTER_PHASE.UP;
                this.route(PointerId(false, 0), buttonPhase, event.button.x, event.button.y, roots);
                break;
            }
            case SDL_EVENT_MOUSE_MOTION: {
                if (event.motion.which == SDL_TOUCH_MOUSEID) break;
                this.route(PointerId(false, 0), POINTER_PHASE.MOVE, event.motion.x, event.motion.y, roots);
                break;
            }
            case SDL_EVENT_FINGER_DOWN:
            case SDL_EVENT_FINGER_MOTION:
            case SDL_EVENT_FINGER_UP:
            case SDL_EVENT_FINGER_CANCELED: {
                POINTER_PHASE fingerPhase = POINTER_PHASE.MOVE;
                if (event.type == SDL_EVENT_FINGER_DOWN) fingerPhase = POINTER_PHASE.DOWN;
                else if (event.type == SDL_EVENT_FINGER_UP) fingerPhase = POINTER_PHASE.UP;
                else if (event.type == SDL_EVENT_FINGER_CANCELED) fingerPhase = POINTER_PHASE.CANCEL;
                this.route(PointerId(true, event.tfinger.fingerID), fingerPhase,
                    event.tfinger.x, event.tfinger.y, roots);
                break;
            }
            case SDL_EVENT_WINDOW_MOUSE_LEAVE: {
                if (PointerId(false, 0) !in this.captures) this.clearHover();
                break;
            }
            case SDL_EVENT_WINDOW_FOCUS_LOST: {
                this.cancelAll();
                break;
            }
            default:
                break;
        }
    }

    private PointerEvent makeEvent(PointerId id, POINTER_PHASE phase, float x, float y) {
        PointerEvent result;
        result.pointer = id;
        result.phase = phase;
        result.x = x;
        result.y = y;
        result.time = SDL_GetTicks();
        return result;
    }

    private void route(PointerId id, POINTER_PHASE phase, float x, float y, View[] roots) {
        auto event = this.makeEvent(id, phase, x, y);
        if (phase == POINTER_PHASE.DOWN) this.captures[id] = this.hitTest(x, y, roots);

        View[] targets = this.captures.get(id, null);
        foreach (view; targets) {
            if (!this.isAttached(view, roots)) continue;
            event.inside = view.containsPoint(x, y);
            view.handlePointer(event);
        }

        if (phase == POINTER_PHASE.UP || phase == POINTER_PHASE.CANCEL) this.captures.remove(id);
        if (id.touch) return;

        View[] under;
        if (id in this.captures) {
            foreach (view; this.captures[id]) {
                if (view.containsPoint(x, y)) under ~= view;
            }
        } else {
            under = this.hitTest(x, y, roots);
        }
        this.updateHover(under, event);
    }

    private View[] hitTest(float x, float y, View[] roots) {
        View[] hits;
        foreach_reverse (root; roots) {
            if (this.collect(root, x, y, hits)) break;
        }
        return hits;
    }

    private bool collect(View view, float x, float y, ref View[] hits) {
        if (view.pointerEvents() == POINTER_EVENTS.NONE) return false;

        View[] children;
        view.eachChild((View child) { children ~= child; });

        bool occluded = false;
        foreach_reverse (child; children) {
            if (this.collect(child, x, y, hits)) {
                occluded = true;
                break;
            }
        }

        const bool claimed = hits.any!(hit => hit.pointerEvents() == POINTER_EVENTS.BLOCK);
        if (claimed || !view.containsPoint(x, y)) return occluded || claimed;

        hits ~= view;
        return occluded || view.blocksPointer();
    }

    private void updateHover(View[] next, PointerEvent event) {
        auto previous = this.hovered;
        this.hovered = next;
        foreach (view; previous) {
            if (!next.canFind!((a, b) => a is b)(view)) view.handleHover(false, event);
        }
        foreach (view; next) view.handleHover(true, event);
    }

    private void clearHover() {
        this.updateHover(null, this.makeEvent(PointerId(false, 0), POINTER_PHASE.CANCEL, -1.0f, -1.0f));
    }

    private bool isAttached(View view, View[] roots) {
        for (View node = view; node !is null; node = node.parentReference) {
            foreach (root; roots) {
                if (node is root) return true;
            }
        }
        return false;
    }

    private void cancelAll() {
        foreach (id; this.captures.keys) {
            auto event = this.makeEvent(id, POINTER_PHASE.CANCEL, -1.0f, -1.0f);
            foreach (view; this.captures.get(id, null)) view.handlePointer(event);
            this.captures.remove(id);
        }
        this.clearHover();
    }
}
