# BraceUI

A lightweight, composable UI framework for **D** built on top of **SDL3** (`bindbc-sdl`), featuring a Flexbox-inspired layout engine, mouse and touch gesture detection, rounded-corner polygon rendering, and a dirty-flag invalidation system.

---

## About This Documentation (`README.md` Guide)

This `README.md` is structured as a complete reference and example guide for **BraceUI**:

1. **Architecture & Rendering Lifecycle**: How `BraceApplication`, `Viewport`, `SDLWindowManager`, and `View` boot up, handle events, recalculate layout, and draw frames.
2. **How `View` Works Internally**: How `measureLayout()` and `layoutChildren()` resolve dimensions, percentages, margins, paddings, gaps, wrapping, `flexGrow`/`flexShrink`, and alignment.
3. **Passing Functions, Callbacks & References Between Views**: How parent/child/sibling views pass D delegates, capture typed references with `.setReference(...)`, and trigger updates.
4. **Using `GestureDetector` & Inheriting / Overriding Events**: How to use `GestureDetector` directly as well as how to subclass (`inheritance`) `GestureDetector` and `override` its event methods (`onHoverIn`, `onHoverOut`, `onHover`, `onPressIn`, `onHold`, `onRelease`).
5. **Hidden & Subtle Features Under the Hood**: Less obvious mechanics in the codebase (`this This` fluent typing, two distinct dirty-flag paths, `float.nan` auto/unset semantics, touch/finger coordinate conversion, padding-aware hit testing, polygon rounded corners, reusable debug-text buffer, and default `Color.alpha = 0`).
6. **Complete Examples for Every Feature**: Ready-to-copy D snippets covering minimal apps, custom `GestureDetector` subclasses, `Slider`, `Label`, Flexbox layouts, and custom `eachFrame` rendering.

---

## Architecture & Rendering Lifecycle

BraceUI separates **window & render loop management** from **layout & widget rendering**:

* **`BraceApplication`** (extends `View`): Acts as the root container and orchestrates `Viewport`, window sizing, resize events, and the per-frame callback.
* **`Viewport`**: Owns `WindowProperties` and an `SDLWindowManager` instance; exposes `initializeWindow()` and `closeWindow()`.
* **`SDLWindowManager`**: Initializes `SDL_INIT_VIDEO`, creates a resizable `SDL_Window` and `SDL_Renderer` (with `SDL_LOGICAL_PRESENTATION_DISABLED`), and runs the main loop targeting ~120 FPS (`SDL_Delay(1000 / 120)`).
* **`View`**: The base node for every layout container and widget (`Label`, `GestureDetector`, `Slider`, and custom subclasses).

### Startup & Per-Frame Flow

1. **Construction (`this(View[] children...)`)**:
   * Explicitly passed `children` are attached first via `addChildInternal(child)`.
   * `this.content()` is then called once; if non-null, it is attached as a child too. If no explicit `backgroundColor` was set on a view that provides `content()`, its background defaults to transparent (`Color(0, 0, 0, 0)`).
2. **Application Boot (`runApplication()`)**:
   * Calls `this.calculateLayout()` to compute initial dimensions.
   * Copies `this.width` and `this.height` into `windowProperties`, creates the `Viewport`, and starts the SDL loop.
3. **Each Loop Iteration (`SDLWindowManager.startRenderer`)**:
   * `SDL_RenderClear(renderer)`
   * `BraceApplication.rendererCallback(renderer, event)`:
     * Polls all queued `SDL_Event`s and converts coordinates via `SDL_ConvertEventToRenderCoordinates`.
     * Handles `SDL_EVENT_QUIT` (`closeWindow()` + propagates event).
     * Handles `SDL_EVENT_WINDOW_RESIZED` and `SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED` via `onScreenSizeChanged(newW, newH)` (updates frame & layout sizes, marks subtree dirty, and recalculates layout).
     * Dispatches `SDL_EVENT_MOUSE_MOTION` via `runEachMotionEventForEachChild(event)`.
     * Dispatches every event via `runEachEventForEachChild(event)`.
     * Renders the tree via `runEachFrameForEachChild(renderer)` (`Renderer.renderStyle` -> `eachFrameCallback` -> `eachFrame` -> children).
     * Calls `this.calculateLayout()` at the end of the callback to flush any layout changes made during event/frame handling.
   * `SDL_RenderPresent(renderer)` and `SDL_Delay(1000 / 120)`.

---

## How `View` Works Internally

Layout runs in two phases inside `calculateLayout()`:

