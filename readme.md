# Getting Started

# So much better documentation coming soon

## Requirements
**SDL3**

## Creating a Project
```bash
dub run glintui:cli -- new <project_name>
```

## Label
### !It uses SDL_DEBUG_TEXT for now. It will change as soos as possible to ttf (Skia)!

```d
new Label("Hello, GlintUI")
```

## Simple Box
```d
new LeafView()
    .size(100, 100)
    .cornerRadius(24)
    .backgroundColor(Color.redColor)
```

# EntryPoint

There is `GlintApplication` class that is the Window and content manager
you use `@EntryPoint` to define the entry point of your applcation

```d
class MyCoolApplication : GlintApplication {
    override View content() {
        return new Label("Hello, GlintUI!");
    }
}
```

## Base Components for now (we are planning to add over 200 components)

```d
Label
LeafView
WrapperView
GroupView
```

# Create a View class and function

You can inheritance a View inherited class as you want and use it

**If you create a class and inherite it from a child acceptable class the class itself will be the wrapper of its content it will not return the content itself**

```d
class ContentView : WrapperView {
    override View content() { // Children
        return new Label("Hello, GlintUI!");
    }
}
```

same of it in function definition

```d
View contentView() {
    return WrapperView( // Single child view
        new Label("Hello, GlintUI")
    );
}
```

**When to use class:** When the code is complicated or you will override some properties without make the code ugly.
For an example you have compicated Button and it has a lots of event handlers

```d
View myButton(string title, void delegate onTap) {
    return GestureDetector(
        new Label(title)
    )
    .centerBoth; // To center verticaly and horizontaly
    .cornerRadius(24) // 24 Corner radius value of Squircle shape
    .backgroundColor(Color.redColor)
    .size(230, 64) // width: 230, height: 64 frame
    .onHoverIn((event, self) {
        self
            .backgroundColor(Color.orange)
            .updateStyles();
    })
    .onHoverOut((event, self) {
        self
            .backgroundColor(Color.redColor)
            .updateStyles();
    })
    .onPressIn((event, self) {
        self
            .backgroundColor(Color.rose)
            .updateStyles();
    })
    .onPressOut((event, self) {
        self
            .backgroundColor(Color.orange)
            .updateStyles();
    })
    .onTap((event, self) {
        self
            .backgroundColor(Color.greenColor)
            .updateStyles();
        onTap();
    });
}
```

as you see the code is too ugly. You have to agree with me:)
so we use class istead of defining function

```d
class MyButton : GestureDetector() {
    protected string title;

    this(string title) {
        this.title = title;
    }

    override onHoverIn(PointerEvent event) {
        self
            .backgroundColor(Color.orange)
            .updateStyles();
    }

    override onHoverOut(PointerEvent event) {
        self
            .backgroundColor(Color.redColor)
            .updateStyles();
    }

    override onPressIn(PointerEvent event) {
        self
            .backgroundColor(Color.rose)
            .updateStyles();
    }

    override onPressOut(PointerEvent event) {
        self
            .backgroundColor(Color.orange)
            .updateStyles();
    }

    override View content() {
        this
            .centerBoth; // To center verticaly and horizontaly
            .cornerRadius(24) // 24 Corner radius value of Squircle shape
            .backgroundColor(Color.redColor)
            .size(230, 64)
        return new Label(this.title); 
    }
}
```

### usage

function
```d
myButton("Hello, GlintUI!", () { foo(); })
```

class
```d
new MyButton("Hello, GlintUI")
    .onTap(() {
        foo()
    })
```

but how ve override `onTap` and use it as property
So you have 2 methods one of them is propert `protected void onTap(PointerEvent event)` and the other is `public auto ref onTap(this This)(void delegate(PointerEvent event, This self) cb)`

