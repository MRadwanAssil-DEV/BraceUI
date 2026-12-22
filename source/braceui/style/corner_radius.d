module braceui.style.corner_radius;

public enum CORNER_RADIUS_TYPE {
    ROUND,
    SQUIRCLE,
    CIRCLE,
    CUT,
}

public struct CornerRadius {
    public float all = 240.0f;
    public CORNER_RADIUS_TYPE cornerRadiusType = CORNER_RADIUS_TYPE.SQUIRCLE;
}