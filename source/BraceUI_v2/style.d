import std.math : isNaN;

enum FLEX_DIRECTION { ROW, COLUMN }

public struct Frame {
    float width = float.nan;
    float height = float.nan;
    float minimumHeight = -1;
    float minimumWidth = -1;
    float beginX = 0;
    float beginY = 0;

    @property float endX() const {
        return this.beginX + (this.width.isNaN ? 0 : this.width);
    }

    @property float endY() const {
        return this.beginY + (this.height.isNaN ? 0 : this.height);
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
    ubyte alpha = 255;
}

public struct Spacing {
    float top = 0;
    float bottom = 0;
    float right = 0;
    float left = 0;
}

public struct Style {
    Color backgroundColor;
    Frame frame;
    Transform transform;
    FLEX_DIRECTION flexDirection = FLEX_DIRECTION.ROW;
    Spacing padding;
    Spacing margin;
    int borderRadius;
}
