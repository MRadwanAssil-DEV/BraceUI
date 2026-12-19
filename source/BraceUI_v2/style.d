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
    float minimumHeight = -1;
    float minimumWidth = -1;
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
}

public struct Color {
    ubyte red = 255;
    ubyte green = 255;
    ubyte blue = 255;
    ubyte alpha = 0;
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