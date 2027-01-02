module silicon_ui.style.style_builder;

import silicon_ui.style.style;

import silicon_ui.sdl.sdl3_c;

private mixin template BorderFluent(string target, string member) {
    mixin("public @property Border border() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ "; }");
    mixin("public @property This border(this This)(Border value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = value; return cast(This) this; }");
    mixin("public @property This border(this This)(BorderSide all) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = Border(all, all, all, all); return cast(This) this; }");
    mixin("public @property This border(this This)(float width, Color color) @safe @nogc pure nothrow { auto s = BorderSide(width, color); this." ~ target ~ "." ~ member ~ " = Border(s, s, s, s); return cast(This) this; }");
    mixin("public @property This borderTop(this This)(BorderSide side) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".top = side; return cast(This) this; }");
    mixin("public @property This borderRight(this This)(BorderSide side) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".right = side; return cast(This) this; }");
    mixin("public @property This borderBottom(this This)(BorderSide side) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".bottom = side; return cast(This) this; }");
    mixin("public @property This borderLeft(this This)(BorderSide side) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".left = side; return cast(This) this; }");
}

private mixin template FluentProp(string target, string member, string propName, T) {
    mixin("public @property T " ~ propName ~ "() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ "; }");
    mixin("public @property This " ~ propName ~ "(this This)(T value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = value; return cast(This) this; }");
}

private mixin template SpacingFluent(string target, string member, string prefix) {
    mixin("public @property Spacing " ~ prefix ~ "() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ "; }");
    mixin("public @property This " ~ prefix ~ "(this This)(Spacing value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = value; return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "(this This)(float all) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = Spacing(all); return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "(this This)(float vertical, float horizontal) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = Spacing(vertical, horizontal); return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "(this This)(float top, float right, float bottom, float left) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = Spacing(top, right, bottom, left); return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "Top(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".top = value; return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "Right(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".right = value; return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "Bottom(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".bottom = value; return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "Left(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".left = value; return cast(This) this; }");
    mixin("public @property float " ~ prefix ~ "Vertical() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ ".top; }");
    mixin("public @property This " ~ prefix ~ "Vertical(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".top = this." ~ target ~ "." ~ member ~ ".bottom = value; return cast(This) this; }");
    mixin("public @property float " ~ prefix ~ "Horizontal() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ ".left; }");
    mixin("public @property This " ~ prefix ~ "Horizontal(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".left = this." ~ target ~ "." ~ member ~ ".right = value; return cast(This) this; }");
}

public abstract class StyleBuilder {
    public LayoutStyle layoutStyle;
    public BoxStyle boxStyle;

    public This build(this This)() @safe @nogc pure nothrow {
        return cast(This) this;
    }

    mixin FluentProp!("layoutStyle", "width", "width", float);
    mixin FluentProp!("layoutStyle", "height", "height", float);
    mixin FluentProp!("layoutStyle", "minWidth", "minWidth", float);
    mixin FluentProp!("layoutStyle", "minHeight", "minHeight", float);
    mixin FluentProp!("layoutStyle", "maxWidth", "maxWidth", float);
    mixin FluentProp!("layoutStyle", "maxHeight", "maxHeight", float);

    public This size(this This)(float w, float h) @safe @nogc pure nothrow {
        layoutStyle.width = w;
        layoutStyle.height = h;
        return cast(This) this;
    }

    mixin FluentProp!("layoutStyle", "percentWidth", "percentWidth", float);
    mixin FluentProp!("layoutStyle", "percentHeight", "percentHeight", float);

    public This percentSize(this This)(float w, float h) @safe @nogc pure nothrow {
        layoutStyle.percentWidth = w;
        layoutStyle.percentHeight = h;
        return cast(This) this;
    }

    public This minSize(this This)(float w, float h) @safe @nogc pure nothrow {
        layoutStyle.minWidth = w;
        layoutStyle.minHeight = h;
        return cast(This) this;
    }

    public This maxSize(this This)(float w, float h) @safe @nogc pure nothrow {
        layoutStyle.maxWidth = w;
        layoutStyle.maxHeight = h;
        return cast(This) this;
    }

    mixin SpacingFluent!("layoutStyle", "margin", "margin");
    mixin SpacingFluent!("layoutStyle", "padding", "padding");
    mixin SpacingFluent!("boxStyle", "padding", "boxPadding");

    mixin FluentProp!("layoutStyle", "verticalGap", "verticalGap", float);
    mixin FluentProp!("layoutStyle", "horizontalGap", "horizontalGap", float);
    mixin FluentProp!("layoutStyle", "direction", "direction", AXIS);

    public This vertical(this This)() @safe @nogc pure nothrow {
        layoutStyle.direction = AXIS.VERTICAL;
        return cast(This) this;
    }

    public This horizontal(this This)() @safe @nogc pure nothrow {
        layoutStyle.direction = AXIS.HORIZONTAL;
        return cast(This) this;
    }

