module braceui.style.style;

public import braceui.style.color;
public import braceui.style.frame;
public import braceui.style.spacing;
public import braceui.style.box_frame;
public import braceui.style.corner_radius;
public import braceui.style.flex_direction;
public import braceui.style.box_constraints;

public struct Style {
    public Frame frame;
    public BoxFrame boxFrame;
    
    public Spacing margin;
    public Spacing padding;

    public Color backgroundColor;
    
    public CornerRadius cornerRadius;

    public float gap;
    
    FLEX_DIRECTION flexDirection = FLEX_DIRECTION.COLUMN;
}