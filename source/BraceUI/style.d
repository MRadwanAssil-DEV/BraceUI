enum FLEX_DIRECTION {
    ROW,
    COLUMN,
    ROW_REVERSE,
    COLUMN_REVERSE
}

enum ALIGN_ITEMS {
    STRETCH,
    FLEX_START,
    CENTER,
    FLEX_END,
    BASELINE
}

enum JUSTIFY_CONTENT {
    FLEX_START,
    CENTER,
    FLEX_END,
    SPACE_BETWEEN,
    SPACE_AROUND,
    SPACE_EVENLY
}

enum POSITION_TYPE {
    RELATIVE,
    ABSOLUTE
}

struct Color {
    ubyte r = 255;
    ubyte g = 255;
    ubyte b = 255;
    ubyte a = 0;
}

struct Edges {
    float top = 0;
    float right = 0;
    float bottom = 0;
    float left = 0;
}

struct Gap {
    float row = 0;
    float column = 0;
}

struct Frame {
    float startX = 0;
    float startY = 0;
    float width = 0;
    float height = 0;
    float minWidth = 0;
    float minHeight = 0;
    float maxWidth = -1;   // -1 = sinirsiz / tanimsiz
    float maxHeight = -1;  // -1 = sinirsiz / tanimsiz

    // Kullanicinin acikca belirttigi boyut (layout ciktisi bunu ezmez)
    float specWidth = -1;
    float specHeight = -1;

    // Mutlak konumlandirma icin kullanicinin verdigi ofset
    float offsetX = 0;
    float offsetY = 0;
}

struct Style {
    Color backgroundColor;
    Color borderColor;
    float borderWidth = 0;
    float borderRadius = 0;

    Frame frame;
    Edges margin;
    Edges padding;
    Gap gap;

    POSITION_TYPE position = POSITION_TYPE.RELATIVE;
    FLEX_DIRECTION flexDirection = FLEX_DIRECTION.ROW;
    ALIGN_ITEMS alignItems = ALIGN_ITEMS.STRETCH;
    JUSTIFY_CONTENT justifyContent = JUSTIFY_CONTENT.FLEX_START;
    float flexGrow = 0;
    float flexShrink = 1;
}