- `onPressIn(cb)` — Registers the pointer-down handler; `self` is typed as `This`.
- `onPressOut(cb)` — Registers the pointer-release handler; `self` is typed as `This`.
- `onTap(cb)` — Registers the tap handler and marks `onTapHasHandler`; `self` is typed as `This`.
- `onLongPress(cb)` — Registers the long-press handler; `self` is typed as `This`.
- `onDrag(cb)` — Registers the drag handler and marks `onDragHasHandler`; `self` is typed as `This`.
- `onHold(cb)` — Registers the hold handler; `self` is typed as `This`.
- `onCancel(cb)` — Registers the cancellation handler; `self` is typed as `This`.
- `onHoverIn(cb)` — Registers the pointer-enter handler; `self` is typed as `This`.
- `onHover(cb)` — Registers the pointer-move-while-inside handler; `self` is typed as `This`.
- `onHoverOut(cb)` — Registers the pointer-leave handler; `self` is typed as `This`.
```d
public struct PointerEvent {
    public PointerId pointer;
    public POINTER_PHASE phase;
    public float x = 0.0f;
    public float y = 0.0f;
    public float deltaX = 0.0f;
    public float deltaY = 0.0f;
    public ulong time;
    public bool inside;
}
```
# Lets create an Animation
dont be afraid its much simpler than you think

```d
.createAnimation(Animation animation)
```
this method adds the animation you gave to animations list

every animation after finishes it removes from the animations list
every View have animation list for itself
you can give animition to other View within another View
animation is just a hook runs a function every frame with value of the easing you made or choose
here is a small example

```d
.createAnimation(
    0, // begin
    100, //end
    1000, //duration in ms
    (value, self) { // the value and the reference
        self.transformX(value);
    }
)
```

Its simple and easy

you can log the value or do whatever you want
```d
(value, self) { // the value and the reference
    self.transformX(value);
    writeln(value);
}
```

want to set an easing
```d
.createAnimation(
    0, // begin
    100, //end
    1000, //duration in ms
    (value, self) { // the value and the reference
        self.transformX(value);
    },
    toDelegate(&springOvershoot)
)
```
or set the easing yourself

`this(double fromValue, double toValue, double duration = 168.0,
         void delegate(float) setter = null,
         double delegate(double) easingFunction = toDelegate(&easeInOutCubic))`

`this(double fromValue, double toValue, double duration,
         double startDelay, double repeatDelay,
         void delegate(float) setter,
         double delegate(double) easingFunction = toDelegate(&easeInOutCubic),
         void delegate() onComplete = null)`

**ready easing for you**
```d
double springOvershoot(double t) pure nothrow @nogc
double easeLinear(double t) pure nothrow @nogc
double easeInCubic(double t) pure nothrow @nogc
double easeOutCubic(double t) pure nothrow @nogc
double easeInOutCubic(double t) pure nothrow @nogc
double easeOutBounce(double t) pure nothrow @nogc
```

**There is some properties for animations**

```d
    @property bool isFinished() const pure nothrow @nogc
    @property bool isStarted() const pure nothrow @nogc
    @property bool isInfinite() const pure nothrow @nogc
    ref Animation whenFinished(void delegate() fn)
    ref Animation withDuration(double milliseconds)
    ref Animation delay(double milliseconds)
    ref Animation from(double value)
    ref Animation to(double value)
    ref Animation withSetter(void delegate(float) fn)
    ref Animation withEasing(double delegate(double) fn))
    ref Animation infinity(double repeatDelayMS = 0.0, int repeatInterval = 1)
    ref Animation reverseInfinity(double repeatDelayMS = 0.0, int repeatInterval = 1)
    ref Animation start(void delegate() onFinish = null)
    private void onCycleCompleted(ulong nowMS)
    float getValue(ulong nowMS)
```

`infinity() reverseInfinity()` is to keep animation alive forever until someone tels them to stop.

# Overlays
overlasy is basicly a View on top of other Views for drawers popups dialogs and some other stuff

```d
@EntryPoint
class MyCoolApplication : GlintApplication {
    override View[] overlays() {
        return [
            new Label("I`m in overlay!");
        ];
    }
}
```
more you go down in the list the more you go up in the overlays.

# Alignments
alignments are easy to use in GlintUI just know these

```d
.mainAlignment             // (MAIN_ALIGNMENT value)
.crossAlignment            // (CROSS_ALIGNMENT value)
.start                     // ()
.end                       // ()
.spaceBetween              // ()
.spaceAround               // ()
.spaceEvenly               // ()
.mainCenter                // ()
.centerBoth                // ()
.crossStart                // ()
.crossCenter               // ()
.crossEnd                  // ()
.crossStretch              // ()
.verticalGap               // (float value)
.horizontalGap             // (float value)
.direction                 // (AXIS value)
.vertical                  // ()
.horizontal                // ()
.stack                     // ()
```

```d
public enum AXIS { HORIZONTAL, VERTICAL, STACK }

