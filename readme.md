# BraceUI

A lightweight UI framework written in D on top of SDL3 (`bindbc.sdl`), featuring a fluent builder API, a flexbox-inspired layout engine, and a geometry-based renderer for rectangles, borders, and rounded corners.

## Architecture Overview

BraceUI separates node state and styling, layout calculation, event dispatch, and SDL rendering across focused modules:

- `node_element` (`NodeElement`): Holds `Style`, `children`, dirty state tracking, and chainable builder methods (`setSize`, `setPadding`, `setMargin`, `setGap`, `setFlexDirection`, `setJustifyContent`, `setAlignItems`, `setBackgroundColor`, `setBorder`, `setBorderRadius`, etc.).
- `view` (`View`): Extends `NodeElement` with component lifecycle hooks (`content()`, `eachFrame()`, `eachEvent()`, `runEventHandler()`, `setState()`), layout pass logic (`calculateLayout()`, `calculateLayoutAt()`), and rendering (`render()`).
- `style` (`Style`, `Frame`, `Edges`, `Gap`, `Color`, enums): Defines layout and visual properties (`FLEX_DIRECTION`, `ALIGN_ITEMS`, `JUSTIFY_CONTENT`, `POSITION_TYPE`).
- `renderer` (`Renderer`): Renders filled rectangles, rectangular strokes, and rounded rectangles/borders using `SDL_RenderFillRect` and `SDL_RenderGeometry` with alpha blending (`SDL_BLENDMODE_BLEND`).
- `sdl_window_manager` & `Viewport`: Initializes SDL video, creates the window and renderer, runs the event and render loop, and forwards events to the root `View`.

## How It Works

### 1. Component Construction and `content()`
When a `View` subclass is instantiated, its constructor calls `this.content()`. If a child `View` is returned, it is appended to `this.children`. Composite components can assemble subtrees inside `content()`, while dynamic views can build or mutate children via `addChild` and `setChildren`.

### 2. State Updates and Dirty Tracking
Calling `setState(callback)` runs the state mutation delegate and marks the node dirty via `markDirty()`. Layout methods (`setSize`, `setPadding`, `setMargin`, `setFlexDirection`, etc.) also mark the node dirty.

### 3. Layout Pass (`calculateLayout` / `calculateLayoutAt`)
During `render(SDL_Renderer*)`:

1. `eachFrame()` runs first.
2. If the node is marked dirty (`isLayoutDirty()`), `calculateLayout()` runs from the node's position.
3. Children are split into `flowChildren` (`POSITION_TYPE.RELATIVE`) and `absChildren` (`POSITION_TYPE.ABSOLUTE`).
4. Flow children are measured recursively, summed along the main axis (`ROW`, `COLUMN`, `ROW_REVERSE`, `COLUMN_REVERSE`) including margins and gaps, and measured across the cross axis.
5. The container resolves its own width and height from explicit specs (`specWidth` / `specHeight`) or natural content size, clamped by `minWidth`/`maxWidth` and `minHeight`/`maxHeight`.
6. Remaining or deficit main-axis space is distributed using `flexGrow` or `flexShrink`, positioned according to `justifyContent` and `isReverse`, and aligned along the cross axis using `alignItems` (`STRETCH`, `FLEX_START`, `CENTER`, `FLEX_END`, `BASELINE`).
7. Absolute children are sized and positioned relative to the container's inner padded origin (`offsetX`, `offsetY`, plus margins).

### 4. Rendering (`Renderer`)
`View.render` draws its own `Style` via `Renderer.renderBaseStyle` / `Renderer.renderSelf`, then recursively calls `render` on each child. `Renderer` clamps `borderRadius` and `borderWidth` to half the smaller side, draws flat regions with `SDL_FRect`, and triangulates rounded corner fans and bands into `SDL_Vertex` buffers submitted through `SDL_RenderGeometry`.

### 5. Event Dispatch
`Viewport.openWindow()` polls `SDL_Event` items in the main loop and passes each event into `content.runEventHandler(event)`, which invokes `eachEvent(event)` on the node and propagates down `this.children`.

## Examples

### Example 1: Dynamic Flexbox Container (`Box` + `ContentView`)
- Defines a `Box` component (`100x100`, semi-transparent red background, `10` border radius) inside `content()`.
- `ContentView` listens for key events:
  - Pressing `D` appends a new `Box` child.
  - Pressing `A` toggles `flexDirection` between `FLEX_DIRECTION.ROW` and `FLEX_DIRECTION.COLUMN`.
- The root `ContentView` is configured with margins, padding, gap, border radius, and background color inside `Viewport`.

