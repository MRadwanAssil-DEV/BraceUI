**!OLD README! check app.d**

# BraceUI Documentation

**BraceUI** is a declarative, fluent, GPU-accelerated (via SDL3 / `bindbc.sdl`) UI library written in the **D programming language**. It combines a nested, tree-based declarative syntax with a strongly typed, template-this-parameter fluent API (`StyleBuilder`), enabling expressive, readable, and high-performance native user interfaces.

---

## Table of Contents

1. [Core Concepts & Philosophy](#core-concepts--philosophy)
2. [Quick Start: Nested Declarative UI](#quick-start-nested-declarative-ui)
3. [Application Lifecycle (`BraceApplication`)](#application-lifecycle-braceapplication)
4. [View Hierarchy](#view-hierarchy)
5. [The Reference System (`setReference` & `parentAs`)](#the-reference-system-setreference--parentas)
6. [State System & Dirty Tracking](#state-system--dirty-tracking)
7. [Fluent Styling & Layout (`StyleBuilder`)](#fluent-styling--layout-stylebuilder)
8. [Colors, Borders & Corner Radii](#colors-borders--corner-radii)
9. [Typography (`Label`)](#typography-label)
10. [Pointer Routing & Gestures (`GestureDetector`)](#pointer-routing--gestures-gesturedetector)
11. [Animation System (`Animation` & Easing)](#animation-system-animation--easing)
12. [Lifecycle Hooks (`eachFrame`, `eachEvent`)](#lifecycle-hooks-eachframe-eachevent)
13. [Full Interactive Example](#full-interactive-example)

---

## Core Concepts & Philosophy

BraceUI is designed around three core principles:

1. **Nested Declarative Composition**: UI trees are constructed using nested class instantiations (`new GroupView(...)`, `new WrapperView(...)`, `new Label(...)`).
2. **Fluent API via D's `this This` Templates**: Methods on `StyleBuilder`, `View`, and subclasses return `cast(This) this`. This allows chaining layout, visual, reference, and event methods seamlessly without losing the concrete subclass type.
3. **Retained-Mode with Selective Dirty Tracking**: Layout and rendering geometry (including anti-aliased squircles, rounded corners, and borders) are cached. Changes only recompute the affected subtrees via layout/style dirty flags.

---

## Quick Start: Nested Declarative UI

```d
import braceui;

void main() {
    WindowProperties props;
    props.title = "Hello BraceUI";
    props.width = 800;
    props.height = 600;

    auto app = new BraceApplication(
        props,
        new GroupView(
            new Label("Welcome to BraceUI", 2.0f, Color.textPrimaryDark)
                .padding(16)
                .backgroundColor(Color.primary)
                .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 14.0f))
        )
        .vertical()
        .centerBoth()
        .stretch()
        .backgroundColor(Color.surfaceDark)
    )
    .backgroundColor(Color.surfaceDark);

    app.runApplication();
}
```

---

## Application Lifecycle (`BraceApplication`)

`BraceApplication` extends `WrapperView` and manages the SDL window, renderer, event polling, pointer routing, overlays, animations, layout calculation, and frame rendering.

### Constructor
```d
public this(WindowProperties windowProperties, View child = null, View[] overlays = null)
```

### `WindowProperties`
| Field | Type | Default | Description |
| :--- | :--- | :--- | :--- |
| `isRunning` | `bool` | `false` | Controls the main render loop. |
| `title` | `string` | `"BraceUI"` | Window title. |
| `width` | `int` | `600` | Initial window width. |
| `height` | `int` | `800` | Initial window height. |
| `targetFPS` | `uint` | `120` | Target frame rate metadata. |

### Overlays & Diagnostics
* **`addOverlay(View overlay)` / `removeOverlay(View overlay)`**: Manage floating UI layers (modals, tooltips, toasts) rendered on top of the main view tree and routed in reverse order for pointer events.
* **`onFrame`**: `void delegate(float deltaSeconds)` callback executed once per frame.
* **Performance Metrics** (`@safe @nogc pure nothrow`):
  * `frameTimeMs()`
  * `layoutTimeMs()`
  * `styleTimeMs()`
  * `calcTimeMs()` (layout + style)
  * `renderTimeMs()`

---

## View Hierarchy

All visual elements inherit from `View` (which inherits from `StyleBuilder` and implements `IView`).

* **`View`**: Base class handling layout boxing, dirty flags, world transform matrices, hit-testing, and animations.
* **`LeafView`**: Terminal node with no children (e.g., `Label`, custom drawn widgets).
* **`WrapperView`**: Single-child container (e.g., `BraceApplication`, `GestureDetector`). Supports subclassing by overriding `View content()`.
* **`GroupView`**: Multi-child flex-like container supporting horizontal/vertical axes, wrapping, reversing, gaps, and alignment. Supports subclassing by overriding `View[] content()`.

---

## The Reference System (`setReference` & `parentAs`)

When building deeply nested declarative UI trees, you often need a direct variable handle to a specific child view (for example, to update a `Label`'s text or trigger a state change from a sibling button).

**`setReference`** solves this directly inside the fluent chain without breaking nesting or losing the concrete type.

### Signature
```d
public This setReference(this This, T)(ref T target) if (is(This : T))
```

### Usage Example
```d
Label counterLabel;
GroupView cardContainer;

auto ui = new GroupView(
    new Label("Count: 0", 2.0f, Color.white)
        .setReference(counterLabel) // Captures the Label reference inline
        .marginBottom(12),

    new GestureDetector(
        new Label("Increment", 1.5f, Color.white)
            .padding(12, 24)
            .backgroundColor(Color.primary)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 10.0f))
    )
    .onTap((PointerEvent e, GestureDetector self) {
        // Use the captured reference immediately
        counterLabel.setText("Clicked!");
        cardContainer.backgroundColor(Color.accent).updateState();
    })
)
.setReference(cardContainer) // Captures the GroupView reference inline
.vertical()
.centerBoth()
.padding(24)
.backgroundColor(Color.cardDark)
.cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 16.0f));
```

### Navigating Upward with `parentAs`
Every attached child holds `parentReference`. You can cast it cleanly in a fluent or imperative context:
```d
auto parentGroup = myChild.parentAs!GroupView();
```

---

## State System & Dirty Tracking

BraceUI uses an explicit, zero-overhead **dirty-flag state system** so layout and GPU geometry are only recalculated when properties actually change.

### Key Methods on `View`
| Method | Description |
| :--- | :--- |
| `markLayoutDirty()` | Marks this view as needing layout recalculation. If the view has a fixed size and its `layoutStyle` hasn't changed, the dirty state is **contained** to this subtree via `markChildDirty()`, avoiding expensive full-tree relayouts. |
| `markStyleDirty()` | Marks this view's `BraceRenderer` style cache (colors, borders, corner radius vertices, text texture) as needing regeneration. Propagates upward via `markStyleChildDirty()`. |
| `updateState()` | Convenience method that calls both `markLayoutDirty()` and `markStyleDirty()`. Use this whenever you mutate visual or layout properties dynamically at runtime. |

### Stateful Custom Component Pattern
You can combine `WrapperView` / `GroupView`, `setReference`, and `updateState()` to build clean stateful components:

```d
class ToggleCard : WrapperView {
    private bool active = false;
    private View container;
    private Label statusLabel;

    public override View content() {
        return new GestureDetector(
            new GroupView(
                new Label("Feature Toggle", 1.5f, Color.textPrimaryDark),
                new Label("OFF", 1.25f, Color.textSecondaryDark)
                    .setReference(statusLabel)
            )
            .horizontal()
            .spaceBetween()
            .crossCenter()
            .padding(16)
            .width(280)
            .backgroundColor(Color.cardDark)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 12.0f))
            .setReference(container)
        )
        .onTap((PointerEvent e, GestureDetector self) {
            this.toggle();
        });
    }

    public void toggle() {
        active = !active;
        container
            .backgroundColor(active ? Color.success : Color.cardDark)
            .updateState(); // Triggers layout & style recomputation
        statusLabel.setText(active ? "ON" : "OFF"); // Automatically marks layout & style dirty
    }
}
```

---

## Fluent Styling & Layout (`StyleBuilder`)

All fluent properties are generated via mixin templates (`FluentProp`, `SpacingFluent`, `BorderFluent`) and return `cast(This) this`.

### Sizing & Constraints
* `.width(float)` / `.height(float)` / `.size(float w, float h)`
* `.minWidth(float)` / `.minHeight(float)` / `.minSize(float w, float h)`
* `.maxWidth(float)` / `.maxHeight(float)` / `.maxSize(float w, float h)`
* `.percentWidth(float)` / `.percentHeight(float)` / `.percentSize(float w, float h)` (0–100)
* `.top(float)` / `.left(float)` (offset adjustments)

### Spacing (`margin`, `padding`, `boxPadding`)
Overloads support 1, 2, or 4 values, as well as individual sides:
```d
.padding(16)                  // all sides
.padding(12, 24)              // vertical, horizontal
.padding(8, 16, 8, 16)        // top, right, bottom, left
.paddingTop(10).paddingLeft(20)
.margin(8)
.marginBottom(12)
```

### Direction, Flex & Alignment
* **Axis**: `.vertical()`, `.horizontal()`, `.direction(AXIS)`
* **Gaps**: `.verticalGap(float)`, `.horizontalGap(float)`
* **Main Alignment**: `.start()`, `.mainCenter()`, `.end()`, `.spaceBetween()`, `.spaceAround()`, `.spaceEvenly()`
* **Cross Alignment**: `.crossStart()`, `.crossCenter()`, `.crossEnd()`, `.crossStretch()`
* **Combined**: `.centerBoth()` (main + cross center)
* **Stretch**: `.stretch()`, `.noStretch()`, `.horizontalStretch(bool)`, `.verticalStretch(bool)`
* **Flow**: `.wrap(bool)`, `.reverse(bool)`

### Transforms & Clipping
```d
Transform t;
t.rotate = 15.0f; // degrees
t.scaleX = 1.1f;
t.scaleY = 1.1f;
t.transformX = 10.0f;
t.transformY = 0.0f;

myView.transform(t);
```

---

## Colors, Borders & Corner Radii

### `Color`
Includes hex parsing, alpha modification, linear interpolation (`lerp`), and a rich palette of built-in immutable presets (`primary`, `surfaceDark`, `cardDark`, `borderDark`, `danger`, `success`, `warning`, `info`, Tailwind-style `gray50`–`gray900`, etc.):
```d
Color c1 = Color.fromHex("#3B82F6");
Color c2 = Color.fromHex("#10B981AA"); // RRGGBBAA
Color c3 = Color.primary.withAlpha(180);
Color c4 = Color.lerp(Color.primary, Color.accent, 0.5f);
```

### `CornerRadius`
Supports four geometry types via `CORNER_RADIUS_TYPE`: `SQUIRCLE` (smooth superellipse), `ROUND`, `CIRCLE`, and `CUT` (chamfered).
```d
.cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 16.0f))
.cornerRadius(CornerRadius(CORNER_RADIUS_TYPE.ROUND, 12, 12, 0, 0))
```

### `Border`
Supports uniform borders or per-side customization:
```d
.border(2.0f, Color.borderDark)
.borderTop(BorderSide(1.0f, Color.primary))
.borderBottom(BorderSide(3.0f, Color.accent))
```

---

## Typography (`Label`)

`Label` is a `LeafView` that renders cached SDL debug text textures with alignment support (`TEXT_ALIGN.LEFT`, `CENTER`, `RIGHT`, `JUSTIFY`).

```d
new Label("Dashboard", 2.0f, Color.textPrimaryDark)
    .textAlign(TEXT_ALIGN.CENTER)
    .padding(8, 16)
```

* **`setText(string value)`**: Updates the displayed string and automatically calls `markStyleDirty()` and `markLayoutDirty()` if the text changed.
* **`getText()`**: Returns the current text.

---

## Pointer Routing & Gestures (`GestureDetector`)

BraceUI includes a full `PointerRouter` supporting mouse and touch events, pointer capture, occlusion, and hover tracking.

### `POINTER_EVENTS` Modes
* `POINTER_EVENTS.AUTO`: Blocks pointer if `backgroundColor.alpha > 0`.
* `POINTER_EVENTS.BLOCK`: Always claims pointer events (default for `GestureDetector`).
* `POINTER_EVENTS.PASS`: Allows events to pass through.
* `POINTER_EVENTS.NONE`: Completely ignored by hit testing.

### `GestureDetector` Fluent Callbacks
Wrap any view in a `GestureDetector` to attach interactive handlers:
* `.onPressIn((e, self) { ... })`
* `.onPressOut((e, self) { ... })`
* `.onTap((e, self) { ... })`
* `.onLongPress((e, self) { ... })` (default threshold: `500ms`)
* `.onDrag((e, self) { ... })` (default `touchSlop`: `10.0f`)
* `.onHold((e, self) { ... })` (fires every frame while held)
* `.onCancel((e, self) { ... })`
* `.onHoverIn((e, self) { ... })`
* `.onHover((e, self) { ... })`
* `.onHoverOut((e, self) { ... })`
* `.canInteract(() => isEnabled)` (dynamically guard interactions)

---

## Animation System (`Animation` & Easing)

`Animation` is a fluent value interpolator managed automatically by `View` during the render loop.

### Built-in Easing Functions
* `easeLinear`
* `easeInCubic`
* `easeOutCubic`
* `easeInOutCubic` (default)
* `easeOutBounce`
* `springOvershoot`

### Fluent Animation Chaining
```d
myView.createAnimation((View self) {
    return Animation()
        .from(0.0)
        .to(15.0)
        .withDuration(600.0)
        .delay(100.0)
        .withEasing(toDelegate(&springOvershoot))
        .withSetter((float value) {
            self.boxStyle.transform.rotate = value;
        })
        .reverseInfinity(250.0)
        .start();
});
```

---

## Lifecycle Hooks (`eachFrame`, `eachEvent`)

Any `View` can attach per-frame or per-SDL-event callbacks fluently:
```d
new View()
    .size(100, 100)
    .eachFrame((SDL_Renderer* renderer, View self) {
        // Custom per-frame logic
    })
    .eachEvent((SDL_Event event, View self) {
        // Raw SDL event handling (e.g., keyboard input)
    });
```

---

## Full Interactive Example

A complete, runnable declarative example combining nesting, `setReference`, `updateState()`, `GestureDetector`, hover states, and animations:

```d
import braceui;
import std.conv : to;

void main() {
    int count = 0;
    Label countLabel;
    View cardBox;

    WindowProperties props;
    props.title = "BraceUI Counter Demo";
    props.width = 480;
    props.height = 360;

    auto app = new BraceApplication(
        props,
        new GroupView(
            new GroupView(
                new Label("BraceUI Counter", 1.5f, Color.textSecondaryDark),
                new Label("0", 3.0f, Color.textPrimaryDark)
                    .setReference(countLabel)
                    .margin(12, 0),
                new GroupView(
                    new GestureDetector(
                        new Label("- Decrement", 1.25f, Color.white)
                            .padding(10, 18)
                            .backgroundColor(Color.secondary)
                            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 10.0f))
                    )
                    .onTap((PointerEvent e, GestureDetector self) {
                        count--;
                        countLabel.setText(count.to!string);
                    })
                    .onHoverIn((PointerEvent e, GestureDetector self) {
                        self.child.backgroundColor(Color.secondaryHover).updateState();
                    })
                    .onHoverOut((PointerEvent e, GestureDetector self) {
                        self.child.backgroundColor(Color.secondary).updateState();
                    }),

                    new GestureDetector(
                        new Label("+ Increment", 1.25f, Color.white)
                            .padding(10, 18)
                            .backgroundColor(Color.primary)
                            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 10.0f))
                    )
                    .onTap((PointerEvent e, GestureDetector self) {
                        count++;
                        countLabel.setText(count.to!string);
                        cardBox.createAnimation((View target) {
                            return Animation()
                                .from(1.0)
                                .to(1.06)
                                .withDuration(140.0)
                                .withEasing(toDelegate(&easeOutCubic))
                                .withSetter((float s) {
                                    target.boxStyle.transform.scaleX = s;
                                    target.boxStyle.transform.scaleY = s;
                                })
                                .whenFinished(() {
                                    target.boxStyle.transform.scaleX = 1.0f;
                                    target.boxStyle.transform.scaleY = 1.0f;
                                })
                                .start();
                        });
                    })
                    .onHoverIn((PointerEvent e, GestureDetector self) {
                        self.child.backgroundColor(Color.primaryHover).updateState();
                    })
                    .onHoverOut((PointerEvent e, GestureDetector self) {
                        self.child.backgroundColor(Color.primary).updateState();
                    })
                )
                .horizontal()
                .horizontalGap(12)
                .mainCenter()
            )
            .setReference(cardBox)
            .vertical()
            .centerBoth()
            .padding(28)
            .backgroundColor(Color.cardDark)
            .border(1.0f, Color.borderDark)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 20.0f))
        )
        .vertical()
        .centerBoth()
        .stretch()
        .backgroundColor(Color.surfaceDark)
    )
    .backgroundColor(Color.surfaceDark);

    app.runApplication();
}
```