public enum MAIN_ALIGNMENT { START, CENTER, END, SPACE_BETWEEN, SPACE_AROUND, SPACE_EVENLY }

public enum CROSS_ALIGNMENT { START, CENTER, END, STRETCH }
```
you will understand by its name.

# eachEvent and eachFrame

these are 2 methods and properties for each View to run
```d
.eachEvent((SDL_Event event, self) {})
.eachFrame((SDL_Renderer* renderer, self) {})
```
or override it in class to not make the code ugly.

# Nearly all the style properties
```d
width                     // () -> float
width                     // (float value)
height                    // () -> float
height                    // (float value)
minWidth                  // () -> float
minWidth                  // (float value)
minHeight                 // () -> float
minHeight                 // (float value)
maxWidth                  // () -> float
maxWidth                  // (float value)
maxHeight                 // () -> float
maxHeight                 // (float value)
size                      // (float w, float h)

percentWidth              // () -> float
percentWidth              // (float value)
percentHeight             // () -> float
percentHeight             // (float value)
percentSize               // (float w, float h)
minSize                   // (float w, float h)
maxSize                   // (float w, float h)

margin                    // () -> Spacing
margin                    // (Spacing value)
margin                    // (float all)
margin                    // (float vertical, float horizontal)
margin                    // (float top, float right, float bottom, float left)
marginTop                 // (float value)
marginRight               // (float value)
marginBottom              // (float value)
marginLeft                // (float value)
marginVertical            // () -> float
marginVertical            // (float value)
marginHorizontal          // () -> float
marginHorizontal          // (float value)

padding                   // () -> Spacing
padding                   // (Spacing value)
padding                   // (float all)
padding                   // (float vertical, float horizontal)
padding                   // (float top, float right, float bottom, float left)
paddingTop                // (float value)
paddingRight              // (float value)
paddingBottom             // (float value)
paddingLeft               // (float value)
paddingVertical           // () -> float
paddingVertical           // (float value)
paddingHorizontal         // () -> float
paddingHorizontal         // (float value)

boxPadding                // () -> Spacing
boxPadding                // (Spacing value)
boxPadding                // (float all)
boxPadding                // (float vertical, float horizontal)
boxPadding                // (float top, float right, float bottom, float left)
boxPaddingTop             // (float value)
boxPaddingRight           // (float value)
boxPaddingBottom          // (float value)
boxPaddingLeft            // (float value)
boxPaddingVertical        // () -> float
boxPaddingVertical        // (float value)
boxPaddingHorizontal      // () -> float
boxPaddingHorizontal      // (float value)

verticalGap               // () -> float
verticalGap               // (float value)
horizontalGap             // () -> float
horizontalGap             // (float value)
direction                 // () -> AXIS
direction                 // (AXIS value)
vertical                  // ()
horizontal                // ()
stack                     // ()

shadow                    // () -> Shadow
shadow                    // (Shadow value)
shadow                    // (Color color, float offsetX, float offsetY, float blur = 0.0f)
shadowColor               // () -> Color
shadowColor               // (Color value)
shadowBlur                // () -> float
shadowBlur                // (float value)
shadowOffsetX             // () -> float
shadowOffsetX             // (float value)
shadowOffsetY             // () -> float
shadowOffsetY             // (float value)
shadowOffset              // () -> SDL_FPoint
shadowOffset              // (float x, float y)
opacity                   // () -> float
opacity                   // (float value)

mainAlignment             // () -> MAIN_ALIGNMENT
mainAlignment             // (MAIN_ALIGNMENT value)
crossAlignment            // () -> CROSS_ALIGNMENT
crossAlignment            // (CROSS_ALIGNMENT value)
start                     // ()
end                       // ()
spaceBetween              // ()
spaceAround               // ()
spaceEvenly               // ()
mainCenter                // ()
centerBoth                // ()
crossStart                // ()
crossCenter               // ()
crossEnd                  // ()
crossStretch              // ()

