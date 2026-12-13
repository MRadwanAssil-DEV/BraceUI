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