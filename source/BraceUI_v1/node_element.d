import style;
import view;

private bool isDirty = true;

struct UnMountedChild {
    View view;
    size_t index;
}

abstract class NodeElement {
    public Style style;
    public View[] children = [];
    public UnMountedChild[] unMountedChildren = [];

    bool isMounted = true;

    abstract View mySelf();

    View mount() {
        this.isMounted = true;
        this.markDirty();
        return this.mySelf();
    }

    View unMount() {
        this.isMounted = false;
        this.markDirty();
        return this.mySelf();
    }


    public View setChildren(View[] children...) {
        this.children = children.dup;
        this.markDirty();
        return this.mySelf();
    }

    public View setChildren(View[] children) {
        this.children = children;
        this.markDirty();
        return this.mySelf();
    }

    public View addChild(View child) {
        this.children ~= child;
        this.markDirty();
        return this.mySelf();
    }

    public void markDirty() {
        isDirty = true;
    }

    public void clearDirt() {
        isDirty = false;
    }

    public bool isLayoutDirty() {
        return isDirty;
    }

    // --- Frame: Position (startX, startY) ---

    public View setPosition(float startX, float startY) {
        this.style.frame.offsetX = startX;
        this.style.frame.offsetY = startY;
        this.style.frame.startX = startX;
        this.style.frame.startY = startY;
        this.markDirty();
        return this.mySelf();
    }

    public View setStartX(float startX) {
        this.style.frame.offsetX = startX;
        this.style.frame.startX = startX;
        this.markDirty();
        return this.mySelf();
    }

    public View setStartY(float startY) {
        this.style.frame.offsetY = startY;
        this.style.frame.startY = startY;
        this.markDirty();
        return this.mySelf();
    }

    public View setSize(float width, float height) {
        this.style.frame.specWidth = width;
        this.style.frame.specHeight = height;
        this.style.frame.width = width;
        this.style.frame.height = height;
        this.markDirty();
        return this.mySelf();
    }

    public View setWidth(float width) {
        this.style.frame.specWidth = width;
        this.style.frame.width = width;
        this.markDirty();
        return this.mySelf();
    }

    public View setHeight(float height) {
        this.style.frame.specHeight = height;
        this.style.frame.height = height;
        this.markDirty();
        return this.mySelf();
    }
    
    // --- Frame: Min / Max Constraints ---

    public View setMinSize(float minWidth, float minHeight) {
        this.style.frame.minWidth = minWidth;
        this.style.frame.minHeight = minHeight;
        this.markDirty();
        return this.mySelf();
    }

    public View setMinWidth(float minWidth) {
        this.style.frame.minWidth = minWidth;
        this.markDirty();
        return this.mySelf();
    }

    public View setMinHeight(float minHeight) {
        this.style.frame.minHeight = minHeight;
        this.markDirty();
        return this.mySelf();
    }

    public View setMaxSize(float maxWidth, float maxHeight) {
        this.style.frame.maxWidth = maxWidth;
        this.style.frame.maxHeight = maxHeight;
        this.markDirty();
        return this.mySelf();
    }

    public View setMaxWidth(float maxWidth) {
        this.style.frame.maxWidth = maxWidth;
        this.markDirty();
        return this.mySelf();
    }

    public View setMaxHeight(float maxHeight) {
        this.style.frame.maxHeight = maxHeight;
        this.markDirty();
        return this.mySelf();
    }

    // --- Margin (Edges) ---

    public View setMargin(float all) {
        this.style.margin.top = all;
        this.style.margin.right = all;
        this.style.margin.bottom = all;
        this.style.margin.left = all;
        this.markDirty();
        return this.mySelf();
    }

    public View setMargin(float vertical, float horizontal) {
        this.style.margin.top = vertical;
        this.style.margin.bottom = vertical;
        this.style.margin.left = horizontal;
        this.style.margin.right = horizontal;
        this.markDirty();
        return this.mySelf();
    }

    public View setMargin(float top, float right, float bottom, float left) {
        this.style.margin.top = top;
        this.style.margin.right = right;
        this.style.margin.bottom = bottom;
        this.style.margin.left = left;
        this.markDirty();
        return this.mySelf();
    }

    public View setMargin(Edges margin) {
        this.style.margin = margin;
        this.markDirty();
        return this.mySelf();
    }

    public View setMarginHorizontal(float horizontal) {
        this.style.margin.left = horizontal;
        this.style.margin.right = horizontal;
        this.markDirty();
        return this.mySelf();
    }

    public View setMarginVertical(float vertical) {
        this.style.margin.top = vertical;
        this.style.margin.bottom = vertical;
        this.markDirty();
        return this.mySelf();
    }

    public View setMarginTop(float top) {
        this.style.margin.top = top;
        this.markDirty();
        return this.mySelf();
    }

    public View setMarginRight(float right) {
        this.style.margin.right = right;
        this.markDirty();
        return this.mySelf();
    }

    public View setMarginBottom(float bottom) {
        this.style.margin.bottom = bottom;
        this.markDirty();
        return this.mySelf();
    }