horizontalStretch         // () -> bool
horizontalStretch         // (bool value)
verticalStretch           // () -> bool
verticalStretch           // (bool value)
stretch                   // ()
noStretch                 // ()

wrap                      // () -> bool
wrap                      // (bool value)
reverse                   // () -> bool
reverse                   // (bool value)
top                       // () -> float
top                       // (float value)
left                      // () -> float
left                      // (float value)

boxFrame                  // () -> Frame
boxFrame                  // (Frame value)
crop                      // () -> Crop
crop                      // (Crop value)
backgroundColor           // () -> Color
backgroundColor           // (Color value)

border                    // () -> Border
border                    // (Border value)
border                    // (BorderSide all)
border                    // (float width, Color color)
borderTop                 // (BorderSide side)
borderRight               // (BorderSide side)
borderBottom              // (BorderSide side)
borderLeft                // (BorderSide side)
borderWidth               // () -> float
borderWidth               // (float value)
borderColor               // () -> Color
borderColor               // (Color value)
textAlign                 // () -> TEXT_ALIGN
textAlign                 // (TEXT_ALIGN value)

cornerRadius              // () -> CornerRadius
cornerRadius              // (CornerRadius value)
cornerRadius              // (float radius)
cornerRadius              // (float topLeft, float topRight, float bottomLeft, float bottomRight)
cornerRadiusType          // () -> CORNER_RADIUS_TYPE
cornerRadiusType          // (CORNER_RADIUS_TYPE value)
cornerRadiusTopLeft       // () -> float
cornerRadiusTopLeft       // (float value)
cornerRadiusTopRight      // () -> float
cornerRadiusTopRight      // (float value)
cornerRadiusBottomLeft    // () -> float
cornerRadiusBottomLeft    // (float value)
cornerRadiusBottomRight   // () -> float
cornerRadiusBottomRight   // (float value)
cornerRadiusTop           // () -> float
cornerRadiusTop           // (float value)
cornerRadiusBottom        // () -> float
cornerRadiusBottom        // (float value)
cornerRadiusLeft          // () -> float
cornerRadiusLeft          // (float value)
cornerRadiusRight         // () -> float
cornerRadiusRight         // (float value)

scale                     // () -> float
scale                     // (float value)
scale                     // (float x, float y)
scaleX                    // () -> float
scaleX                    // (float value)
scaleY                    // () -> float
scaleY                    // (float value)
transformX                // () -> float
transformX                // (float value)
transformY                // () -> float
transformY                // (float value)
rotate                    // () -> float
rotate                    // (float value)
transform                 // () -> Transform
transform                 // (Transform value)
transform                 // (float x, float y)

boxBeginX                 // () -> float
boxBeginX                 // (float value)
boxBeginY                 // () -> float
boxBeginY                 // (float value)
boxWidth                  // () -> float
boxWidth                  // (float value)
boxHeight                 // () -> float
boxHeight                 // (float value)
boxPosition               // (float beginX, float beginY)
boxSize                   // (float w, float h)

pointerEvent              // () -> POINTER_EVENTS
pointerEvent              // (POINTER_EVENTS EVENT)
```

# How GlintUI works

ok now lets look under the hood. Dont worry its not that scary

## The big picture

Everything on the screen is a `View`. Views make a tree and your `GlintApplication` is the root of it (it is a `WrapperView` itself)

```
GlintApplication
 └─ your content()
     ├─ Label
     └─ GestureDetector
          └─ Label
