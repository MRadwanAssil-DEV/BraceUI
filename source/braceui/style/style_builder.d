module braceui.style.style_builder;

import std.math : isNaN;

import braceui.style.style;

public abstract class StyleBuilder {
    public Style style;
    
    //--backgroundColor--//
    public @property Color backgroundColor() const {
        return this.style.backgroundColor;
    }

    public @property This backgroundColor(this This)(Color color) {
        this.style.backgroundColor = color;
        return cast(This) this;
    }
    //--backgroundColor--//

    //--frame--//
    public @property Frame frame() const {
        return this.style.frame;
    }

    public @property This frame(this This)(Frame frame) {
        this.style.frame = frame;
        return cast(This) this;
    }

    public @property This size(this This)(float width, float height) {
        this.style.frame.width = width;
        this.style.frame.height = height;
        return cast(This) this;
    }

    public @property float width() const {
        return this.style.frame.width;
    }

    public @property float height() const {
        return this.style.frame.height;
    }

    public @property This width(this This)(float width) {
        this.style.frame.width = width;
        return cast(This) this;
    }

    public @property This height(this This)(float height) {
        this.style.frame.height = height;
        return cast(This) this;
    }
    //--frame--//

    //--cornerRadius--//
    public @property CornerRadius cornerRadius() {
        return this.style.cornerRadius;
    }

    public @property float cornerRadiusValue() {
        return this.style.cornerRadius.all;
    }

    public @property CORNER_RADIUS_TYPE cornerRadiusType() {
        return this.style.cornerRadius.cornerRadiusType;
    }

    public @property This cornerRadius(this This)(CornerRadius cornerRadius) {
        this.style.cornerRadius = cornerRadius;
        return cast(This) this;
    }

    public @property This cornerRadius(this This)(float radius) {
        this.style.cornerRadius.all = radius;
        return cast(This) this;
    }

    public @property This cornerRadius(this This)(CORNER_RADIUS_TYPE type) {
        this.style.cornerRadius.cornerRadiusType = type;
        return cast(This) this;
    }
    //--cornerRadius--//

    //--gap--//
    public @property float gap() const {
        return this.style.gap;
    }

    public @property This gap(this This)(float gap) {
        this.style.gap = gap;
        return cast(This) this;
    }
    //--gap--//

    //--padding--//
    public @property Spacing padding() const {
        return this.style.padding;
    }

    public @property float paddingValue() const {
        return this.style.padding.all;
    }

    public @property This padding(this This)(Spacing padding) {
        this.style.padding = padding;
        return cast(This) this;
    }

    public @property This padding(this This)(float size) {
        this.style.padding.all = size;
        return cast(This) this;
    }
    //--padding--//

    //--margin--//
    public @property Spacing margin() const {
        return this.style.margin;
    }

    public @property float marginValue() const {
        return this.style.margin.all;
    }

    public @property This margin(this This)(Spacing margin) {
        this.style.margin = margin;
        return cast(This) this;
    }

    public @property This margin(this This)(float size) {
        this.style.margin.all = size;
        return cast(This) this;
    }
    //--margin--//

    //--flexDirection--//
    public @property FLEX_DIRECTION flexDirection() {
        return this.style.flexDirection;
    }

    public @property This flexDirection(this This)(FLEX_DIRECTION direction) {
        this.style.flexDirection = direction;
        return cast(This) this;
    }
    //--flexDirection--//
}