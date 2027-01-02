module silicon_ui.style.style;

import silicon_ui.sdl.sdl3_c;

import std.math : PI, abs, cos, floor, isFinite, isNaN, pow, round, sin, exp, sqrt;

import std.conv : to;

public enum CORNER_RADIUS_TYPE { SQUIRCLE, ROUND, CIRCLE, CUT }
public enum TEXT_ALIGN { LEFT, CENTER, RIGHT, JUSTIFY }
public enum POINTER_EVENTS { AUTO, BLOCK, PASS, NONE }
public enum POINTER_PHASE { DOWN, MOVE, UP, CANCEL }

public struct PointerId {
    public bool touch;
    public ulong id;
}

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

public struct CornerRadius {
    public CORNER_RADIUS_TYPE cornerRadiusType = CORNER_RADIUS_TYPE.SQUIRCLE;
    public float topLeft = 0.0f;
    public float topRight = 0.0f;
    public float bottomLeft = 0.0f;
    public float bottomRight = 0.0f;

    static CornerRadius uniform(CORNER_RADIUS_TYPE type, float radius) {
        return CornerRadius(type, radius, radius, radius, radius);
    }
}

public struct BorderSide {
    public float width = 0.0f;
    public Color color;
}

public struct Border {
    public BorderSide top;
    public BorderSide right;
    public BorderSide bottom;
    public BorderSide left;
}

public struct Shadow {
    public Color color = Color(0, 0, 0, 0);
    public float offsetX = 0.0f;
    public float offsetY = 0.0f;
    public float blur = 0.0f;
}

private float sgnf(float v) {
    if (v > 0.0f) return 1.0f;
    if (v < 0.0f) return -1.0f;
    return 0.0f;
}

private struct UnitPoint {
    float x;
    float y;
}

public struct Transform {
    public float rotate = 0.0f;
    public float scaleX = 1.0f;
    public float scaleY = 1.0f;
    public float transformX = 0.0f;
    public float transformY = 0.0f;
    public float opacity = 1.0f;
}

public struct Matrix {
    public float a = 1.0f;
    public float b = 0.0f;
    public float c = 0.0f;
    public float d = 1.0f;
    public float tx = 0.0f;
    public float ty = 0.0f;

    public SDL_FPoint apply(float x, float y) const {
        return SDL_FPoint(a * x + c * y + tx, b * x + d * y + ty);
    }

    public bool unapply(float x, float y, out SDL_FPoint local) const {
        const float det = a * d - b * c;
        if (abs(det) < 0.000001f) return false;
        const float px = x - tx;
        const float py = y - ty;
        local = SDL_FPoint((d * px - c * py) / det, (a * py - b * px) / det);
        return true;
    }

    public Matrix multiply(Matrix o) const {
        return Matrix(
            a * o.a + c * o.b, b * o.a + d * o.b,
            a * o.c + c * o.d, b * o.c + d * o.d,
            a * o.tx + c * o.ty + tx, b * o.tx + d * o.ty + ty);
    }

    public static Matrix around(Transform t, float centerX, float centerY) {
        float radians = t.rotate * cast(float)(PI / 180.0);
        const float cs = cos(radians);
        const float sn = sin(radians);
        Matrix m = Matrix(cs * t.scaleX, sn * t.scaleX, -sn * t.scaleY, cs * t.scaleY);
        m.tx = centerX + t.transformX - (m.a * centerX + m.c * centerY);
        m.ty = centerY + t.transformY - (m.b * centerX + m.d * centerY);
        return m;
    }
}

public enum AXIS { HORIZONTAL, VERTICAL, STACK }

public enum MAIN_ALIGNMENT { START, CENTER, END, SPACE_BETWEEN, SPACE_AROUND, SPACE_EVENLY }

public enum CROSS_ALIGNMENT { START, CENTER, END, STRETCH }

public struct Color {
    public ubyte red = 0;
    public ubyte green = 0;
    public ubyte blue = 0;
    public ubyte alpha = 255;

