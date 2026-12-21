module braceui.style.style;

public import braceui.style.color;
public import braceui.style.frame;
public import braceui.style.spacing;
public import braceui.style.flex_direction;
public import braceui.style.box_constraints;

public struct Style {
    public Frame frame;
    public Spacing margin;
    public Spacing padding;
    public Color backgroundColor;
    FLEX_DIRECTION flexDirection = FLEX_DIRECTION.COLUMN;
}