```d
import braceui;

class Box : View {
    override View content() {
        return new View()
            .setSize(100, 100)
            .setBackgroundColor(Color(255, 0, 0, 100))
            .setBorderRadius(10);
    }
}

class ContentView : View {
    override void eachEvent(SDL_Event event) {
        switch (event.key.key) {
            case (SDLK_D):
                this.addChild(new Box());
                break;
            case (SDLK_A):
                if (this.style.flexDirection == FLEX_DIRECTION.ROW) {
                    this.setFlexDirection(FLEX_DIRECTION.COLUMN);
                    return;
                }
                this.setFlexDirection(FLEX_DIRECTION.ROW);
                break;
            default:
                break;
        }
    }
}

void main() {
    Viewport()
        .setTitle("BraceUI")
        .setWindowSize(800, 600)
        .setContent(new ContentView()
            .setBackgroundColor(Color(255, 255, 255, 255))
            .setMargin(20)
            .setBorderRadius(30)
            .setGap(10)
            .setPadding(20)
        )
        .openWindow();
}
```

### Example 2: Mouse-Driven Multi-Curve Grid (`CurveCell` + `ContentView`)
- Tracks `mouseX` and `mouseY` on `SDL_EVENT_MOUSE_MOTION` and calls `setState` to rebuild curve cells.
- Generates `curveCount` (`3`) cubic Bezier curves from `(50, 180)` to `(max(50, mouseX), max(180, mouseY))` with spread and arch offsets.
- Samples points along each curve, checks nearby grid cells (`step = 16`) within `maxReach` using point-to-segment distance, computes coverage and interpolation factor `t`, deduplicates cells by grid coordinate key `(gx, gy)` keeping highest coverage, and spawns `ABSOLUTE`-positioned `CurveCell` views colored by curve index, progress `t`, coverage, and tip state.