    public View setMarginLeft(float left) {
        this.style.margin.left = left;
        this.markDirty();
        return this.mySelf();
    }

    // --- Padding (Edges) ---

    public View setPadding(float all) {
        this.style.padding.top = all;
        this.style.padding.right = all;
        this.style.padding.bottom = all;
        this.style.padding.left = all;
        this.markDirty();
        return this.mySelf();
    }

    public View setPadding(float vertical, float horizontal) {
        this.style.padding.top = vertical;
        this.style.padding.bottom = vertical;
        this.style.padding.left = horizontal;
        this.style.padding.right = horizontal;
        this.markDirty();
        return this.mySelf();
    }

    public View setPadding(float top, float right, float bottom, float left) {
        this.style.padding.top = top;
        this.style.padding.right = right;
        this.style.padding.bottom = bottom;
        this.style.padding.left = left;
        this.markDirty();
        return this.mySelf();
    }

    public View setPadding(Edges padding) {
        this.style.padding = padding;
        this.markDirty();
        return this.mySelf();
    }

    public View setPaddingHorizontal(float horizontal) {
        this.style.padding.left = horizontal;
        this.style.padding.right = horizontal;
        this.markDirty();
        return this.mySelf();
    }

    public View setPaddingVertical(float vertical) {
        this.style.padding.top = vertical;
        this.style.padding.bottom = vertical;
        this.markDirty();
        return this.mySelf();
    }

    public View setPaddingTop(float top) {
        this.style.padding.top = top;
        this.markDirty();
        return this.mySelf();
    }

    public View setPaddingRight(float right) {
        this.style.padding.right = right;
        this.markDirty();
        return this.mySelf();
    }

    public View setPaddingBottom(float bottom) {
        this.style.padding.bottom = bottom;
        this.markDirty();
        return this.mySelf();
    }

    public View setPaddingLeft(float left) {
        this.style.padding.left = left;
        this.markDirty();
        return this.mySelf();
    }

    // --- Gap ---

    public View setGap(float all) {
        this.style.gap.row = all;
        this.style.gap.column = all;
        this.markDirty();
        return this.mySelf();
    }

    public View setGap(float row, float column) {
        this.style.gap.row = row;
        this.style.gap.column = column;
        this.markDirty();
        return this.mySelf();
    }

    public View setGap(Gap gap) {
        this.style.gap = gap;
        this.markDirty();
        return this.mySelf();
    }

    public View setRowGap(float rowGap) {
        this.style.gap.row = rowGap;
        this.markDirty();
        return this.mySelf();
    }

    public View setColumnGap(float columnGap) {
        this.style.gap.column = columnGap;
        this.markDirty();
        return this.mySelf();
    }

    // --- Position Type & Flexbox ---

    public View setPositionType(POSITION_TYPE position) {
        this.style.position = position;
        this.markDirty();
        return this.mySelf();
    }

    public View setFlexDirection(FLEX_DIRECTION flexDirection) {
        this.style.flexDirection = flexDirection;
        this.markDirty();
        return this.mySelf();
    }

    public View setAlignItems(ALIGN_ITEMS alignItems) {
        this.style.alignItems = alignItems;
        this.markDirty();
        return this.mySelf();
    }

    public View setJustifyContent(JUSTIFY_CONTENT justifyContent) {
        this.style.justifyContent = justifyContent;
        this.markDirty();
        return this.mySelf();
    }

    public View setFlexGrow(float flexGrow) {
        this.style.flexGrow = flexGrow;
        this.markDirty();
        return this.mySelf();
    }

    public View setFlexShrink(float flexShrink) {
        this.style.flexShrink = flexShrink;
        this.markDirty();
        return this.mySelf();
    }

    // --- Colors, Border & Radius ---

    public View setBackgroundColor(Color color) {
        this.style.backgroundColor = color;
        return this.mySelf();
    }

    public View setBackgroundColor(ubyte r, ubyte g, ubyte b, ubyte a = 255) {
        this.style.backgroundColor = Color(r, g, b, a);
        return this.mySelf();
    }

    public View setBorderColor(Color color) {
        this.style.borderColor = color;
        return this.mySelf();
    }

    public View setBorderColor(ubyte r, ubyte g, ubyte b, ubyte a = 255) {
        this.style.borderColor = Color(r, g, b, a);
        return this.mySelf();
    }

    public View setBorderWidth(float borderWidth) {
        this.style.borderWidth = borderWidth;
        return this.mySelf();
    }

    public View setBorder(float width, Color color) {
        this.style.borderWidth = width;
        this.style.borderColor = color;
        return this.mySelf();
    }

    public View setBorder(float width, ubyte r, ubyte g, ubyte b, ubyte a = 255) {
        this.style.borderWidth = width;
        this.style.borderColor = Color(r, g, b, a);
        return this.mySelf();
    }

    public View setBorderRadius(float borderRadius) {
        this.style.borderRadius = borderRadius;
        return this.mySelf();
    }

    public View setStyle(Style style) {
        this.style = style;
        this.markDirty();
        return this.mySelf();
    }
}