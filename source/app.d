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

    private Color curveColor(float t, bool isTip = false) {
        t = max(0.0f, min(1.0f, t));
        if (isTip) {
            return Color(255, 225, 60, 250);
        }
        ubyte r = cast(ubyte)(95 + (255 - 95) * t);
        ubyte g = cast(ubyte)(65 + (90 - 65) * t);
        ubyte b = cast(ubyte)(255 + (140 - 255) * t);
        ubyte a = cast(ubyte)(135 + (240 - 135) * t);
        return Color(r, g, b, a);
    }

    private void rebuildCurveToMouse() {
        this.setChildren();

        float p0x = 50.0f;
        float p0y = 180.0f;

        float p3x = max(p0x, this.mouseX);
        float p3y = max(p0y, this.mouseY);

        float spanX = p3x - p0x;
        float spanY = p3y - p0y;

        float arch = max(150.0f, spanX * 0.45f);

        float p1x = p0x + spanX * 0.25f + arch * 0.35f;
        float p1y = p0y - arch;

        float p2x = p0x + spanX * 0.85f;
        float p2y = p0y + spanY + arch * 0.75f;

        float approxDist = sqrt(spanX * spanX + spanY * spanY);
        int count = max(10, cast(int)(approxDist / cast(float) this.step) * 2);

        for (int i = 0; i <= count; i++) {
            float t = cast(float) i / cast(float) count;
            float inv = 1.0f - t;
            float inv2 = inv * inv;
            float t2 = t * t;

            float bx = inv2 * inv * p0x
                     + 3.0f * inv2 * t * p1x
                     + 3.0f * inv * t2 * p2x
                     + t2 * t * p3x;

            float by = inv2 * inv * p0y
                     + 3.0f * inv2 * t * p1y
                     + 3.0f * inv * t2 * p2y
                     + t2 * t * p3y;

            int gx = cast(int)(bx / cast(float) this.step) * this.step;
            int gy = cast(int)(by / cast(float) this.step) * this.step;

            bool isTip = (i == count);
            int size = isTip ? 20 : this.step;

            this.addChild(new CurveCell(gx, gy, size, curveColor(t, isTip), isTip ? 8 : 5));
        }
    }

    override void eachEvent(SDL_Event event) {
        switch (event.type) {
            case SDL_EVENT_MOUSE_MOTION:
                this.mouseX = event.motion.x;
                this.mouseY = event.motion.y;
                this.setState(() {
                    this.rebuildCurveToMouse();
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