overlays()  (separate trees drawn on top)
```

- `StyleBuilder` holds the style and gives you the chaining methods
- `View` adds layout, rendering, events and animations
- `LeafView` has no child, `WrapperView` has one child, `GroupView` has many
- `GlintRenderer` turns a style into triangles for SDL. Every View has its own

Every View has two style boxes. `layoutStyle` is what you **ask** for (size, padding, alignment) and `boxStyle` is what gets **drawn** (the final frame, colors, border, transform)

## How it starts

`@EntryPoint` only marks the class. You still need a `main` that looks for it

```d
void main() {
    runEntryPoint!(mixin(__MODULE__))();
}
```

Then this happens

1. GlintUI finds the `@EntryPoint` class in your module at compile time
2. The constructor builds `content()` and `overlays()`
3. `runApplication()` calculates the first layout and styles
4. `Viewport` asks `SDLWindowManager` to create the window and the renderer
5. The loop starts and runs until you close the window

Want another window size or title? Override `windowProperties()` (default is 600x800)

```d
override WindowProperties windowProperties() {
    WindowProperties props;
    props.title = "My App";
    props.width = 400;
    props.height = 700;
    return props;
}
```

## One frame

Every frame does these in order (VSync is on)

1. **Events** are read from SDL. Quit and resize are handled, pointers go to `PointerRouter`, then `eachEvent` runs
2. **`eachFrame`** runs on every View, then `onFrame(deltaSeconds)`
3. **Animations** move one step
4. **Layout** is recalculated only where it is needed
5. **Styles** are recalculated only where they are dirty
6. **Render**: clear with the app background color, draw the tree, draw the overlays, present

`targetFPS` is in `WindowProperties` but the loop does not use it yet

## Layout

Its a simple rule: **constraints go down, sizes go up, parent sets the position**

1. Parent gives the child a `BoxConstraints` (min and max width/height)
2. Child calculates its size with its own style and its content
3. Parent moves the child by the alignment values

So `margin` is the space outside, `padding` is the space inside. `GroupView` puts children in a column (default), a row or a stack. In a row or column, stretched children share the space that is left

**Note:** the app root is only as big as its content. To center something in the window give the root (or a wrapper) a full size

```d
new WrapperView(new Label("center"))
    .percentSize(100, 100)
    .centerBoth
```

## Dirty flags

GlintUI does not recalculate everything every frame

- `markLayoutDirty()` when size or position rules changed
- `markStyleDirty()` when colors, corner type or text changed
- `updateState()` does both

Changing a property does **not** mark the View by itself. `Label.setText()` does it for you

`transformX`, `transformY`, `scale`, `rotate` and `opacity` are read on every frame so they need no mark. Thats why they are the best ones for animations

## Drawing

There are no images for shapes. `GlintRenderer` makes vertices (shadow, then fill, then border), adds a soft edge for anti aliasing and sends them with `SDL_RenderGeometry`. The transform matrix of the parent is applied to the children too, and opacity is multiplied down the tree

Text is drawn once into a texture with the SDL debug font (8x8 per character) and reused until the text changes

## Pointer events

1. `PointerRouter` starts from the top (last overlay first, last child first)
2. It finds the Views under the pointer. Transforms are counted too
3. On press these Views **capture** the pointer, so they get the move and release even if you leave them

Who blocks the Views behind it?

- `AUTO` (default) blocks if it has a visible background
- `BLOCK` always blocks and also stops its parents from getting the event (`GestureDetector` uses this)
- `PASS` gets the event but does not block
- `NONE` it and its children are ignored

Moving more than `touchSlop` (10px) is a drag. Holding for `longPressMillis` (500ms) is a long press. **Long press only fires if there is no tap handler**. Hover works only with mouse

## Things to watch out for

**1. Changing a color in an event.** `updateStyles()` alone does nothing if the View is not dirty

```d
.onHoverIn((event, self) {
    self.backgroundColor(Color.orange);
    self.markStyleDirty();
})
```

**2. `content()` runs inside the base constructor.** If it needs a field, set the field first and then call `super()`

```d
this(string title) {
    this.title = title;
    super();
}
```

`GlintApplication` and `GroupView` subclasses can call `content()` twice, so dont put side effects in it

**3. Overriding `onTap` hides `onTap(cb)`.** Add an `alias` to keep both (same for the other events)

```d
alias onTap = GestureDetector.onTap;

protected override void onTap(PointerEvent event) {}
```

**4. `createAnimation` takes an `Animation`.** The short form with `(value, self)` is not in the code yet. Use this

```d
new LeafView()
    .size(100, 100)
    .backgroundColor(Color.redColor)
    .createAnimation((LeafView self) => Animation(0, 100, 1000, (float value) {
        self.transformX(value);
    }))
```