# BraceUI

A lightweight, composable UI framework for **D** built on top of **SDL3** (`bindbc-sdl`), featuring a Flexbox-inspired layout engine, mouse and touch gesture detection, rounded-corner polygon rendering, and a dirty-flag invalidation system.

---

## Table of Contents

1. [Super Easy First Examples](#1-super-easy-first-examples)
2. [Creating Custom `View` Classes & Extending `GestureDetector`](#2-creating-custom-view-classes--extending-gesturedetector)
3. [Full & Multi-Panel Examples](#3-full--multi-panel-examples)
4. [Complete Lifecycle & When Every `View` Function Runs](#4-complete-lifecycle--when-every-view-function-runs)
5. [Passing Functions, Callbacks & References Between Views](#5-passing-functions-callbacks--references-between-views)
6. [Hidden & Subtle Features Under the Hood](#6-hidden--subtle-features-under-the-hood)

---

## 1. Super Easy First Examples

Start small before building multi-view layouts. These four examples show the simplest possible building blocks.

### 1.1 Hello World Window

The smallest BraceUI app: a resizable window containing a single `Label`.

```d
import braceui;

void main() {
    new BraceApplication(
        new Label("Hello, World!", textColor: Color(255, 255, 255, 255), scale: 2.0f)
    )
    .title("Hello BraceUI")
    .size(640, 400)
    .backgroundColor(Color(15, 23, 42, 255))
    .runApplication();
}
```

### 1.2 Colored Box (`View`)

A `View` is a layout node with style builders like `size`, `padding`, `borderRadius`, and `backgroundColor`.

```d
import braceui;

void main() {
    auto card = new View(
        new Label("Inside a Box", textColor: Color(255, 255, 255, 255), scale: 1.5f)
    )
    .size(260, 120)
    .padding(20)
    .borderRadius(12)
    .backgroundColor(Color(30, 70, 100, 255));

    auto root = new View(card)
        .percentSize(100, 100)
        .justifyContent(JUSTIFY_CONTENT.CENTER)
        .alignItems(ALIGN_ITEMS.CENTER)
        .backgroundColor(Color(15, 23, 42, 255));

    new BraceApplication(root)
        .title("Simple Box")
        .size(640, 400)
        .runApplication();
}
```

### 1.3 Simple Clickable Box (`GestureDetector`)

Wrap any `View` in `GestureDetector` to react to hover and pointer/touch presses.

```d
import braceui;
import std.stdio;

void main() {
    auto button = new GestureDetector(
        new Label("Click Me", textColor: Color(255, 255, 255, 255), centered: true)
            .percentSize(100, 100)
    )
    .size(180, 48)
    .borderRadius(8)
    .backgroundColor(Color(30, 70, 100, 255))
    .onHoverIn((SDL_Event event, GestureDetector gd) {
        gd.backgroundColor(Color(45, 105, 150, 255));
        gd.markSelfLayoutDirty();
    })
    .onHoverOut((SDL_Event event, GestureDetector gd) {
        gd.backgroundColor(Color(30, 70, 100, 255));
        gd.markSelfLayoutDirty();
    })
    .onRelease((SDL_Event event, GestureDetector gd) {
        writeln("Button clicked!");
    });

    auto root = new View(button)
        .percentSize(100, 100)
        .justifyContent(JUSTIFY_CONTENT.CENTER)
        .alignItems(ALIGN_ITEMS.CENTER)
        .backgroundColor(Color(15, 23, 42, 255));

    new BraceApplication(root)
        .title("Simple GestureDetector")
        .size(640, 400)
        .runApplication();
}
```

### 1.4 Simple `Slider`

Create a draggable slider with min/max bounds, range bounds, step snapping, and an `onChange` delegate.

```d
import braceui;
import std.stdio;

void main() {
    auto slider = new Slider(
        value: 20.0f,
        maxValue: 100.0f,
        minValue: 0.0f,
        rangeBegin: 0.0f,
        rangeEnd: 100.0f,
        stepSize: 10.0f,
        onChange: (float val) {
            writeln("Slider value: ", val);
        }
    );

    auto root = new View(slider)
        .percentSize(100, 100)
        .justifyContent(JUSTIFY_CONTENT.CENTER)
        .alignItems(ALIGN_ITEMS.CENTER)
        .backgroundColor(Color(15, 23, 42, 255));

    new BraceApplication(root)
        .title("Simple Slider")
        .size(640, 400)
        .runApplication();
}
```

---

## 2. Creating Custom `View` Classes & Extending `GestureDetector`

Once UI blocks grow, subclass `View` to encapsulate layout and state, or subclass `GestureDetector` to `override` interaction methods directly.

### 2.1 Basic Custom `View` (`override View content()`)

```d
import braceui;

class InfoBadge : View {
    protected string title;
    protected string valueText;

    public this(string title, string valueText) {
        this.title = title;
        this.valueText = valueText;
        super();
    }

    override View content() {
        return new View(
            new Label(this.title, textColor: Color(148, 163, 184, 255), scale: 1.1f),
            new Label(this.valueText, textColor: Color(56, 189, 248, 255), scale: 1.8f)
        )
        .gap(6)
        .padding(14)
        .borderRadius(10)
        .backgroundColor(Color(30, 41, 59, 255));
    }
}
```

### 2.2 Stateful Custom `View` & `.setReference(...)`

```d
import braceui;
import std.format : format;

class CounterBox : View {
    protected Label countLabel;
    protected int count = 0;

    public void increment() {
        this.count++;
        if (this.countLabel !is null) {
            this.countLabel.text = format("Count: %d", this.count);
            this.markSelfLayoutDirty();
        }
    }

    override View content() {
        return new View(
            new Label("Count: 0", textColor: Color(255, 255, 255, 255), scale: 1.6f)
                .setReference(this.countLabel)
        )
        .padding(16)
        .borderRadius(10)
        .backgroundColor(Color(30, 41, 59, 255));
    }
}
```

### 2.3 Inheriting from `GestureDetector` & Overriding Event Methods

Subclassing `GestureDetector` lets you `override` `onHoverIn`, `onHoverOut`, `onHover`, `onPressIn`, `onHold`, and `onRelease` as class methods rather than inline lambdas:

```d
import braceui;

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
        // Runs on pointer/touch motion while hovering inside bounds
    }

    override public void onPressIn(SDL_Event event) {
        this.backgroundColor(Color(56, 189, 248, 255));
        this.titleLabel.textColor = Color(15, 23, 42, 255);
        this.markSelfLayoutDirty();
    }

    override public void onHold(SDL_Event event) {
        // Runs while held down during frames or motion events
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

## 3. Full & Multi-Panel Examples

### 3.1 Sidebar + Detail Board Example

```d
import braceui;
import std.conv : to;

class MenuElement : View {
    protected string label;
    protected Label labelReference;
    protected bool isActivated = false;
    protected void delegate(MenuElement menuElement) onClick;

    public this(string label, void delegate(MenuElement menuElement) onClick) {
        this.label = label;
        this.onClick = onClick;
        super();
    }

    public void activate(bool active = true) {
        this.isActivated = active;
        if (this.isActivated) {
            this.backgroundColor(Color(alpha: 255));
            this.labelReference.textColor = Color(30, 70, 100, 255);
        } else {
            this.backgroundColor(Color(0, 0, 0, 0));
            this.labelReference.textColor = Color(alpha: 255);
        }
        this.markSelfLayoutDirty();
    }

    override View content() {
        this.widthPercent(100);
        this.height(44);

        return new GestureDetector(
            new Label(this.label, textColor: Color(alpha: 255), scale: 1.35f)
                .setReference(this.labelReference)
        )
        .backgroundColor(Color(255, 255, 255, 0))
        .justifyContent(JUSTIFY_CONTENT.CENTER)
        .alignItems(ALIGN_ITEMS.FLEX_START)
        .percentSize(100, 100)
        .paddingHorizontal(14)
        .borderRadius(8)
        .onHoverIn((SDL_Event event, GestureDetector gd) {
            this.labelReference.transformX(8.0f);
            gd.backgroundColor(Color(255, 255, 255, 45));
            gd.markSelfLayoutDirty();
        })
        .onHoverOut((SDL_Event event, GestureDetector gd) {
            this.labelReference.transformX(0.0f);
            gd.backgroundColor(Color(255, 255, 255, 0));
            gd.markSelfLayoutDirty();
        })
        .onRelease((SDL_Event event, GestureDetector gd) {
            this.onClick(this);
        });
    }
}

class SideBar : View {
    protected MenuElement[] menuElements;
    protected void delegate(MenuElement menuElement) onMenuElementClicked;

    public this(void delegate(MenuElement menuElement) onMenuElementClicked) {
        this.onMenuElementClicked = onMenuElementClicked;
        for (int i = 0; i < 6; i++) {
            menuElements ~= new MenuElement(
                "Item " ~ to!string(i),
                (MenuElement clicked) {
                    foreach (el; this.menuElements) {
                        el.activate(false);
                    }
                    clicked.activate(true);
                    this.onMenuElementClicked(clicked);
                }
            );
        }
        super();
    }

    override View content() {
        return new View(
            new Label("Menu", textColor: Color(alpha: 255), scale: 1.8f)
                .marginBottom(12),
            cast(View[]) this.menuElements
        )
        .width(200)
        .heightPercent(100)
        .padding(14)
        .margin(6)
        .marginRight(0)
        .borderRadius(12)
        .backgroundColor(Color(30, 70, 100, 255));
    }
}

class Board : View {
    protected Label labelReference;

    public void setText(string text) {
        this.labelReference.text = text;
        this.markSelfLayoutDirty();
    }

    override View content() {
        return new View(
            new Label("No Selection", textColor: Color(30, 41, 59, 255), scale: 1.8f)
                .setReference(this.labelReference)
        )
        .flexGrow(1.0f)
        .heightPercent(100)
        .margin(6)
        .borderRadius(12)
        .justifyContent(JUSTIFY_CONTENT.CENTER)
        .alignItems(ALIGN_ITEMS.CENTER)
        .backgroundColor(Color(241, 245, 249, 255));
    }
}

class MainContent : View {
    protected Board boardRef;

    override View content() {
        return new View(
            new SideBar((MenuElement item) {
                if (this.boardRef !is null) {
                    this.boardRef.setText(item.label);
                }
            }),
            new Board().setReference(this.boardRef)
        )
        .percentSize(100, 100)
        .flexDirection(FLEX_DIRECTION.ROW)
        .backgroundColor(Color(15, 23, 42, 255));
    }
}

void main() {
    new BraceApplication(new MainContent())
        .title("Sidebar + Board")
        .size(900, 560)
        .backgroundColor(Color(15, 23, 42, 255))
        .runApplication();
}
```

### 3.2 Flexbox Container & Custom `eachFrame` Drawing

```d
import braceui;

auto dashboardWithMeter = new View(
    new View()
        .width(180)
        .heightPercent(100)
        .borderRadius(10)
        .backgroundColor(Color(30, 41, 59, 255)),
    new View(
        new View()
            .size(260, 26)
            .borderRadius(6)
            .backgroundColor(Color(30, 41, 59, 255))
            .eachFrame((SDL_Renderer* renderer, View self) {
                float pad = 3.0f;
                float w = (self.computedWidth > pad * 2) ? (self.computedWidth - pad * 2) : 0.0f;
                float h = (self.computedHeight > pad * 2) ? (self.computedHeight - pad * 2) : 0.0f;

                SDL_FRect fill = {
                    self.beginX + self.transformX + pad,
                    self.beginY + self.transformY + pad,
                    w * 0.7f,
                    h
                };
                SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
                SDL_SetRenderDrawColor(renderer, 52, 211, 153, 255);
                SDL_RenderFillRect(renderer, &fill);
            })
    )
    .flexGrow(1.0f)
    .heightPercent(100)
    .padding(16)
    .borderRadius(10)
    .backgroundColor(Color(51, 65, 85, 255))
)
.percentSize(100, 100)
.flexDirection(FLEX_DIRECTION.ROW)
.gap(12)
.padding(12)
.backgroundColor(Color(15, 23, 42, 255));
```

---

## 4. Complete Lifecycle & When Every `View` Function Runs

BraceUI separates **window & SDL render loop management** (`BraceApplication` $\rightarrow$ `Viewport` $\rightarrow$ `SDLWindowManager`) from **layout, event dispatch, and rendering** (`View`).

### 4.1 Phase 1: Construction & Tree Assembly (`this(View[] children...)`)

When `new SomeView(child1, child2)` is called:

1. **`View.this(View[] children...)` runs**:
   - Loops through variadic `children` and calls `this.addChildInternal(child)` for each non-null child.
   - Calls `this.content()`. If `content()` returns a non-null `View`:
     - If `!this.hasExplicitBackgroundColor`, sets `this.style.backgroundColor = Color(0, 0, 0, 0)` (transparent).
     - Calls `this.addChildInternal(contentView)`.
2. **`content()`**:
   - **When it runs**: Once during `View.this(...)` construction (after variadic `children` are added).
   - **Role**: Factory hook overridden by subclasses (`View`, `MenuElement`, `SideBar`, `Board`, `ContentView`, etc.) to build and return the view's internal subtree.
3. **`addChildInternal(View child)` / `addChild(View child)`**:
   - **When it runs**: During `View.this(...)` for constructor children and `content()`, or later at runtime when `addChild(child)` is called directly.
   - **Role**: Sets `child.parent = this`, appends `child` to `this.children`, and calls `this.markLayoutDirty(true)`.
4. **`removeChild(View child)`**:
   - **When it runs**: Called explicitly at runtime when detaching a child view from `this.children`.
   - **Role**: Clears `child.parent = null` on the first matching child pointer, rebuilds `this.children` without it, and calls `this.markLayoutDirty(true)`.
5. **`setReference(ref V view)`**:
   - **When it runs**: Called inline during view construction/chaining (e.g., `.setReference(this.boardReference)`).
   - **Role**: Stores `cast(This) this` into `view` and returns `this` so builder chaining continues uninterrupted.

### 4.2 Phase 2: Application Boot (`BraceApplication.runApplication()`)

When `app.runApplication()` is called in `main()`:

1. `this.calculateLayout()` runs once before the window opens so initial dimensions are known.
2. `windowProperties.width` and `windowProperties.height` are populated from `this.width` and `this.height`, and `lastResizeWidth` / `lastResizeHeight` are recorded.
3. `new Viewport(windowProperties, rendererCallback)` is created, which constructs `new SDLWindowManager(windowProperties)` and calls `SDL_Init(SDL_INIT_VIDEO)`.
4. `viewport.initializeWindow()` runs in order:
   - `sdlWindowManager.createWindow()` (creates a resizable `SDL_Window`)
   - `sdlWindowManager.createRenderer()` (creates `SDL_Renderer` and disables logical presentation scaling)
   - `sdlWindowManager.startRenderer(rendererCallback)` (enters the main loop with `windowProperties.isRunning = true` and `fps = 1000 / 120`)

### 4.3 Phase 3: Per-Frame Loop (`SDLWindowManager.startRenderer` & `BraceApplication.rendererCallback`)

On every iteration while `windowProperties.isRunning` is `true`:

1. `SDL_RenderClear(renderer)` clears the backbuffer.
2. `BraceApplication.rendererCallback(renderer, event)` runs:
   - **Event Polling Loop (`while (SDL_PollEvent(&event))`)**:
     - Calls `SDL_ConvertEventToRenderCoordinates(renderer, &event)`.
     - If `event.type == SDL_EVENT_QUIT`: calls `this.viewport.closeWindow()` (sets `isRunning = false`), calls `this.runEachEventForEachChild(event)`, and returns early.
     - If `event.type == SDL_EVENT_WINDOW_RESIZED || event.type == SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED`: if `(newW, newH)` differs from `(lastResizeWidth, lastResizeHeight)`, updates them and calls `this.onScreenSizeChanged(newW, newH)`.
     - If `event.type == SDL_EVENT_MOUSE_MOTION`: calls `this.runEachMotionEventForEachChild(event)`.
     - For every polled event: calls `this.runEachEventForEachChild(event)`.
   - **Frame Drawing**: calls `this.runEachFrameForEachChild(renderer)`.
   - **Post-Frame Layout Flush**: calls `this.calculateLayout()` to apply any layout changes marked during event or frame callbacks.
3. If `windowProperties.isRunning` is still `true`, sets draw color to `(0, 0, 0, 255)`, calls `SDL_RenderPresent(renderer)`, and sleeps `SDL_Delay(1000 / 120)`.
4. When the loop exits, `sdlWindowManager.quitSDL()` destroys the renderer/window and calls `SDL_Quit()`.

### 4.4 Dirty Flag & Layout Methods: When Each Runs

| `View` / `BraceApplication` Method | When It Runs | What It Does |
| :--- | :--- | :--- |
| `isLayoutDirty` (property) | Checked before `measureLayout()` / `calculateLayout()` and inside `View.measureLayout()`. | Returns `this._layoutDirty \|\| this._subtreeLayoutDirty`. |
| `markSelfLayoutDirty()` | Called manually when a view's own layout/visual state changes (e.g., `MenuElement.activate`, `Board.setText`, hover/transform updates). | Sets `this._layoutDirty = true` and walks up `this.parent`, setting `_subtreeLayoutDirty = true` on ancestors until hitting a node that already has `_subtreeLayoutDirty == true` or reaching the root. |
| `markLayoutDirty(checkParentImpact = true)` | Called automatically by `addChildInternal` / `removeChild`, or manually when size/alignment changes may affect parents. | Sets `this._layoutDirty = true`; if `checkParentImpact` is `true` and `this.parent !is null`, checks whether parent dimensions (`NaN`) or alignment/wrapping depend on children, propagating `markSubtreeDirty()` and `markLayoutDirty(true)` upward as needed. |
| `markSubtreeDirty()` | Called by `BraceApplication.onScreenSizeChanged` and by `markLayoutDirty` when parent layout impact is triggered. | Sets `this._subtreeLayoutDirty = true` on `this`, and sets `child._layoutDirty = true` + `child.markSubtreeDirty()` recursively on all children. |
| `onScreenSizeChanged(newW, newH)` | On `SDL_EVENT_WINDOW_RESIZED` or `SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED` when window dimensions change. | Resets `layoutFrame.beginX/Y` to `0`, sets width/height on `style.frame`, `layoutFrame`, and `this`, then calls `markSubtreeDirty()`, `markLayoutDirty(false)`, and `calculateLayout()`. |
| `calculateLayout()` | At startup in `runApplication()`, during `onScreenSizeChanged`, and at the end of every `rendererCallback`. | If `this.isLayoutDirty` is `true`, runs `this.measureLayout()` followed by `this.layoutChildren()`. |
| `measureLayout()` | Inside `calculateLayout()` (and recursively on dirty children; overridden by `Label`). | Resolves self width/height (`widthPercent` / `heightPercent` or fixed `Frame`), recursively measures dirty children, computes main/cross content size (`ROW`/`COLUMN`, `padding`, `gap`, `flex.wrap`), applies `minimumWidth`/`minimumHeight`, and writes `layoutFrame.width` and `layoutFrame.height`. |
| `layoutChildren()` | Inside `calculateLayout()` after `measureLayout()`, and recursively on each child. | Computes inner origin (`beginX/Y + padding + transform`) and inner size, resolves child initial main/cross sizes (`flex.basis`, percent, or fixed), builds `FlexLine`s when wrapping, applies `flex.grow` / `flex.shrink`, positions along `justifyContent`, `alignContent`, and `alignItems`/`alignSelf`, calls `child.begin(childX, childY)`, and recurses into `child.layoutChildren()`, clearing `_layoutDirty` and `_subtreeLayoutDirty`. |

### 4.5 Event, Motion & Frame Traversal Methods: When Each Runs

| `View` Method | When It Runs | Execution Order & Behavior |
| :--- | :--- | :--- |
| `eachEvent(SDL_Event event)` | Virtual hook called inside `runEachEventForEachChild(event)`. | Default `View` implementation is a no-op; overridden by subclasses like `GestureDetector` to process mouse/touch press, release, and hold events. |
| `eachEvent(callback)` (builder) | Attached during UI construction/chaining. | Registers `eachEventCallback` receiving `(SDL_Event event, This view)` and returns `self`. |
| `runEachEventForEachChild(event)` | For every polled `SDL_Event` (including `SDL_EVENT_QUIT`) in `rendererCallback`. | Invokes `this.eachEventCallback(event)` (if non-null), then `this.eachEvent(event)`, then recursively calls `child.runEachEventForEachChild(event)` on each non-null child. |
| `eachMotionEvent(SDL_Event event)` | Virtual hook called inside `runEachMotionEventForEachChild(event)`. | Default `View` implementation is a no-op; overridden by `GestureDetector` to hit-test and fire hover/hold motion actions. |
| `eachMotionEvent(callback)` (builder) | Attached during UI construction/chaining. | Registers `eachMotionEventCallback` receiving `(SDL_Event event, This view)` and returns `self`. |
| `runEachMotionEventForEachChild(event)` | On `SDL_EVENT_MOUSE_MOTION` inside `rendererCallback`. | Invokes `this.eachMotionEventCallback(event)` (if non-null), then `this.eachMotionEvent(event)`, then recurses into children. |
| `eachFrame(SDL_Renderer* renderer)` | Virtual hook called inside `runEachFrameForEachChild(renderer)`. | Default `View` implementation is a no-op; overridden by `Label` (draws text) and `GestureDetector` (updates press/hold state). |
| `eachFrame(callback)` (builder) | Attached during UI construction/chaining. | Registers `eachFrameCallback` receiving `(SDL_Renderer* renderer, This view)` and returns `self`. |
| `runEachFrameForEachChild(renderer)` | Once per render loop iteration inside `rendererCallback`. | Calls `Renderer.renderStyle(renderer, this.style, this.layoutFrame)`, then `this.eachFrameCallback(renderer)` (if non-null), then `this.eachFrame(renderer)`, then recurses into children. |
| `render(SDL_Renderer* renderer)` | Available as a direct style+child render helper on `View`. | Calls `Renderer.renderStyle(renderer, this.style, this.layoutFrame)` and recurses into `child.render(renderer)` without invoking `eachFrame` hooks. |

---

## 5. Passing Functions, Callbacks & References Between Views

### 5.1 Passing Delegates Into Child Views
Store a `void delegate(...)` (or `bool delegate()`) in a view and invoke it when an event occurs:

```d
class SideBar : View {
    protected void delegate(string selectedLabel) onItemSelected;

    public this(void delegate(string selectedLabel) onItemSelected) {
        this.onItemSelected = onItemSelected;
        super();
    }

    private void select(string label) {
        if (this.onItemSelected !is null) {
            this.onItemSelected(label);
        }
    }
}
```

### 5.2 Connecting Sibling Views via `.setReference(...)`
A parent view can store a typed reference to one child/sibling and call its methods from another child's callback:

```d
class ContentView : View {
    protected Board boardReference;

    void onMenuElementClick(MenuElement menuElement) {
        if (this.boardReference !is null) {
            this.boardReference.setText(menuElement.label);
        }
    }

    override View content() {
        this.percentSize(100, 100);
        return new View(
            new SideBar((MenuElement menuElement) {
                this.onMenuElementClick(menuElement);
            }),
            new Board().setReference(this.boardReference)
        )
        .percentSize(100, 100)
        .flexDirection(FLEX_DIRECTION.ROW);
    }
}
```

### 5.3 Passing Functions to `GestureDetector` Callbacks & `canInteract`
`GestureDetector` supports both `void delegate(SDL_Event event, This gestureDetector)` fluent callbacks (`onHoverIn`, `onHoverOut`, `onHover`, `onPressIn`, `onHold`, `onRelease`) and `canInteract(bool delegate() callback)`.

---

## 6. Hidden & Subtle Features Under the Hood

1. **Self-Typing Chaining (`this This`)**: Style setters and event builders use D's `this This` template parameter so chaining on a subclass returns `This` rather than base `View` or `StyleBuilder`.
2. **`markSelfLayoutDirty()` vs. `markLayoutDirty()`**: `markSelfLayoutDirty()` marks only the target view `_layoutDirty = true` and sets `_subtreeLayoutDirty = true` up ancestors; `markLayoutDirty(true)` can also mark parents dirty when parent dimensions (`NaN`) or alignment/wrapping depend on children.
3. **`float.nan` & `-1` Sentinels**: `Frame` dimensions and `Flex.basis` default to `float.nan` (auto/unset); `minimumWidth` and `minimumHeight` default to `-1` (disabled).
4. **Touch / Finger Support**: `GestureDetector` handles `SDL_EVENT_FINGER_DOWN`, `SDL_EVENT_FINGER_MOTION`, and `SDL_EVENT_FINGER_UP` using `activeFingerId` and `hasActiveTouch`, converting normalized coordinates via `touchToScreenX` / `touchToScreenY`.
5. **Padding-Aware Hit Testing**: `GestureDetector.hitTest(x, y)` checks against the inner padded box (`beginX + transformX + padding.left` within `innerW` / `innerH`) and returns `false` if `innerW <= 0` or `innerH <= 0`.
6. **Rounded Corners via `SDL_RenderGeometry`**: When `borderRadius > 0`, `Renderer.renderStyle` builds a fan of triangles around the center with `10` segments per corner (`4 * (10 + 1)` perimeter vertices) using `SDL_BLENDMODE_BLEND`.
7. **Reusable C-String Buffer & Scale Compensation**: `Renderer.drawText` reuses a static `char[] s_textBuf` buffer for null-terminated `SDL_RenderDebugText` calls, divides `x` and `y` by `scale` while `SDL_SetRenderScale(renderer, scale, scale)` is active, and restores render scale to `1.0f`.
8. **Multi-Line `Label` & Stepped `Slider`**: `Label.measureLayout()` measures `\n`-separated lines on an `8.0f * scale` grid with a `2.0f * scale` line gap; `Slider` clamps to `[rangeBegin, rangeEnd]`, snaps to `stepSize` via `round`, transforms `notchReference`, and calls `onChange` (ensure `onChange !is null` if omitted).
9. **Default `Color.alpha` Is `0`**: `Color` defaults to `red = 255, green = 255, blue = 255, alpha = 0`, so pass `alpha: 255` (or 4 arguments) for opaque colors.