```d
import braceui;
import std.algorithm : max, min;
import std.math : sqrt;

class CurveCell : View {
    public this(int x, int y, int size, Color bgColor, int radius = 6) {
        this.style.position = POSITION_TYPE.ABSOLUTE;
        this
            .setStartX(x)
            .setStartY(y)
            .setSize(size, size)
            .setBackgroundColor(bgColor)
            .setBorderRadius(radius);
    }
}

class ContentView : View {
    private float mouseX = 250.0f;
    private float mouseY = 250.0f;
    private int step = 16;
    private int curveCount = 3;

    private struct CellInfo {
        int gx;
        int gy;
        float t;
        float coverage;
        int curveIdx;
        bool isTip;
    }

    private Color curveColor(float t, float coverage, int curveIdx, bool isTip = false) {
        t = max(0.0f, min(1.0f, t));
        coverage = max(0.0f, min(1.0f, coverage));

        ubyte r;
        ubyte g;
        ubyte b;

        if (isTip) {
            r = 255;
            g = 225;
            b = 60;
        } else if (curveIdx % 3 == 0) {
            r = cast(ubyte)(95 + (255 - 95) * t);
            g = cast(ubyte)(65 + (90 - 65) * t);
            b = cast(ubyte)(255 + (140 - 255) * t);
        } else if (curveIdx % 3 == 1) {
            r = cast(ubyte)(40 + (120 - 40) * t);
            g = cast(ubyte)(210 + (245 - 210) * t);
            b = cast(ubyte)(235 + (170 - 235) * t);
        } else {
            r = cast(ubyte)(235 + (255 - 235) * t);
            g = cast(ubyte)(90 + (185 - 90) * t);
            b = cast(ubyte)(190 + (75 - 190) * t);
        }

        float curvedCov = coverage * coverage;
        ubyte a = cast(ubyte)(20 + curvedCov * 230.0f);
        return Color(r, g, b, a);
    }

    private float pointToSegmentDist(
        float px, float py,
        float ax, float ay,
        float bx, float by
    ) {
        float vx = bx - ax;
        float vy = by - ay;
        float wx = px - ax;
        float wy = py - ay;

        float lenSq = vx * vx + vy * vy;
        if (lenSq <= 0.00001f) {
            return sqrt(wx * wx + wy * wy);
        }

        float proj = (wx * vx + wy * vy) / lenSq;
        proj = max(0.0f, min(1.0f, proj));

        float closestX = ax + proj * vx;
        float closestY = ay + proj * vy;
        float dx = px - closestX;
        float dy = py - closestY;
        return sqrt(dx * dx + dy * dy);
    }

    private void registerCurve(
        ref CellInfo[long] cells,
        float p0x, float p0y,
        float p3x, float p3y,
        float arch,
        float spreadOffset,
        int curveIdx
    ) {
        float spanX = p3x - p0x;
        float spanY = p3y - p0y;
        float dist = sqrt(spanX * spanX + spanY * spanY);

        float p1x = p0x + spanX * 0.25f + arch * 0.35f;
        float p1y = p0y - arch + spreadOffset;

        float p2x = p0x + spanX * 0.85f;
        float p2y = p0y + spanY + arch * 0.75f - spreadOffset * 0.8f;

        int samples = max(20, cast(int)(dist / cast(float) this.step) * 3);

        float[] curveX = new float[samples + 1];
        float[] curveY = new float[samples + 1];

        for (int i = 0; i <= samples; i++) {
            float t = cast(float) i / cast(float) samples;
            float inv = 1.0f - t;
            float inv2 = inv * inv;
            float t2 = t * t;

            curveX[i] = inv2 * inv * p0x
                      + 3.0f * inv2 * t * p1x
                      + 3.0f * inv * t2 * p2x
                      + t2 * t * p3x;

            curveY[i] = inv2 * inv * p0y
                      + 3.0f * inv2 * t * p1y
                      + 3.0f * inv * t2 * p2y
                      + t2 * t * p3y;
        }

        float maxReach = cast(float) this.step * 1.45f;
        float halfStep = cast(float) this.step * 0.5f;

        for (int i = 0; i <= samples; i++) {
            float t = cast(float) i / cast(float) samples;
            float bx = curveX[i];
            float by = curveY[i];

            int centerGx = cast(int)(bx / cast(float) this.step) * this.step;
            int centerGy = cast(int)(by / cast(float) this.step) * this.step;

            for (int dy = -1; dy <= 1; dy++) {
                for (int dx = -1; dx <= 1; dx++) {
                    int gx = centerGx + dx * this.step;
                    int gy = centerGy + dy * this.step;

                    float cellCenterX = cast(float) gx + halfStep;
                    float cellCenterY = cast(float) gy + halfStep;

                    float minDist = maxReach;
                    int segStart = max(0, i - 3);
                    int segEnd = min(samples - 1, i + 3);

                    for (int s = segStart; s <= segEnd; s++) {
                        float d = pointToSegmentDist(
                            cellCenterX, cellCenterY,
                            curveX[s], curveY[s],
                            curveX[s + 1], curveY[s + 1]
                        );
                        if (d < minDist) {
                            minDist = d;
                        }
                    }

                    if (minDist >= maxReach) {
                        continue;
                    }

                    float coverage = 1.0f - (minDist / maxReach);
                    bool isTip = (i == samples && dx == 0 && dy == 0);

                    long key = (cast(long) gx << 32) ^ (cast(long)(cast(uint) gy));
                    if (auto existing = key in cells) {
                        if (coverage > existing.coverage) {
                            existing.coverage = coverage;
                            existing.t = t;
                            existing.curveIdx = curveIdx;
                            existing.isTip = existing.isTip || isTip;
                        }
                    } else {
                        cells[key] = CellInfo(gx, gy, t, coverage, curveIdx, isTip);
                    }
                }
            }
        }
    }

    private void rebuildCurvesToMouse() {
        this.setChildren();

        float p0x = 50.0f;
        float p0y = 180.0f;

        float p3x = max(p0x, this.mouseX);
        float p3y = max(p0y, this.mouseY);

        float spanX = p3x - p0x;
        float spanY = p3y - p0y;
        float dist = sqrt(spanX * spanX + spanY * spanY);
        float baseArch = dist * 0.48f;

        CellInfo[long] cells;

        int n = max(1, this.curveCount);
        for (int c = 0; c < n; c++) {
            float norm = (n > 1) ? (cast(float) c / cast(float)(n - 1)) : 0.5f;
            float centered = (norm - 0.5f) * 2.0f; // -1.0 .. +1.0
            float spreadOffset = centered * min(140.0f, dist * 0.25f);
            float curveArch = baseArch * (0.8f + 0.35f * norm);

            registerCurve(cells, p0x, p0y, p3x, p3y, curveArch, spreadOffset, c);
        }

        foreach (_, info; cells) {
            int size = info.isTip ? 20 : this.step;
            Color col = curveColor(info.t, info.coverage, info.curveIdx, info.isTip);
            this.addChild(new CurveCell(info.gx, info.gy, size, col, info.isTip ? 8 : 5));
        }
    }

    override void eachEvent(SDL_Event event) {
        switch (event.type) {
            case SDL_EVENT_MOUSE_MOTION:
                this.mouseX = event.motion.x;
                this.mouseY = event.motion.y;
                this.setState(() {
                    this.rebuildCurvesToMouse();
                });
                break;
            default:
                break;
        }
    }
}

void main() {
    Viewport()
        .setTitle("BraceUI")
        .setWindowSize(800, 600)
        .setContent(new ContentView())
        .openWindow();
}
```