import std.algorithm.comparison : clamp;

enum FLEX_DIRECTION {
    ROW,
    COLUMN
}

enum FLEX_WRAP {
    NO_WRAP,
    WRAP,
    WRAP_REVERSE
}

enum JUSTIFY_CONTENT {
    FLEX_START,
    FLEX_END,
    CENTER,
    SPACE_BETWEEN,
    SPACE_AROUND,
    SPACE_EVENLY
}

enum ALIGN_ITEMS {
    STRETCH,
    FLEX_START,
    FLEX_END,
    CENTER,
    BASELINE
}

enum ALIGN_CONTENT {
    FLEX_START,
    FLEX_END,
    CENTER,
    STRETCH,
    SPACE_BETWEEN,
    SPACE_AROUND
}

enum ALIGN_SELF {
    AUTO,
    STRETCH,
    FLEX_START,
    FLEX_END,
    CENTER,
    BASELINE
}

public struct Frame {
    float width = float.nan;
    float height = float.nan;
    float widthPercent = float.nan;
    float heightPercent = float.nan;
    float minimumHeight = -1;
    float minimumWidth = -1;

    bool hasWidthPercent() const nothrow @nogc {
        return widthPercent == widthPercent;
    }

    bool hasHeightPercent() const nothrow @nogc {
        return heightPercent == heightPercent;
    }

    float resolveWidth(float parentWidth) const nothrow @nogc {
        if (hasWidthPercent()) {
            return (parentWidth * widthPercent) / 100.0f;
        }
        return width;
    }

    float resolveHeight(float parentHeight) const nothrow @nogc {
        if (hasHeightPercent()) {
            return (parentHeight * heightPercent) / 100.0f;
        }
        return height;
    }
}

public struct LayoutFrame {
    float beginX = 0;
    float beginY = 0;
    float width = 0;
    float height = 0;

    @property float endX() const {
        return this.beginX + this.width;
    }

    @property float endY() const {
        return this.beginY + this.height;
    }
}

public struct Transform {
    float transformX = 0;
    float transformY = 0;
    float scaleX = 1.0f;
    float scaleY = 1.0f;
}

public struct Color {
    ubyte red = 255;
    ubyte green = 255;
    ubyte blue = 255;
    ubyte alpha = 0;
    
    static Color lerp(Color fromColor, Color toColor, double t) pure nothrow @nogc {
        immutable double factor = clamp(t, 0.0, 1.0);

        immutable double r = fromColor.red   + (cast(double) toColor.red   - cast(double) fromColor.red)   * factor;
        immutable double g = fromColor.green + (cast(double) toColor.green - cast(double) fromColor.green) * factor;
        immutable double b = fromColor.blue  + (cast(double) toColor.blue  - cast(double) fromColor.blue)  * factor;
        immutable double a = fromColor.alpha + (cast(double) toColor.alpha - cast(double) fromColor.alpha) * factor;

        return Color(
            cast(ubyte) clamp(r + 0.5, 0.0, 255.0),
            cast(ubyte) clamp(g + 0.5, 0.0, 255.0),
            cast(ubyte) clamp(b + 0.5, 0.0, 255.0),
            cast(ubyte) clamp(a + 0.5, 0.0, 255.0)
        );
    }
}

public struct Spacing {
    float top = 0;
    float bottom = 0;
    float right = 0;
    float left = 0;
}

public struct Gap {
    float row = 0;
    float column = 0;
}

public struct Flex {
    float grow = 0.0f;
    float shrink = 1.0f;
    float basis = float.nan;
    FLEX_WRAP wrap = FLEX_WRAP.NO_WRAP;
}

public struct Style {
    Color backgroundColor;
    Frame frame;
    Transform transform;
    Flex flex;
    FLEX_DIRECTION flexDirection = FLEX_DIRECTION.COLUMN;
    JUSTIFY_CONTENT justifyContent = JUSTIFY_CONTENT.FLEX_START;
    ALIGN_ITEMS alignItems = ALIGN_ITEMS.STRETCH;
    ALIGN_CONTENT alignContent = ALIGN_CONTENT.FLEX_START;
    ALIGN_SELF alignSelf = ALIGN_SELF.AUTO;
    Spacing padding;
    Spacing margin;
    Gap gap;
    int borderRadius;
}