### 1. `measureLayout()`
* Resolves self width/height (`resolveSelfWidth` / `resolveSelfHeight`): uses percentage of parent's inner content area if `widthPercent` / `heightPercent` is set (`!isNaN`), otherwise falls back to `style.frame.width` / `style.frame.height`.
* Recursively calls `measureLayout()` on children whose `isLayoutDirty` is `true`.
* Calculates content requirements along the main and cross axes based on `flexDirection` (`ROW` or `COLUMN`), `padding`, `gap` (`row` and `column`), and `flex.wrap`.
* Applies `minimumWidth` and `minimumHeight` clamps (when `>= 0`) and stores results in `this.layoutFrame`.

### 2. `layoutChildren()`
* Computes inner origin (`beginX + padding.left + transform.transformX`, `beginY + padding.top + transform.transformY`) and inner dimensions (`innerW`, `innerH`).
* Resolves each child's initial main and cross sizes (`flex.basis` takes priority over width/height; percentage sizes resolve against parent's inner width/height).
* Groups children into `FlexLine` rows/columns when `flex.wrap != FLEX_WRAP.NO_WRAP`.
* **Flex Grow & Shrink**:
  * Positive free space (`deltaMain > 0`) is distributed proportionally by `flex.grow`.
  * Overflow (`deltaMain < 0`) is reduced proportionally by `mainSize * flex.shrink`.
* **Alignment**:
  * Main axis uses `justifyContent` (`FLEX_START`, `FLEX_END`, `CENTER`, `SPACE_BETWEEN`, `SPACE_AROUND`, `SPACE_EVENLY`).
  * Cross axis uses `alignContent` for multi-line wrapping and `alignItems` (overridable per child via `alignSelf`) for positioning and `STRETCH` sizing.
* Sets each child's position with `child.begin(childX, childY)` and recurses into `child.layoutChildren()`, clearing `_layoutDirty` and `_subtreeLayoutDirty`.

---

## Passing Functions, Callbacks & References Between Views

BraceUI lets views pass functions (`void delegate(...)` / `bool delegate()`) and capture typed pointers/references to other views cleanly.

### 1. Passing Delegates Into Child Views
A container or widget can accept a delegate in its constructor (or property) and invoke it when a user action happens:

```d
class SideBar : View {
    protected void delegate(string selectedLabel) onItemSelected;

    public this(void delegate(string selectedLabel) onItemSelected) {
        this.onItemSelected = onItemSelected;
        super();
    }

    private void notifySelection(string label) {
        if (this.onItemSelected !is null) {
            this.onItemSelected(label);
        }
    }
}
```

### 2. Connecting Sibling Views via `.setReference(...)`
`View.setReference(ref V target)` assigns `cast(This) this` into `target` and returns `this` so you can chain styles right after it. A common parent can store references to child/sibling views and call their methods from another child's callback:

```d
class MainSplitView : View {
    protected InspectorPanel inspectorRef;

    override View content() {
        return new View(
            new SideBar((string selected) {
                if (this.inspectorRef !is null) {
                    this.inspectorRef.showItem(selected);
                }
            }),
            new InspectorPanel().setReference(this.inspectorRef)
        )
        .percentSize(100, 100)
        .flexDirection(FLEX_DIRECTION.ROW);
    }
}
```

### 3. Passing Functions to `eachFrame`, `eachEvent`, and `eachMotionEvent`
Any `View` can attach inline delegates that receive `(..., This view)`:

```d
auto customView = new View()
    .size(180, 60)
    .eachFrame((SDL_Renderer* renderer, View self) {
        // Custom per-frame SDL drawing using self.beginX, self.beginY, self.computedWidth, self.computedHeight
    })
    .eachEvent((SDL_Event event, View self) {
        // Custom SDL event handling
    })
    .eachMotionEvent((SDL_Event event, View self) {
        // Custom pointer motion handling
    });
```

---

## Using `GestureDetector` & Inheriting / Overriding Events

`GestureDetector` handles hit-testing, hover state, press/release state, hold state, and touch/mouse events. You can use it **directly** with fluent callbacks or **subclass (`inheritance`) it** and `override` its virtual event methods.

### 1. Direct `GestureDetector` Example