    public This stack(this This)() @safe @nogc pure nothrow {
        layoutStyle.direction = AXIS.STACK;
        return cast(This) this;
    }

    public @property Shadow shadow() const @safe @nogc pure nothrow {
        return boxStyle.shadow;
    }

    public @property This shadow(this This)(Shadow value) @safe @nogc pure nothrow {
        boxStyle.shadow = value;
        return cast(This) this;
    }

    public This shadow(this This)(Color color, float offsetX, float offsetY, float blur = 0.0f) @safe @nogc pure nothrow {
        boxStyle.shadow = Shadow(color, offsetX, offsetY, blur);
        return cast(This) this;
    }

    mixin FluentProp!("boxStyle", "shadow.color", "shadowColor", Color);
    mixin FluentProp!("boxStyle", "shadow.blur", "shadowBlur", float);
    mixin FluentProp!("boxStyle", "shadow.offsetX", "shadowOffsetX", float);
    mixin FluentProp!("boxStyle", "shadow.offsetY", "shadowOffsetY", float);

    public @property SDL_FPoint shadowOffset() const @safe @nogc pure nothrow {
        return SDL_FPoint(boxStyle.shadow.offsetX, boxStyle.shadow.offsetY);
    }

    public This shadowOffset(this This)(float x, float y) @safe @nogc pure nothrow {
        boxStyle.shadow.offsetX = x;
        boxStyle.shadow.offsetY = y;
        return cast(This) this;
    }

    public @property float opacity() const @safe @nogc pure nothrow {
        return boxStyle.transform.opacity;
    }

    public @property This opacity(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.transform.opacity = value;
        return cast(This) this;
    }

    mixin FluentProp!("layoutStyle", "mainAlignment", "mainAlignment", MAIN_ALIGNMENT);
    mixin FluentProp!("layoutStyle", "crossAlignment", "crossAlignment", CROSS_ALIGNMENT);

    public This start(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.START; return cast(This) this; }
    public This end(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.END; return cast(This) this; }
    public This spaceBetween(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.SPACE_BETWEEN; return cast(This) this; }
    public This spaceAround(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.SPACE_AROUND; return cast(This) this; }
    public This spaceEvenly(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.SPACE_EVENLY; return cast(This) this; }

    public This mainCenter(this This)() @safe @nogc pure nothrow {
        layoutStyle.mainAlignment = MAIN_ALIGNMENT.CENTER;
        return cast(This) this;
    }

    public This centerBoth(this This)() @safe @nogc pure nothrow {
        layoutStyle.mainAlignment = MAIN_ALIGNMENT.CENTER;
        layoutStyle.crossAlignment = CROSS_ALIGNMENT.CENTER;
        return cast(This) this;
    }

    public This crossStart(this This)() @safe @nogc pure nothrow { layoutStyle.crossAlignment = CROSS_ALIGNMENT.START; return cast(This) this; }
    public This crossCenter(this This)() @safe @nogc pure nothrow { layoutStyle.crossAlignment = CROSS_ALIGNMENT.CENTER; return cast(This) this; }
    public This crossEnd(this This)() @safe @nogc pure nothrow { layoutStyle.crossAlignment = CROSS_ALIGNMENT.END; return cast(This) this; }
    public This crossStretch(this This)() @safe @nogc pure nothrow { layoutStyle.crossAlignment = CROSS_ALIGNMENT.STRETCH; return cast(This) this; }

    mixin FluentProp!("layoutStyle", "horizontalStretch", "horizontalStretch", bool);
    mixin FluentProp!("layoutStyle", "verticalStretch", "verticalStretch", bool);

    public This stretch(this This)() @safe @nogc pure nothrow {
        layoutStyle.horizontalStretch = true;
        layoutStyle.verticalStretch = true;
        layoutStyle.crossAlignment = CROSS_ALIGNMENT.STRETCH;
        return cast(This) this;
    }

    public This noStretch(this This)() @safe @nogc pure nothrow {
        layoutStyle.horizontalStretch = false;
        layoutStyle.verticalStretch = false;
        layoutStyle.crossAlignment = CROSS_ALIGNMENT.START;
        return cast(This) this;
    }

    mixin FluentProp!("layoutStyle", "wrap", "wrap", bool);
    mixin FluentProp!("layoutStyle", "reverse", "reverse", bool);

    mixin FluentProp!("layoutStyle", "top", "top", float);
    mixin FluentProp!("layoutStyle", "left", "left", float);

    mixin FluentProp!("boxStyle", "frame", "boxFrame", Frame);
    mixin FluentProp!("boxStyle", "crop", "crop", Crop);
    mixin FluentProp!("boxStyle", "backgroundColor", "backgroundColor", Color);
    mixin BorderFluent!("boxStyle", "border");
    mixin FluentProp!("boxStyle", "textAlign", "textAlign", TEXT_ALIGN);

