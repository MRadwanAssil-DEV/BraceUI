# SiliconUI

SiliconUI is a small declarative-style UI framework for D, built on SDL3. It represents an interface as a tree of `View` objects. Views measure and arrange their children, render through SDL, receive pointer input, and can own animations.

> Targeting **Skia** Renderer and over **200 Component** 

## Contents

- [Requirements](#requirements)
- [Project structure](#project-structure)
- [Installation and project creation](#installation-and-project-creation)
- [Your first application](#your-first-application)
- [Application entry point and startup](#application-entry-point-and-startup)
- [The view tree](#the-view-tree)
- [Built-in views](#built-in-views)
- [Layout and sizing](#layout-and-sizing)
- [Styling](#styling)
- [Colors, borders, corners, shadows, and transforms](#colors-borders-corners-shadows-and-transforms)
- [Events and pointer interaction](#events-and-pointer-interaction)
- [Animations](#animations)
- [Overlays](#overlays)
- [Lifecycle and frame pipeline](#lifecycle-and-frame-pipeline)
- [References and `setReference`](#references-and-setreference)
- [API reference](#api-reference)
- [Extending SiliconUI](#extending-silicon_ui)
- [Current limitations and implementation notes](#current-limitations-and-implementation-notes)

## Requirements

- D
- SDL3
- SDL3_ttf
- Bindings provided by `bindbc-sdl`
- The SiliconUI package

The package imports SDL through `bindbc.sdl`. SDL3 must be available to the application at runtime. Depending on the platform and how `bindbc-sdl` is configured, the SDL loader may need to be available as well.

## Project structure

A project using the requested layout can be organized as follows:

```text
my-project/
├── dub.sdl                 # or dub.json
├── index/
│   └── entry.d             # application bootstrap; contains main()
└── source/
    └── app.d               # application classes and UI code
```

to create a project
```bash
dub run silicon_ui:cli -- new <project_name>
```

Keep application/UI implementation in `source/app.d`. The entry file `index/entry.d` is the bootstrap and is responsible for invoking the entry-point discovery function. Do not put a second `main()` in `app.d`.

The `@EntryPoint` type must be visible in the module passed to `runEntryPoint`. The source implementation searches the members of that module for a class carrying the `EntryPoint` UDA.

### `index/entry.d`

```d
import silicon_ui;

void main() {
    runEntryPoint!(app)();
}
```

Here, `app` is the module containing the application class. Make sure the module is imported or otherwise visible to `entry.d`; for example, the exact import/module declaration depends on the module name and your DUB source paths.

### `source/app.d`

```d
module app;

import silicon_ui;

@EntryPoint
class MyApplication : SiliconApplication {
    override View content() {
        return new Text("Hello, SiliconUI!")
            .size(260, 48)
            .fontSize(10)
            .centerBoth;
    }
}
```

`entry.d` owns `main()`. `app.d` owns the `@EntryPoint` application class and its UI.

## Installation and project creation

If the SiliconUI package exposes the CLI described by the project setup, create a project with:

```bash
dub run silicon_ui:cli -- new my-project
```

Then inspect the generated DUB configuration and ensure that SDL3 and SiliconUI are configured for your platform.

## Your first application

The smallest useful application consists of an entry-point class and a root view:

```d
module app;

import silicon_ui;

@EntryPoint
class HelloApplication : SiliconApplication {
    override View content() {
        return new Text("Hello, SiliconUI!");
    }
}
```

The framework constructs the application, builds its content, creates the SDL window and renderer, and starts the event/render loop.

### A styled view

```d
override View content() {
    return new LeafView()
        .size(240, 100)
        .cornerRadius(20)
        .backgroundColor(Color.blueColor);
}
```

### A small layout

```d
override View content() {
    return new GroupView (
        new Text("Welcome"),
        new Text("This is SiliconUI.")
    )
    .vertical
    .padding(20)
    .verticalGap(12)
    .centerBoth;
}
```

`GroupView` arranges multiple children. Its default direction is vertical; `.horizontal` changes it to a row and `.stack` overlays children.

## Application entry point and startup

### `@EntryPoint`

`EntryPoint` is a UDA marker. Apply it to exactly one application class in the module passed to `runEntryPoint`.

```d
@EntryPoint
class MyApplication : SiliconApplication {
    override View content() {
        return new Text("Running");
    }
}
```

### `runEntryPoint`

```d
runEntryPoint!(app)();
```

The template `FindMainActivity` inspects `__traits(allMembers, app)` and selects the first class marked with `@EntryPoint`. If no matching class is found, compilation fails with a message indicating that no entry-point class was found in the module.

`runEntryPoint` constructs that class and calls `runApplication()`.

### `SiliconApplication`

`SiliconApplication` is the application/root manager. Override `content()` to provide the main view tree. Override `overlays()` when you need top-level views rendered above the main content. Override `windowProperties()` to customize the window.

```d
@EntryPoint
class MyApplication : SiliconApplication {
    override View content() {
        return new Text("Main content");
    }

    override WindowProperties windowProperties() {
        WindowProperties properties;
        properties.title = "My SiliconUI App";
        properties.width = 900;
        properties.height = 600;
        properties.targetFPS = 120;
        return properties;
    }
}
```

The source's default `WindowProperties` values are title `"SiliconUI"`, width `600`, height `800`, and `targetFPS = 120`. The current render loop enables VSync; it does not read `targetFPS`.

## The view tree

Every visible UI element is a `View`. The application is the root of the main view tree. A view can have zero, one, or multiple children depending on its class.

```text
SiliconApplication
└── content()
    └── GroupView
        ├── Text
        └── GestureDetector
            └── Text

overlays()
└── overlay views (drawn above the main tree)
```

The core types are:

| Type | Role |
|---|---|
| `View` | Base class: layout, style, rendering, events, and animations |
| `LeafView` | A view with no child |
| `WrapperView` | A view with one child |
| `GroupView` | A view with multiple children |
| `Text` | TTF-backed text view with width-based wrapping |
| `GestureDetector` | Wrapper view that recognizes pointer gestures |
| `SiliconApplication` | Application root and lifecycle manager |

### `StyleBuilder`

`StyleBuilder` is the base class of `View`. It owns `layoutStyle` and `boxStyle` and exposes the fluent styling API. Since all views inherit from `View`, these style methods are available on built-in views and custom subclasses.

### `IView`

`IView` declares the two layout methods:

```d
Frame calculateOwnFrame(
    float beginX,
    float beginY,
    BoxConstraints boxConstraints
);

Frame calculateContentFrame(
    float beginX,
    float beginY,
    BoxConstraints boxConstraints
);
```

## Built-in views

### `LeafView`

A leaf has no children. Use it for colored shapes, panels, spacers, and other visual elements that do not need child content.

```d
new LeafView()
    .size(120, 80)
    .backgroundColor(Color.redColor)
    .cornerRadius(16);
```

### `WrapperView`

A wrapper owns one `View` child. It is useful when a single child needs layout, styling, event handling, or a custom wrapper behavior.

```d
new WrapperView(
    new Text("Inside a wrapper")
)
    .padding(16)
    .backgroundColor(Color.slate);
```

The constructor accepts an optional child. `content()` returns the wrapper's child. A subclass can override `content()` to provide its child.

### `GroupView`

A group owns multiple children and performs row, column, or stack layout.

```d
new GroupView(
    new Text("First"),
    new Text("Second"),
    new Text("Third")
)
.vertical
.verticalGap(8);
```

The source provides both a variadic constructor and an array-based constructor. Children can also be changed at runtime:

```d
auto group = new GroupView();
group.addChild(new Text("Added"));
group.removeChild(/* a View reference */);
```

`addChild` ignores a null child and avoids adding the same child reference twice. `removeChild` removes the matching child and clears its parent relationship when appropriate.

### `Text`

```d
new Text(
    "Hello",
    1.0f,
    Color(255, 255, 255, 255)
);
```

Constructor arguments:

1. `text`: initial text (default `""`)
2. `scale`: legacy size multiplier (default `1.0f`; maps to a 16 px font size)
3. `textColor`: text color (default opaque white)

Methods:

```d
auto text = new Text("Updated text")
    .fontPath("assets/fonts/Inter-Regular.ttf")
    .fontSize(18)
    .fontWeight(700)
    .letterSpacing(0.5f)
    .lineHeight(24)
    .wrap(true);

text.setText("Changed text");
string current = text.getText();
```

Text wraps by default and its measured height grows with the number of wrapped lines. Set `.wrap(false)` to disable automatic wrapping. `.lineHeight(0)` uses the font's natural line height. Font weight values below `600` use the regular face; `600` and above enable SDL_ttf's bold style. Provide the TTF file with `.fontPath(...)`; the default path is DejaVu Sans on Linux, Arial on Windows, and Arial on macOS. `setText` updates the cached text and marks the view for the required style/layout refresh.

## Layout and sizing

SiliconUI uses a constraint-based layout pass:

1. A parent passes `BoxConstraints` down to a child.
2. The child calculates its own desired size and content size.
3. The parent positions the child according to alignment and spacing rules.

In short: **constraints go down, sizes go up, and the parent positions its children.**

### Fixed and bounded sizes

```d
new LeafView().size(120, 80);
new LeafView().width(120).height(80);
new LeafView().minSize(40, 30);
new LeafView().maxSize(300, 200);
```

The `width` and `height` getters read the configured layout values. Their setters configure the requested dimensions.

### Percentage sizes

```d
new LeafView().percentSize(50, 100);
```

Percentage sizing is resolved against the available parent constraints. A percentage request is not the same as a fixed pixel size.

### Margin and padding

- `margin` is space outside the view.
- `padding` is space inside the view, between its frame and its content.

```d
new Text("Padded")
    .margin(8)
    .padding(12);
```

Supported forms for both `margin` and `padding`:

```d
.margin(8)                  // all sides
.margin(8, 16)              // vertical, horizontal
.margin(4, 8, 12, 16)       // top, right, bottom, left
.margin(Spacing(4, 8, 12, 16))
.marginTop(4)
.marginRight(8)
.marginBottom(12)
.marginLeft(16)
.marginVertical(10)
.marginHorizontal(20)
```

The same overload pattern is available for `padding`.

### Direction and gaps

```d
.vertical
.horizontal
.stack
.verticalGap(10)
.horizontalGap(12)
```

- `AXIS.VERTICAL`: children are laid out top-to-bottom.
- `AXIS.HORIZONTAL`: children are laid out left-to-right.
- `AXIS.STACK`: children share the same stacking area.

A group uses `vertical` by default.

### Alignment

Main-axis alignment:

- `.start`
- `.end`
- `.spaceBetween`
- `.spaceAround`
- `.spaceEvenly`
- `.mainCenter`

Cross-axis alignment:

- `.crossStart`
- `.crossCenter`
- `.crossEnd`
- `.crossStretch`

`.centerBoth` sets both main and cross alignment to center. The main axis depends on the layout direction.

### Stretch and wrapping

```d
.stretch
.noStretch
.wrap(true)
.reverse(true)
```

`stretch` enables horizontal and vertical stretch flags. `noStretch` disables both. `wrap` and `reverse` configure the corresponding layout flags; their concrete effect depends on the parent layout direction and the layout implementation.

### Position and frame properties

The layout style exposes `top` and `left`. The box style exposes the calculated frame. `boxPosition(x, y)` and `boxSize(width, height)` set the box frame values directly; these are low-level frame controls and are not substitutes for normal parent-driven layout.

## Styling

Style is split into two structures:

- `LayoutStyle`: requested layout rules such as size, min/max constraints, margin, padding, direction, alignment, and gaps.
- `BoxStyle`: calculated/rendered properties such as frame, crop, background, corner radius, border, text alignment, transform, and shadow.

A style chain changes the relevant style values and returns the same concrete view type, allowing chaining:

```d
new LeafView()
    .size(180, 100)
    .padding(12)
    .backgroundColor(Color.zinc)
    .cornerRadius(18)
    .opacity(0.9f);
```

### Important: dirty state

Changing a style field does not automatically guarantee that cached layout or render style is recalculated. Use the appropriate invalidation method when changing values directly:

- `markLayoutDirty()` — request a new layout calculation.
- `markStyleDirty()` — request a style/render-style recalculation.
- `updateState()` — marks both layout and style state for update.

The fluent style methods configure the style data; for changes made inside event callbacks, explicitly mark the relevant state dirty. For example:

```d
.onHoverIn((event, self) {
    self.backgroundColor(Color.orange);
    self.markStyleDirty();
})
```

`updateStyles()` performs style updating, but it does not replace marking a view dirty when the underlying data has not been marked for recalculation.

## Colors, borders, corners, shadows, and transforms

### `Color`

`Color` stores RGBA channel values. The source defines these named colors:

```d
Color.transparent
Color.white
Color.black
Color.redColor
Color.greenColor
Color.blueColor
Color.yellow
Color.orange
Color.purple
Color.pink
Color.teal
Color.cyan
Color.indigo
Color.amber
Color.lime
Color.rose
Color.slate
Color.zinc
Color.neutral
Color.stone
```

You can also construct a color directly:

```d
Color(30, 120, 220, 255)
```

The channel order is red, green, blue, alpha.

### Background

```d
.backgroundColor(Color.blueColor)
```

### Corner radius

```d
.cornerRadius(20)
.cornerRadius(12, 12, 4, 4)
.cornerRadiusTop(12)
.cornerRadiusBottom(12)
.cornerRadiusLeft(8)
.cornerRadiusRight(8)
```

The four-value overload is ordered top-left, top-right, bottom-left, bottom-right. `CornerRadius` also carries a corner-radius type. The renderer supports rounded, squircle, and cut corner construction through `CORNER_RADIUS_TYPE`.

### Border

```d
.border(2, Color.white)
.borderWidth(2)
.borderColor(Color.white)
```

Per-side values can be configured with `BorderSide`:

```d
.borderTop(BorderSide(2, Color.white))
.borderRight(BorderSide(1, Color.orange))
.borderBottom(BorderSide(2, Color.white))
.borderLeft(BorderSide(1, Color.orange))
```

The `border` property can also be assigned a complete `Border` or a single `BorderSide` applied to all four edges.

### Shadow

```d
.shadow(Color.black, 0, 6, 12)
.shadowOffset(0, 6)
```

Or assign a `Shadow` value through the `shadow` property. The renderer draws the shadow before the fill and border. The current implementation approximates blur through expanded/softened geometry; it is not a general-purpose GPU blur filter.

### Opacity

```d
.opacity(0.75f)
```

Opacity is clamped by the renderer to the range 0–1 and is multiplied through the view tree.

### Scale and transforms

```d
.scale(1.1f)
.scale(1.1f, 0.9f)
.transform(Transform(/* fields as defined by Transform */))
.transform(10, 20)
```

The `transform(x, y)` overload sets translation. `transformX`, `transformY`, `rotate`, `scaleX`, and `scaleY` are available as properties. Transform values are included in hit testing and rendering. Transform-related values are read during rendering, which is why they are suitable for animation.

### Crop

`crop` is a `BoxStyle` property. `updateCrop(endX, endY, offsetX, offsetY)` updates the crop values used by the view's clipping logic. Crop is a low-level rendering feature; see the `Crop` structure in the API reference.

## Events and pointer interaction

Pointer events are routed through `PointerRouter`. The router hit-tests the view tree, accounts for transforms, tracks pointer capture, and dispatches pointer and hover callbacks.

### `GestureDetector`

`GestureDetector` is a `WrapperView` that adds pointer interaction to a child.

```d
new GestureDetector(
    new Text("Tap me")
)
.size(220, 64)
.cornerRadius(16)
.backgroundColor(Color.blueColor)
.onTap((event, self) {
    writeln("Tapped at ", event.x, ", ", event.y);
});
```

### Callback registration API

Each registration method accepts a delegate with the event and the concrete detector type:

```d
void delegate(PointerEvent event, This self)
```

Available callbacks:

| Method | Meaning |
|---|---|
| `onPressIn(cb)` | Pointer press begins |
| `onPressOut(cb)` | Pointer press is released |
| `onTap(cb)` | A tap is recognized |
| `onLongPress(cb)` | A long press is recognized |
| `onDrag(cb)` | A drag is recognized/moved |
| `onHold(cb)` | Hold callback while the pointer remains held |
| `onCancel(cb)` | Current interaction is cancelled |
| `onHoverIn(cb)` | Pointer enters the detector |
| `onHover(cb)` | Pointer moves while inside |
| `onHoverOut(cb)` | Pointer leaves the detector |

The callback registration methods return `auto ref`, allowing fluent chaining.

### Interaction state

`GestureDetector` exposes:

```d
isPressed()
isHovered()
isDragging()
isTracking()
```

It also exposes these public configuration fields:

```d
touchSlop       // default 10.0f
longPressMillis // default 500
holdDuringDrag  // default true
```

A movement beyond `touchSlop` is treated as a drag. Long-press timing is controlled by `longPressMillis`. The source only triggers long-press recognition when there is no tap handler registered.

`canInteract(callback)` installs a predicate that controls whether interaction is currently allowed. The protected `canInteractOverride()` is an extension point for subclasses.

### Pointer event data

`PointerEvent` contains:

- `pointer`: pointer identifier
- `phase`: pointer phase
- `x`, `y`: pointer coordinates
- `deltaX`, `deltaY`: movement delta
- `time`: event time
- `inside`: whether the pointer is inside the view

### Pointer propagation modes

`View.pointerEvents` uses `POINTER_EVENTS`:

- `AUTO`: default behavior; a visible background can block views behind it.
- `BLOCK`: blocks pointer propagation.
- `PASS`: receives events without blocking the views behind it.
- `NONE`: the view and its children are ignored by pointer routing.

Use the property to configure the view:

```d
view.pointerEvents(POINTER_EVENTS.PASS);
```

### Subclassing gesture behavior

`GestureDetector` provides protected virtual-style hooks such as `onTap(PointerEvent)`, `onPressIn(PointerEvent)`, and `onDrag(PointerEvent)`. You can override these in a subclass. However, an override with the same name hides the public fluent registration overload in D. Add an alias when you need both:

```d
class MyDetector : GestureDetector {
    alias onTap = GestureDetector.onTap;

    protected override void onTap(PointerEvent event) {
        // Custom subclass behavior.
    }
}
```

The source also provides protected `hasDragOverride()` and `hasTapOverride()` hooks for subclass behavior.

## Animations

Each `View` owns an animation list. Add an `Animation` to a view with `createAnimation`.

### Basic animation

The implemented short pattern is to construct an `Animation` and pass it to `createAnimation`:

```d
auto movingView = new LeafView()
    .size(80, 80)
    .backgroundColor(Color.rose);

movingView.createAnimation(
    Animation(
        0,
        100,
        1000,
        (float value) {
            movingView.transformX(value);
        }
    )
);
```

The animation moves a value from 0 to 100 over 1000 milliseconds and applies each value to the view's horizontal translation.

You can also use the receiver-oriented overload:

```d
new LeafView()
    .size(80, 80)
    .createAnimation((LeafView self) {
        return Animation(0, 100, 1000, (float value) {
            self.transformX(value);
        });
    });
```

### Animation constructor forms

The source defines these constructor shapes:

```d
Animation(
    double fromValue,
    double toValue,
    double duration = 168.0,
    void delegate(float) setter = null,
    double delegate(double) easingFunction = toDelegate(&easeInOutCubic)
);
```

```d
Animation(
    double fromValue,
    double toValue,
    double duration,
    double startDelay,
    double repeatDelay,
    void delegate(float) setter,
    double delegate(double) easingFunction = toDelegate(&easeInOutCubic),
    void delegate() onComplete = null
);
```

The setter receives the interpolated value. The easing function receives normalized progress and returns eased progress.

### Easing functions

The source provides:

```d
springOvershoot
easeLinear
easeInCubic
easeOutCubic
easeInOutCubic
easeOutBounce
```

For example:

```d
Animation(0, 100, 700, (float value) {
    view.transformX(value);
}, toDelegate(&springOvershoot));
```

### Animation configuration

The `Animation` struct exposes the following methods and properties:

| Member | Purpose |
|---|---|
| `isFinished` | Whether the animation has finished |
| `isStarted` | Whether it has started |
| `isInfinite` | Whether it repeats indefinitely |
| `whenFinished(fn)` | Registers a completion callback |
| `withDuration(ms)` | Sets duration |
| `delay(ms)` | Sets start delay |
| `from(value)` | Sets the starting value |
| `to(value)` | Sets the target value |
| `withSetter(fn)` | Sets the value setter |
| `withEasing(fn)` | Sets the easing function |
| `infinity(repeatDelayMS, repeatInterval)` | Repeats forward |
| `reverseInfinity(repeatDelayMS, repeatInterval)` | Repeats while reversing direction |
| `start(onFinish)` | Starts the animation |
| `getValue(nowMS)` | Calculates the value at a supplied timestamp |

`infinity()` and `reverseInfinity()` keep an animation active until its repeating behavior is otherwise stopped/removed by application logic. The `View` animation runner updates animations and removes completed finite animations.

### Important implementation detail

Do not use the older shorthand below:

```d
.createAnimation(0, 100, 1000, (value, self) { /* ... */ })
```

That overload is not present in the supplied source. Use an `Animation` instance or the implemented factory delegate overload shown above.

## Overlays

Overlays are separate root views rendered above the main content tree. They are suitable for dialogs, drawers, popups, and other floating UI.

```d
@EntryPoint
class MyApplication : SiliconApplication {
    override View content() {
        return new Text("Main screen");
    }

    override View[] overlays() {
        return [
            new Text("Overlay")
                .padding(12)
                .backgroundColor(Color.zinc)
        ];
    }
}
```

Overlay order matters: later elements in the returned array are drawn above earlier elements. Pointer routing starts from the topmost overlay, so overlay order also affects which view receives pointer input first.

## Lifecycle and frame pipeline

### Startup lifecycle

At a high level:

1. `entry.d` calls `runEntryPoint!(app)()`.
2. `FindMainActivity` scans the selected module for a class marked with `@EntryPoint`.
3. `runEntryPoint` constructs the application and calls `runApplication()`.
4. The application creates its main content and overlay view trees.
5. The viewport/window manager initializes SDL video.
6. SDL window and renderer objects are created.
7. The application performs the initial layout/style work.
8. The rendering loop begins.

### Per-frame work

The implementation's frame processing follows this general order:

1. SDL events are polled/read and quit/resize/pointer input is handled.
2. `eachEvent` callbacks are dispatched.
3. `eachFrame` callbacks run through the view tree.
4. `onFrame(deltaSeconds)` is invoked by the application frame path.
5. Animations advance.
6. Layout is recalculated where constraints or layout state require it.
7. Dirty styles are recalculated.
8. The renderer clears the frame, draws the main view tree, draws overlays, and presents the result.

The renderer enables VSync. Although `WindowProperties` has a `targetFPS` field, the supplied loop does not use it to throttle frames.

### Layout lifecycle

The view caches measured and arranged results. It checks whether constraints have changed and whether the view or its children are dirty before recalculating. This avoids recalculating every view unconditionally on every frame.

### Rendering lifecycle

Each view renders using its `BoxStyle` and a transform matrix. Parent transforms are applied to descendants, and opacity is multiplied down the tree. The shape renderer builds geometry for fills, borders, shadows, and anti-aliased edges, then submits it with SDL geometry rendering.

Text is rendered from TTF fonts into cached SDL textures. The cache is refreshed when text or typography changes.

### Shutdown

The window manager's rendering loop uses scope-based cleanup. When the loop exits, it destroys the renderer, destroys the window, and calls `SDL_Quit` if video was initialized. A quit event or `stopRenderingLoop()` stops the loop.

## References and `setReference`

### Why references exist

Views form a parent/child tree. `parentReference` points from a child to its parent, while `appReference` points to the owning `SiliconApplication`. These references are used for navigating the tree and accessing application context.

The source exposes:

```d
View parentReference;
SiliconApplication appReference;

SiliconApplication application();
void setApplication(SiliconApplication app);
T parentAs(T)();
```

`application()` returns the associated application reference. `setApplication()` assigns it. `parentAs!T()` attempts to access the parent as a requested type; use it only when the actual parent is compatible with `T`.

### `setReference`

The method is defined on `View` as:

```d
public This setReference(this This, T)(ref T target)
    if (is(This : T)) {
    target = cast(T) this;
    return cast(This) this;
}
```

It assigns the current view to a caller-owned reference variable, provided the current concrete view type can be converted to the target type. It returns the same view, so it can be used in a fluent construction chain.

Example:

```d
View savedView;

auto panel = new LeafView()
    .size(180, 90)
    .backgroundColor(Color.blueColor)
    .setReference(savedView);
```

After the chain, `savedView` refers to the created `LeafView` through the `View` base type.

A more specific reference can be used when the static view type is compatible:

```d
Text savedText;

auto text = new Text("Referenced")
    .setReference(savedText);
```

`setReference` does **not**:
- add a child to a parent;
- set `parentReference`;
- set `appReference`;
- search for a view by ID;
- create ownership or lifetime management.

It only assigns the current object to the supplied reference variable. Parent/application links are managed by the view/application tree code.

### Parent-child references

`WrapperView` stores one child in `child`. `GroupView` stores multiple children in `children`. When children are attached, the framework establishes their parent relationship; removing a child clears the relationship as part of the removal path.

A custom wrapper should preserve the normal child attachment conventions rather than treating `setReference` as a tree-registration API.

## API reference

This section summarizes the public API visible in `package.d`. Fluent properties are shown in D property-call style where applicable.

### `WindowProperties`

| Field | Type | Default | Meaning |
|---|---|---:|---|
| `isRunning` | `bool` | `false` | Loop running state |
| `title` | `string` | `"SiliconUI"` | Window title |
| `height` | `int` | `800` | Window height |
| `width` | `int` | `600` | Window width |
| `targetFPS` | `uint` | `120` | Declared target; not currently used by the loop |

### `SDLWindowManager`

Public API:

- `this(WindowProperties)` — creates the manager with window settings.
- `initializeVideo()` — initializes SDL video (and calls `loadSDL()` when that symbol is available).
- `createWindow()` — creates a resizable desktop window; mobile builds use fullscreen and the primary display dimensions.
- `createRenderer()` — creates the SDL renderer, enables VSync, and enables alpha blending.
- `quitSDL()` — stops the loop and destroys renderer/window/SDL resources.
- `stopRenderingLoop()` — sets the running flag to false.
- `startRenderingLoop(callback)` — runs the callback repeatedly while the window is running and guarantees cleanup on exit.

### `Viewport`

`Viewport` is the window/render-loop integration layer. Its public API includes:

- `setWindowProperties(WindowProperties)` — supplies window settings.
- The renderer-loop callback is stored by the viewport and used by the application loop.

### `StyleBuilder` and inherited view style API

The following APIs are inherited by `View` and therefore by every built-in view.

#### Sizing and constraints

| API | Description |
|---|---|
| `width` | Get/set requested width |
| `height` | Get/set requested height |
| `minWidth`, `minHeight` | Get/set minimum dimensions |
| `maxWidth`, `maxHeight` | Get/set maximum dimensions |
| `size(w, h)` | Set width and height |
| `percentWidth`, `percentHeight` | Get/set percentage dimensions |
| `percentSize(w, h)` | Set both percentage dimensions |
| `minSize(w, h)` | Set minimum size |
| `maxSize(w, h)` | Set maximum size |

#### Spacing

Both `margin` and `padding` provide:

- Getter and setter using `Spacing`
- One-number setter for all sides
- Two-number setter for vertical/horizontal
- Four-number setter for top/right/bottom/left
- `Top`, `Right`, `Bottom`, `Left` setters
- `Vertical` getter/setter
- `Horizontal` getter/setter

Examples: `margin`, `marginTop`, `marginRight`, `marginBottom`, `marginLeft`, `marginVertical`, `marginHorizontal`, and the matching `padding...` members.

#### Layout

| API | Description |
|---|---|
| `vertical()` / `.vertical` | Vertical direction |
| `horizontal()` / `.horizontal` | Horizontal direction |
| `stack()` / `.stack` | Stack direction |
| `direction` | Get/set `AXIS` |
| `mainAlignment` | Get/set main-axis alignment |
| `crossAlignment` | Get/set cross-axis alignment |
| `start`, `end` | Main-axis start/end |
| `spaceBetween`, `spaceAround`, `spaceEvenly` | Main-axis distribution |
| `mainCenter` | Center on main axis |
| `centerBoth` | Center on both axes |
| `crossStart`, `crossCenter`, `crossEnd`, `crossStretch` | Cross-axis alignment |
| `verticalGap`, `horizontalGap` | Get/set gaps |
| `horizontalStretch`, `verticalStretch` | Get/set stretch flags |
| `stretch`, `noStretch` | Enable/disable both stretch flags |
| `wrap` | Get/set wrapping flag |
| `reverse` | Get/set reverse flag |
| `top`, `left` | Get/set layout offsets |

#### Visual style

| API | Description |
|---|---|
| `backgroundColor` | Get/set background color |
| `border` | Get/set complete border, one side for all edges, or width + color |
| `borderTop`, `borderRight`, `borderBottom`, `borderLeft` | Set individual sides |
| `borderWidth`, `borderColor` | Get/set uniform border width/color |
| `cornerRadius` | Get/set corner radius |
| `cornerRadiusTop`, `cornerRadiusBottom`, `cornerRadiusLeft`, `cornerRadiusRight` | Get/set grouped corner radii |
| `shadow` | Get/set shadow or configure with color/offset/blur |
| `shadowOffset` | Get/set shadow offset |
| `opacity` | Get/set opacity |
| `textAlign` | Get/set text alignment |
| `crop` | Get/set crop |
| `boxFrame` | Get/set frame |
| `boxPadding` | Get/set box padding |
| `boxPaddingTop`, `boxPaddingRight`, `boxPaddingBottom`, `boxPaddingLeft` | Set box padding sides |
| `boxPaddingVertical`, `boxPaddingHorizontal` | Get/set grouped box padding |

#### Transform and low-level frame controls

| API | Description |
|---|---|
| `scale` | Get/set uniform scale |
| `scale(x, y)` | Set independent scale |
| `scaleX`, `scaleY` | Get/set axis scale |
| `transform` | Get/set `Transform` |
| `transform(x, y)` | Set translation |
| `transformX`, `transformY` | Get/set translation axes |
| `rotate` | Get/set rotation |
| `boxPosition(x, y)` | Set box frame origin |
| `boxSize(w, h)` | Set box frame dimensions |

`build()` returns the concrete builder/view type and is intended for fluent style construction.

### `View`

Public members and methods:

| Member | Purpose |
|---|---|
| `parentReference` | Parent view reference |
| `appReference` | Owning application reference |
| `arrangedStyle` | Arranged layout style |
| `setReference(ref target)` | Assign this view to a compatible reference variable |
| `application()` | Return application reference |
| `setApplication(app)` | Assign application reference |
| `parentAs!T()` | Access parent as a requested type |
| `eachFrame(renderer)` | Override point for per-frame work |
| `eachEvent(event)` | Override point for per-event work |
| `eachFrame(callback)` | Register a per-frame callback |
| `eachEvent(callback)` | Register a per-event callback |
| `pointerEvents()` | Get pointer routing mode |
| `pointerEvents(value)` | Set pointer routing mode |
| `blocksPointer()` | Determine whether this view blocks pointer propagation |
| `containsPoint(x, y)` | Hit-test point against view |
| `handlePointer(event)` | Pointer handling override point |
| `handleHover(inside, event)` | Hover handling override point |
| `runEachFrameWithContent(renderer)` | Run frame callback and content traversal |
| `runEachEventWithContent(event)` | Run event callback and content traversal |
| `markStyleDirty()` | Mark render style dirty |
| `needsStyleUpdate()` | Query style dirty state |
| `needsLayout(constraints)` | Query whether layout is required |
| `calculateRendererBoxStyle()` | Calculate renderer-facing box style |
| `updateStyles()` | Update styles |
| `eachChild(visitor)` | Visit direct children |
| `updateState()` | Mark layout and style state dirty |
| `markLayoutDirty()` | Mark layout dirty |
| `render(renderer, matrix, opacity)` | Render this view |
| `renderTree(renderer, matrix, opacity)` | Render this view and descendants |
| `move(dx, dy)` | Move view/layout origin |
| `measure(constraints)` | Measure view under constraints |
| `updateCrop(endX, endY, offsetX, offsetY)` | Update crop |
| `calculateOwnFrame(...)` | Calculate own frame |
| `calculateContentFrame(...)` | Calculate content frame |
| `createAnimation(animation)` | Add an animation |
| `createAnimation(factory)` | Create/add an animation using a receiver-aware factory |
| `runEachAnimationForEachChild(ticks)` | Advance animations through the view tree |

`render`, layout methods, and event hooks are also intended extension points for custom view subclasses. Preserve the base-class behavior when overriding them.

### `WrapperView`

- `child`: its single child view.
- `this(View child = null)`: constructor.
- `content()`: returns the child.
- Traverses the child for events, frames, rendering, and animations.
- `calculateContentFrame(...)`: measures and positions the child within the wrapper.

### `GroupView`

- `children`: array of child views.
- `this(View[] children...)`: variadic constructor.
- `this(View[] children = null)`: array constructor.
- `content()`: returns the children.
- `addChild(View)`: add a child.
- `removeChild(View)`: remove a child.
- `eachChild(visitor)`: visit direct children.
- Traverses children for frame/event/animation processing.
- Calculates row, column, wrapping, and stack placement according to its layout style.

### `Text`

- `this(string text = "", float scale = 1.0f, Color textColor = white)`.
- `setText(string)`: change text and invalidate the relevant cached state.
- `getText()`: return text.
- `fontPath`, `fontSize`, `fontWeight`, `letterSpacing`, and `lineHeight`: configure TTF typography.
- `wrap`: enable/disable automatic wrapping (enabled by default).
- `calculateContentFrame(...)`: measure text.
- `calculateRendererBoxStyle()`: update renderer text style.
- `render(...)`: render text.

### `GestureDetector`

Public configuration:

- `touchSlop`
- `longPressMillis`
- `holdDuringDrag`

Public methods:

- `onPressIn`, `onPressOut`, `onTap`, `onLongPress`
- `onDrag`, `onHold`, `onCancel`
- `onHoverIn`, `onHover`, `onHoverOut`
- `canInteract`
- `isPressed`, `isHovered`, `isDragging`, `isTracking`
- inherited `WrapperView` and `View` methods

Protected override hooks:

- `canInteractOverride`
- `hasDragOverride`
- `hasTapOverride`
- `onPressIn`, `onPressOut`, `onTap`, `onLongPress`
- `onDrag`, `onHold`, `onCancel`
- `onHoverIn`, `onHover`, `onHoverOut`

### Core data types and enums

#### `BoxConstraints`

Contains `minWidth`, `minHeight`, `maxWidth`, and `maxHeight`. Defaults are zero minimums and infinite maximums. Used to pass parent constraints into measurement/layout.

#### `Spacing`

Contains `top`, `right`, `bottom`, and `left`. Constructors support:

```d
Spacing(all);
Spacing(vertical, horizontal);
Spacing(top, right, bottom, left);
```

#### `Frame`

Contains:

```d
float beginX;
float beginY;
float width;
float height;
```

#### `Crop`

Contains:

```d
float fromBeginX;
float fromBeginY;
float fromEndX;
float fromEndY;
```

The start values default to zero and end values default to infinity.

#### `LayoutStyle`

Stores requested layout values: min/max dimensions, explicit width/height, percentage width/height, vertical/horizontal gaps, margin, padding, stretch flags, direction, main/cross alignment, wrapping, reverse, and top/left offsets.

#### `BoxStyle`

Stores render-facing values: `frame`, `crop`, `backgroundColor`, `cornerRadius`, `border`, `textAlign`, `padding`, `transform`, and `shadow`.

#### Enums

The source defines these layout enums:

```d
enum AXIS {
    HORIZONTAL,
    VERTICAL,
    STACK
}

enum MAIN_ALIGNMENT {
    START,
    CENTER,
    END,
    SPACE_BETWEEN,
    SPACE_AROUND,
    SPACE_EVENLY
}

enum CROSS_ALIGNMENT {
    START,
    CENTER,
    END,
    STRETCH
}
```

The source also uses `POINTER_EVENTS`, `POINTER_PHASE`, `TEXT_ALIGN`, and `CORNER_RADIUS_TYPE` for pointer routing, pointer event phases, text alignment, and corner geometry respectively.

#### `PointerEvent`

Contains `pointer`, `phase`, `x`, `y`, `deltaX`, `deltaY`, `time`, and `inside`.

#### `Transform`, `Border`, `BorderSide`, `CornerRadius`, and `Shadow`

These are the value types used by the styling API. Construct or assign them using the field/constructor definitions in the package source. Their values are consumed by the renderer to calculate transforms, corner geometry, border geometry, and shadow geometry.

### `SiliconRenderer`

The renderer converts a `BoxStyle` into SDL geometry. The source implementation:

1. Resolves corner geometry.
2. Builds shadow geometry.
3. Builds the background fill and anti-aliased edges.
4. Builds border geometry.
5. Submits vertices and indices through `SDL_RenderGeometry`.
6. Uses a cached SDL texture for text rendering.

Its low-level geometry helpers are implementation details rather than application-facing UI APIs.

### `PointerRouter`

`PointerRouter.handle(event, roots)` processes SDL pointer events against the supplied root views. It performs hit testing, dispatches pointer phases, tracks pointer capture, updates hover state, and cancels stale captures when views are no longer attached.

Applications normally use `GestureDetector` and do not need to instantiate or call `PointerRouter` directly.

## Extending SiliconUI

### Create a custom Component

A wrapper subclass should establish any fields needed by `content()` before calling the base constructor if the base constructor invokes `content()`. For example

```d
class ColoredPanel : LeafView {
    this(Color color) {
        super();
        backgroundColor(color);
        size(180, 100);
        cornerRadius(16);
    }
}
```

```d
class Caption : WrapperView {
    private string caption;

    this(string text) {
        this.caption = text;
        super();
    }

    override View content() {
        return new Text(caption);
    }
}
```

```d
class MyGroup : GroupView {
    override View[] content() {
        return [
            new Text("First child"),
            new Text("Second child"),
            new LeafView()
                .size(100, 100)
                .backgroundColor(Color.redColor)
        ];
    }
}
```

### Create a custom gesture control

```d
class ActionButton : GestureDetector {
    alias onTap = GestureDetector.onTap;

    this(string title) {
        super(new Text(title));
        size(220, 56);
        cornerRadius(14);
        backgroundColor(Color.blueColor);
    }

    protected override void onTap(PointerEvent event) {
        // Perform the action.
    }
}
```

If you need the fluent `onTap(callback)` registration API and also override the protected `onTap(PointerEvent)` hook, keep the alias as shown.

### Function versus class

A helper function is suitable for a small, simple composition:

```d
View makeTitle(string text) {
    return new Text(text)
        .padding(8);
}
```

Use a class when the component has internal state, complex event handling, or behavior that benefits from overriding lifecycle/event methods.

## Current limitations and implementation notes

The following points are important when using the supplied implementation:

1. **Text rendering:** `Text` uses SDL3_ttf. Applications must provide an available TTF font file when the platform default font path is not present.
2. **Animation shorthand:** the `(value, self)` shorthand in older examples is not implemented. Pass an `Animation` or use the receiver-aware animation factory overload.
3. **Frame rate:** `WindowProperties.targetFPS` exists, but the render loop does not use it. VSync is enabled on the SDL renderer.
4. **Dirty flags:** direct mutation of style data must be followed by the appropriate dirty-marking method.
5. **Root sizing:** the application root is measured from its content. To center a view in the whole window, give the root/wrapper a full available size before centering its child.
6. **Content methods:** `content()` may be called more than once by application/group construction paths. Avoid side effects in `content()`.
7. **Constructor order:** if an overridden `content()` reads subclass fields, initialize those fields before calling `super()`.
8. **Gesture method name hiding:** overriding a protected gesture hook can hide the matching fluent callback registration method. Add an alias if both are required.
9. **Pointer hover:** hover behavior is intended for mouse pointer movement; it is not a substitute for touch input.
10. **SDL lifecycle:** the window manager owns SDL initialization and cleanup for the application loop. Avoid independently quitting SDL while the SiliconUI loop is active.

---

## Quick reference: common patterns

### Full-window centered content

```d
override View content() {
    return new WrapperView(
        new Text("Centered")
    )
    .percentSize(100, 100)
    .centerBoth;
}
```

### Vertical card

```d
new GroupView(
    new Text("Card title"),
    new Text("Card description")
)
.vertical
.verticalGap(8)
.padding(20)
.backgroundColor(Color.zinc)
.cornerRadius(18)
.shadow(Color.black, 0, 4, 12);
```

### Interactive view

```d
new GestureDetector(new Text("Click"))
    .size(180, 56)
    .backgroundColor(Color.blueColor)
    .cornerRadius(12)
    .onTap((event, self) {
        writeln("Clicked");
    });
```

### Animated view

```d
new LeafView()
    .size(60, 60)
    .backgroundColor(Color.orange);
    .createAnimation(
        Animation(0, 160, 900, (float value) {
            square.transformX(value);
        }, toDelegate(&easeOutCubic))
    );
```


# Updates
added:
```d
VStack
HStack
ZStack
```