    public static @safe pure Color fromHex(string hex) {
        string cleaned = hex;
        if (cleaned.length > 0 && cleaned[0] == '#') {
            cleaned = cleaned[1 .. $];
        }

        if (cleaned.length == 6) {
            const ubyte r = cleaned[0 .. 2].to!ubyte(16);
            const ubyte g = cleaned[2 .. 4].to!ubyte(16);
            const ubyte b = cleaned[4 .. 6].to!ubyte(16);
            return Color(r, g, b, 255);
        }

        if (cleaned.length == 8) {
            const ubyte r = cleaned[0 .. 2].to!ubyte(16);
            const ubyte g = cleaned[2 .. 4].to!ubyte(16);
            const ubyte b = cleaned[4 .. 6].to!ubyte(16);
            const ubyte a = cleaned[6 .. 8].to!ubyte(16);
            return Color(r, g, b, a);
        }

        return Color.transparent;
    }

    public @safe pure nothrow Color withAlpha(ubyte newAlpha) const {
        return Color(this.red, this.green, this.blue, newAlpha);
    }

    public static @safe pure nothrow Color lerp(Color a, Color b, float t) {
        if (t < 0.0f) t = 0.0f;
        if (t > 1.0f) t = 1.0f;

        static ubyte channelLerp(ubyte start, ubyte end, float factor) {
            const float value = cast(float) start + (cast(float) end - cast(float) start) * factor;
            return cast(ubyte)(value + 0.5f);
        }

        return Color(
            channelLerp(a.red, b.red, t),
            channelLerp(a.green, b.green, t),
            channelLerp(a.blue, b.blue, t),
            channelLerp(a.alpha, b.alpha, t)
        );
    }

    public static immutable Color transparent = Color(0, 0, 0, 0);
    public static immutable Color white = Color(255, 255, 255, 255);
    public static immutable Color black = Color(0, 0, 0, 255);

    public static immutable Color surfaceLight = Color(250, 250, 252, 255);
    public static immutable Color surfaceDark = Color(18, 18, 22, 255);
    public static immutable Color cardLight = Color(255, 255, 255, 255);
    public static immutable Color cardDark = Color(30, 30, 36, 255);
    public static immutable Color elevatedDark = Color(42, 42, 50, 255);

    public static immutable Color borderLight = Color(218, 222, 228, 255);
    public static immutable Color borderDark = Color(56, 58, 68, 255);
    public static immutable Color divider = Color(128, 128, 128, 64);

    public static immutable Color textPrimaryLight = Color(24, 24, 28, 255);
    public static immutable Color textSecondaryLight = Color(100, 106, 115, 255);
    public static immutable Color textPrimaryDark = Color(242, 244, 248, 255);
    public static immutable Color textSecondaryDark = Color(156, 163, 175, 255);
    public static immutable Color disabled = Color(156, 163, 175, 128);

    public static immutable Color gray50 = Color(249, 250, 251, 255);
    public static immutable Color gray100 = Color(243, 244, 246, 255);
    public static immutable Color gray200 = Color(229, 231, 235, 255);
    public static immutable Color gray300 = Color(209, 213, 219, 255);
    public static immutable Color gray400 = Color(156, 163, 175, 255);
    public static immutable Color gray500 = Color(107, 114, 128, 255);
    public static immutable Color gray600 = Color(75, 85, 99, 255);
    public static immutable Color gray700 = Color(55, 65, 81, 255);
    public static immutable Color gray800 = Color(31, 41, 55, 255);
    public static immutable Color gray900 = Color(17, 24, 39, 255);

    public static immutable Color primary = Color(59, 130, 246, 255);
    public static immutable Color primaryHover = Color(37, 99, 235, 255);
    public static immutable Color primaryActive = Color(29, 78, 216, 255);

    public static immutable Color secondary = Color(107, 114, 128, 255);
    public static immutable Color secondaryHover = Color(75, 85, 99, 255);

    public static immutable Color accent = Color(139, 92, 246, 255);
    public static immutable Color accentHover = Color(124, 58, 237, 255);

    public static immutable Color success = Color(34, 197, 94, 255);
    public static immutable Color successBg = Color(220, 252, 231, 255);

