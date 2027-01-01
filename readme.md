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

# Getting Started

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
For an example you havev compicated Button and it has a lots of event handlers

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
So you have 2 methods one of them is propert
`This onTap(this This)(PointerEvent event, )`