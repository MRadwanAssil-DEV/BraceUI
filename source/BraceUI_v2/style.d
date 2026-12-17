import std.math : isNaN;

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

public struct Color {
    ubyte red, green, blue, alpha = 255;
}

public struct Style {
    Color backgroundColor;
    Frame frame;
}