    public static immutable Color warning = Color(245, 158, 11, 255);
    public static immutable Color warningBg = Color(254, 243, 199, 255);

    public static immutable Color danger = Color(239, 68, 68, 255);
    public static immutable Color dangerBg = Color(254, 226, 226, 255);

    public static immutable Color info = Color(14, 165, 233, 255);
    public static immutable Color infoBg = Color(224, 242, 254, 255);

    public static immutable Color redColor = Color(239, 68, 68, 255);
    public static immutable Color greenColor = Color(34, 197, 94, 255);
    public static immutable Color blueColor = Color(59, 130, 246, 255);
    public static immutable Color yellow = Color(250, 204, 21, 255);
    public static immutable Color orange = Color(249, 115, 22, 255);
    public static immutable Color purple = Color(168, 85, 247, 255);
    public static immutable Color pink = Color(236, 72, 153, 255);
    public static immutable Color teal = Color(20, 184, 166, 255);
    public static immutable Color cyan = Color(6, 182, 212, 255);
    public static immutable Color indigo = Color(99, 102, 241, 255);
    public static immutable Color amber = Color(245, 158, 11, 255);
    public static immutable Color lime = Color(132, 204, 22, 255);
    public static immutable Color rose = Color(244, 63, 94, 255);
    public static immutable Color slate = Color(100, 116, 139, 255);
    public static immutable Color zinc = Color(113, 113, 122, 255);
    public static immutable Color neutral = Color(115, 115, 115, 255);
    public static immutable Color stone = Color(120, 113, 108, 255);
}

public struct BoxConstraints {
    public float minWidth = 0.0f;
    public float minHeight = 0.0f;
    public float maxWidth = float.infinity;
    public float maxHeight = float.infinity;

    public bool opEquals(const BoxConstraints rhs) const @safe @nogc pure nothrow {
        return minWidth == rhs.minWidth
            && minHeight == rhs.minHeight
            && maxWidth == rhs.maxWidth
            && maxHeight == rhs.maxHeight;
    }
}

public struct Spacing {
    public float top = 0.0f;
    public float right = 0.0f;
    public float bottom = 0.0f;
    public float left = 0.0f;

    public this(float all) @safe @nogc pure nothrow {
        top = right = bottom = left = all;
    }

    public this(float vertical, float horizontal) @safe @nogc pure nothrow {
        top = bottom = vertical;
        left = right = horizontal;
    }

    public this(float top, float right, float bottom, float left) @safe @nogc pure nothrow {
        this.top = top;
        this.right = right;
        this.bottom = bottom;
        this.left = left;
    }
}

public struct Frame {
    public float beginX = 0.0f;
    public float beginY = 0.0f;
    public float width = 0.0f;
    public float height = 0.0f;
}

public struct Crop {
    public float fromBeginX = 0.0f;
    public float fromBeginY = 0.0f;
    public float fromEndX = float.infinity;
    public float fromEndY = float.infinity;
}

public struct LayoutStyle {
    public float minWidth = 0.0f;
    public float minHeight = 0.0f;
    public float maxWidth = float.infinity;
    public float maxHeight = float.infinity;
    public float width = float.nan;
    public float height = float.nan;

    public float percentWidth = float.nan;
    public float percentHeight = float.nan;

    public float verticalGap = 0.0f;
    public float horizontalGap = 0.0f;

    public Spacing margin;
    public Spacing padding;

    public bool verticalStretch = false;
    public bool horizontalStretch = false;

    public AXIS direction = AXIS.VERTICAL;
    public MAIN_ALIGNMENT mainAlignment = MAIN_ALIGNMENT.START;
    public CROSS_ALIGNMENT crossAlignment = CROSS_ALIGNMENT.START;

    public bool wrap = false;
    public bool reverse = false;

    public float top = 0.0f;
    public float left = 0.0f;
}

public struct BoxStyle {
    public Frame frame;
    public Crop crop;
    public Color backgroundColor = Color.transparent;
    public CornerRadius cornerRadius;
    public Border border;
    public TEXT_ALIGN textAlign = TEXT_ALIGN.LEFT;
    public Spacing padding;
    public Transform transform;
    public Shadow shadow;
}