    public @property CornerRadius cornerRadius() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius;
    }

    public @property This cornerRadius(this This)(CornerRadius value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius = value;
        return cast(This) this;
    }

    public @property This cornerRadius(this This)(float radius) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topLeft = radius;
        boxStyle.cornerRadius.topRight = radius;
        boxStyle.cornerRadius.bottomLeft = radius;
        boxStyle.cornerRadius.bottomRight = radius;
        return cast(This) this;
    }

    public This cornerRadius(this This)(float topLeft, float topRight, float bottomLeft, float bottomRight) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topLeft = topLeft;
        boxStyle.cornerRadius.topRight = topRight;
        boxStyle.cornerRadius.bottomLeft = bottomLeft;
        boxStyle.cornerRadius.bottomRight = bottomRight;
        return cast(This) this;
    }

    mixin FluentProp!("boxStyle", "cornerRadius.cornerRadiusType", "cornerRadiusType", CORNER_RADIUS_TYPE);
    mixin FluentProp!("boxStyle", "cornerRadius.topLeft", "cornerRadiusTopLeft", float);
    mixin FluentProp!("boxStyle", "cornerRadius.topRight", "cornerRadiusTopRight", float);
    mixin FluentProp!("boxStyle", "cornerRadius.bottomLeft", "cornerRadiusBottomLeft", float);
    mixin FluentProp!("boxStyle", "cornerRadius.bottomRight", "cornerRadiusBottomRight", float);

    public @property float cornerRadiusTop() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius.topLeft;
    }

    public @property This cornerRadiusTop(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topLeft = boxStyle.cornerRadius.topRight = value;
        return cast(This) this;
    }

    public @property float cornerRadiusBottom() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius.bottomLeft;
    }

    public @property This cornerRadiusBottom(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.bottomLeft = boxStyle.cornerRadius.bottomRight = value;
        return cast(This) this;
    }

    public @property float cornerRadiusLeft() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius.topLeft;
    }

    public @property This cornerRadiusLeft(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topLeft = boxStyle.cornerRadius.bottomLeft = value;
        return cast(This) this;
    }

    public @property float cornerRadiusRight() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius.topRight;
    }

    public @property This cornerRadiusRight(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topRight = boxStyle.cornerRadius.bottomRight = value;
        return cast(This) this;
    }

    public @property float borderWidth() const @safe @nogc pure nothrow {
        return boxStyle.border.top.width;
    }

    public @property This borderWidth(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.border.top.width = value;
        boxStyle.border.right.width = value;
        boxStyle.border.bottom.width = value;
        boxStyle.border.left.width = value;
        return cast(This) this;
    }

    public @property Color borderColor() const @safe @nogc pure nothrow {
        return boxStyle.border.top.color;
    }

    public @property This borderColor(this This)(Color value) @safe @nogc pure nothrow {
        boxStyle.border.top.color = value;
        boxStyle.border.right.color = value;
        boxStyle.border.bottom.color = value;
        boxStyle.border.left.color = value;
        return cast(This) this;
    }

    public @property float scale() const @safe @nogc pure nothrow {
        return boxStyle.transform.scaleX;
    }

    public @property This scale(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.transform.scaleX = boxStyle.transform.scaleY = value;
        return cast(This) this;
    }

    public This scale(this This)(float x, float y) @safe @nogc pure nothrow {
        boxStyle.transform.scaleX = x;
        boxStyle.transform.scaleY = y;
        return cast(This) this;
    }

    mixin FluentProp!("boxStyle", "transform.scaleX", "scaleX", float);
    mixin FluentProp!("boxStyle", "transform.scaleY", "scaleY", float);
    mixin FluentProp!("boxStyle", "transform.transformX", "transformX", float);
    mixin FluentProp!("boxStyle", "transform.transformY", "transformY", float);
    mixin FluentProp!("boxStyle", "transform.rotate", "rotate", float);

    public @property Transform transform() const @safe @nogc pure nothrow {
        return boxStyle.transform;
    }

    public @property This transform(this This)(Transform value) @safe @nogc pure nothrow {
        boxStyle.transform = value;
        return cast(This) this;
    }

    public This transform(this This)(float x, float y) @safe @nogc pure nothrow {
        boxStyle.transform.transformX = x;
        boxStyle.transform.transformY = y;
        return cast(This) this;
    }

    mixin FluentProp!("boxStyle", "frame.beginX", "boxBeginX", float);
    mixin FluentProp!("boxStyle", "frame.beginY", "boxBeginY", float);
    mixin FluentProp!("boxStyle", "frame.width", "boxWidth", float);
    mixin FluentProp!("boxStyle", "frame.height", "boxHeight", float);

    public This boxPosition(this This)(float beginX, float beginY) @safe @nogc pure nothrow {
        boxStyle.frame.beginX = beginX;
        boxStyle.frame.beginY = beginY;
        return cast(This) this;
    }

    public This boxSize(this This)(float w, float h) @safe @nogc pure nothrow {
        boxStyle.frame.width = w;
        boxStyle.frame.height = h;
        return cast(This) this;
    }
}