```d
auto directDetector = new GestureDetector(
    new Label("Direct GestureDetector", textColor: Color(255, 255, 255, 255), centered: true)
        .percentSize(100, 100)
)
.size(240, 56)
.borderRadius(10)
.backgroundColor(Color(30, 70, 100, 255))
.canInteract({
    return true; // Return false to lock interaction and reset state
})
.onHoverIn((SDL_Event event, GestureDetector gd) {
    gd.backgroundColor(Color(45, 105, 150, 255));
    gd.transformY(-2.0f);
    gd.markSelfLayoutDirty();
})
.onHoverOut((SDL_Event event, GestureDetector gd) {
    gd.backgroundColor(Color(30, 70, 100, 255));
    gd.transformY(0.0f);
    gd.markSelfLayoutDirty();
})
.onHover((SDL_Event event, GestureDetector gd) {
    // Runs continuously while pointer is inside bounds
})
.onPressIn((SDL_Event event, GestureDetector gd) {
    gd.backgroundColor(Color(56, 189, 248, 255));
    gd.markSelfLayoutDirty();
})
.onHold((SDL_Event event, GestureDetector gd) {
    // Runs while held down
})
.onRelease((SDL_Event event, GestureDetector gd) {
    gd.backgroundColor(Color(52, 211, 153, 255));
    gd.markSelfLayoutDirty();
});
```

### 2. Inheriting from `GestureDetector` & Overriding Event Methods
When you subclass `GestureDetector`, you can `override` `onHoverIn`, `onHoverOut`, `onHover`, `onPressIn`, `onHold`, and `onRelease` directly inside your class—and still invoke external delegates or child updates cleanly:

```d
class AnimatedCardButton : GestureDetector {
    protected Label titleLabel;
    protected void delegate() onActivated;

    public this(string title, void delegate() onActivated = null) {
        this.onActivated = onActivated;
        this.titleLabel = new Label(title, textColor: Color(255, 255, 255, 255), centered: true)
            .percentSize(100, 100);

        super(this.titleLabel);

        this
            .size(240, 54)
            .borderRadius(10)
            .backgroundColor(Color(30, 41, 59, 255));
    }

    override public void onHoverIn(SDL_Event event) {
        this.backgroundColor(Color(51, 65, 85, 255));
        this.titleLabel.transformX(6.0f);
        this.markSelfLayoutDirty();
    }

    override public void onHoverOut(SDL_Event event) {
        this.backgroundColor(Color(30, 41, 59, 255));
        this.titleLabel.transformX(0.0f);
        this.markSelfLayoutDirty();
    }

    override public void onHover(SDL_Event event) {
        // Optional per-hover motion hook
    }

    override public void onPressIn(SDL_Event event) {
        this.backgroundColor(Color(56, 189, 248, 255));
        this.titleLabel.textColor = Color(15, 23, 42, 255);
        this.markSelfLayoutDirty();
    }

    override public void onHold(SDL_Event event) {
        // Optional hold hook while pressed/dragging
    }

    override public void onRelease(SDL_Event event) {
        this.backgroundColor(Color(52, 211, 153, 255));
        this.titleLabel.textColor = Color(15, 23, 42, 255);
        this.markSelfLayoutDirty();

        if (this.onActivated !is null) {
            this.onActivated();
        }
    }
}
```

---

## Hidden & Subtle Features Under the Hood

1. **Self-Typing Fluent Methods (`this This`)**:
   Most style and event chaining methods use D's `this This` template parameter so chaining on a subclass (like `GestureDetector` or a custom `View`) preserves its concrete type instead of degrading to `View` or `StyleBuilder`.
2. **Two Distinct Dirty-Flag Paths (`markSelfLayoutDirty` vs. `markLayoutDirty`)**:
   * `markSelfLayoutDirty()` sets `_layoutDirty = true` on `this` and propagates `_subtreeLayoutDirty = true` up ancestors—ideal when updating text, color, or transforms without forcing parent layout re-evaluation.
   * `markLayoutDirty(checkParentImpact = true)` can walk up to parents when a parent's size is auto (`NaN`) or uses non-default alignment/wrapping.
3. **`float.nan` Means Auto / Unset; `-1` Means Unset Minimum**:
   In `Frame`, `width`, `height`, `widthPercent`, `heightPercent`, and `Flex.basis` default to `float.nan`. `hasWidthPercent()` / `hasHeightPercent()` check `widthPercent == widthPercent` (`NaN != NaN`). Meanwhile, `minimumWidth` and `minimumHeight` default to `-1` when disabled.
4. **Built-In Touch / Finger Tracking**:
   `GestureDetector` tracks `SDL_EVENT_FINGER_DOWN`, `SDL_EVENT_FINGER_MOTION`, and `SDL_EVENT_FINGER_UP` using `activeFingerId` and `hasActiveTouch`, mapping normalized touch coordinates through `touchToScreenX` and `touchToScreenY`.
5. **Padding-Aware Hit Testing**:
   `GestureDetector.hitTest(x, y)` tests against the padded inner box (`beginX + transformX + padding.left` through `innerW` / `innerH`) and returns `false` if `innerW <= 0` or `innerH <= 0`.
6. **Polygon Rounded Corners via `SDL_RenderGeometry`**:
   When `borderRadius > 0`, `Renderer.renderStyle` constructs a triangle fan with `10` segments per corner (`4 * (10 + 1)` perimeter vertices) and draws it with `SDL_BLENDMODE_BLEND`.
7. **Reusable C-String Buffer & Scale Compensation in `Renderer.drawText`**:
   `Renderer.drawText` reuses a private static `char[] s_textBuf` buffer for null-terminated `SDL_RenderDebugText` calls, divides `x` and `y` by `scale` while `SDL_SetRenderScale(renderer, scale, scale)` is active, and restores scale to `1.0f` afterward.
8. **Multi-Line `Label` Measurement & `Slider` Step Clamping**:
   * `Label.measureLayout()` splits lines on `\n`, using an `8.0f * scale` character size and `2.0f * scale` line gap when `lineCount > 1`.
   * `Slider` extends `GestureDetector`, responds to `onPressIn` and `onHold`, clamps within `[rangeBegin, rangeEnd]`, snaps using `stepSize` and `round`, moves `notchReference.transformX(this.value)`, and calls `onChange(this.value)` (guard `onChange !is null` if passing `null`).
9. **Default `Color.alpha` Is `0` (Transparent)**:
   `Color` defaults to `red = 255, green = 255, blue = 255, alpha = 0`. Always specify `alpha: 255` (or a 4-argument `Color(r, g, b, a)`) for visible fills and text.

---

## Complete Examples for Every Feature

### 1. Minimal Application
```d
import braceui;

void main() {
    auto root = new View(
        new Label("Hello, BraceUI!", textColor: Color(248, 250, 252, 255), scale: 2.0f, centered: true)
            .percentSize(100, 100)
    )
    .percentSize(100, 100)
    .justifyContent(JUSTIFY_CONTENT.CENTER)
    .alignItems(ALIGN_ITEMS.CENTER);

    new BraceApplication(root)
        .title("BraceUI Minimal App")
        .size(800, 600)
        .backgroundColor(Color(15, 23, 42, 255))
        .runApplication();
}
```

### 2. `Label` (Single-Line, Multi-Line & Centered)
```d
auto multiLineLabel = new Label(
    "Line 1: Flexbox Ready\nLine 2: SDL3 Debug Text",
    textColor: Color(56, 189, 248, 255),
    scale: 1.4f,
    centered: true
)
.width(320)
.padding(12)
.borderRadius(8)
.backgroundColor(Color(30, 41, 59, 255));
```

### 3. `Slider` (Stepped Range & `onChange`)
```d
auto volumeSlider = new Slider(
    value: 40.0f,
    maxValue: 100.0f,
    minValue: 0.0f,
    rangeBegin: 0.0f,
    rangeEnd: 100.0f,
    stepSize: 5.0f,
    onChange: (float newValue) {
        // React to stepped slider value `newValue`
    }
);
```

### 4. Flexbox Layout (`ROW`, `COLUMN`, `flexGrow`, `gap`, `padding`, `margin`)
```d
auto dashboardLayout = new View(
    new View()
        .width(220)
        .heightPercent(100)
        .padding(12)
        .borderRadius(12)
        .backgroundColor(Color(30, 41, 59, 255)),
    new View(
        new View()
            .height(64)
            .borderRadius(12)
            .backgroundColor(Color(30, 41, 59, 255)),
        new View()
            .flexGrow(1.0f)
            .widthPercent(100)
            .borderRadius(12)
            .backgroundColor(Color(51, 65, 85, 255))
    )
    .flexGrow(1.0f)
    .heightPercent(100)
    .gap(12)
)
.percentSize(100, 100)
.flexDirection(FLEX_DIRECTION.ROW)
.gap(12)
.padding(12)
.backgroundColor(Color(15, 23, 42, 255));
```

### 5. Custom SDL Drawing via `eachFrame`
```d
auto progressBar = new View()
    .size(260, 24)
    .borderRadius(6)
    .backgroundColor(Color(30, 41, 59, 255))
    .eachFrame((SDL_Renderer* renderer, View self) {
        float progress = 0.65f;
        float pad = 3.0f;
        float innerW = (self.computedWidth > pad * 2) ? (self.computedWidth - pad * 2) : 0.0f;
        float innerH = (self.computedHeight > pad * 2) ? (self.computedHeight - pad * 2) : 0.0f;

        SDL_FRect fill = {
            self.beginX + self.transformX + pad,
            self.beginY + self.transformY + pad,
            innerW * progress,
            innerH
        };
        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        SDL_SetRenderDrawColor(renderer, 52, 211, 153, 255);
        SDL_RenderFillRect(renderer, &fill);
    });
```