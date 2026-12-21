import std.math : isNaN;
import style;

public abstract class StyleBuilder {
    protected Style style;
    protected LayoutFrame layoutFrame;
    protected bool hasExplicitBackgroundColor = false;

    //--backgroundColor--//
    public @property Color backgroundColor() const {
        return this.style.backgroundColor;
    }

    public @property This backgroundColor(this This)(Color value) {
        this.style.backgroundColor = value;
        this.hasExplicitBackgroundColor = true;
        return cast(This) this;
    }
    //--backgroundColor--//

    //--frame--//
    public @property Frame frame() const {
        return this.style.frame;
    }

    public @property LayoutFrame computedFrame() const {
        return this.layoutFrame;
    }

    public @property float computedWidth() const {
        return this.layoutFrame.width;
    }

    public @property float computedHeight() const {
        return this.layoutFrame.height;
    }

    public @property float height() const {
        return this.style.frame.height.isNaN ? this.layoutFrame.height : this.style.frame.height;
    }

    public @property float width() const {
        return this.style.frame.width.isNaN ? this.layoutFrame.width : this.style.frame.width;
    }

    public @property float widthPercent() const {
        return this.style.frame.widthPercent;
    }

    public @property float heightPercent() const {
        return this.style.frame.heightPercent;
    }

    public @property float minimumWidth() const {
        return this.style.frame.minimumWidth;
    }

    public @property float minimumHeight() const {
        return this.style.frame.minimumHeight;
    }

    public @property float beginX() const {
        return this.layoutFrame.beginX;
    }

    public @property float beginY() const {
        return this.layoutFrame.beginY;
    }

    public @property float endX() const {
        return this.endX;
    }

    public @property float endY() const {
        return this.layoutFrame.endY;
    }

    public @property This frame(this This)(Frame frame) {
        this.style.frame = frame;
        return cast(This) this;
    }

    public @property This height(this This)(float value) {
        this.style.frame.height = value;
        return cast(This) this;
    }

    public @property This width(this This)(float value) {
        this.style.frame.width = value;
        return cast(This) this;
    }

    public @property This widthPercent(this This)(float percent) {
        this.style.frame.widthPercent = percent;
        return cast(This) this;
    }

    public @property This heightPercent(this This)(float percent) {
        this.style.frame.heightPercent = percent;
        return cast(This) this;
    }

    public This percentSize(this This)(float widthPercent, float heightPercent) {
        this.style.frame.widthPercent = widthPercent;
        this.style.frame.heightPercent = heightPercent;
        return cast(This) this;
    }

    public This sizePercent(this This)(float widthPercent, float heightPercent) {
        return this.percentSize(widthPercent, heightPercent);
    }

    public @property This minimumWidth(this This)(float value) {
        this.style.frame.minimumWidth = value;
        return cast(This) this;
    }

    public @property This minimumHeight(this This)(float value) {
        this.style.frame.minimumHeight = value;
        return cast(This) this;
    }

    public This minimumSize(this This)(float minimumWidth, float minimumHeight) {
        this.style.frame.minimumWidth = minimumWidth;
        this.style.frame.minimumHeight = minimumHeight;
        return cast(This) this;
    }

    public This size(this This)(float width, float height) {
        this.style.frame.width = width;
        this.style.frame.height = height;
        return cast(This) this;
    }

    public @property This beginX(this This)(float value) {
        this.layoutFrame.beginX = value;
        return cast(This) this;
    }

    public @property This beginY(this This)(float value) {
        this.layoutFrame.beginY = value;
        return cast(This) this;
    }

    public This begin(this This)(float beginX, float beginY) {
        this.layoutFrame.beginX = beginX;
        this.layoutFrame.beginY = beginY;
        return cast(This) this;
    }
    //--frame--//

    //--transform--//
    public @property float transformX() const {
        return this.style.transform.transformX;
    }

    public @property float transformY() const {
        return this.style.transform.transformY;
    }

    public @property float scale() const {
        return (this.style.transform.scaleX + this.style.transform.scaleY) / 2;
    }

    public @property float scaleX() const {
        return this.style.transform.scaleX;
    }

    public @property float scaleY() const {
        return this.style.transform.scaleY;
    }

    public @property Transform transform() const {
        return this.style.transform;
    }

    public @property This transformX(this This)(float value) {
        this.style.transform.transformX = value;
        return cast(This) this;
    }

    public @property This transformY(this This)(float value) {
        this.style.transform.transformY = value;
        return cast(This) this;
    }

    public @property This scale(this This)(float value) {
        this.style.transform.scaleX = value;
        this.style.transform.scaleY = value;
        return cast(This) this;
    }

    public @property This scaleX(this This)(float value) {
        this.style.transform.scaleX = value;
        return cast(This) this;
    }

    public @property This scaleY(this This)(float value) {
        this.style.transform.scaleY = value;
        return cast(This) this;
    }

    public This scale(this This)(float sx, float sy) {
        this.style.transform.scaleX = sx;
        this.style.transform.scaleY = sy;
        return cast(This) this;
    }

    public @property This transform(this This)(Transform transform) {
        this.style.transform = transform;
        return cast(This) this;
    }

    public This transform(this This)(float transformX, float transformY) {
        this.style.transform.transformX = transformX;
        this.style.transform.transformY = transformY;
        return cast(This) this;
    }
    //--transform--//

    //--flex--//
    public @property Flex flex() const {
        return this.style.flex;
    }

    public @property float flexGrow() const {
        return this.style.flex.grow;
    }

    public @property float flexShrink() const {
        return this.style.flex.shrink;
    }

    public @property float flexBasis() const {
        return this.style.flex.basis;
    }

    public @property FLEX_WRAP flexWrap() const {
        return this.style.flex.wrap;
    }

    public @property This flex(this This)(Flex value) {
        this.style.flex = value;
        return cast(This) this;
    }

    public This flex(this This)(float grow, float shrink = 1.0f, float basis = float.nan) {
        this.style.flex.grow = grow;
        this.style.flex.shrink = shrink;
        this.style.flex.basis = basis;
        return cast(This) this;
    }

    public @property This flexGrow(this This)(float value) {
        this.style.flex.grow = value;
        return cast(This) this;
    }

    public @property This flexShrink(this This)(float value) {
        this.style.flex.shrink = value;
        return cast(This) this;
    }

    public @property This flexBasis(this This)(float value) {
        this.style.flex.basis = value;
        return cast(This) this;
    }

    public @property This flexWrap(this This)(FLEX_WRAP value) {
        this.style.flex.wrap = value;
        return cast(This) this;
    }
    //--flex--//

    //--flexDirection--//
    public @property FLEX_DIRECTION flexDirection() const {
        return this.style.flexDirection;
    }

    public @property This flexDirection(this This)(FLEX_DIRECTION value) {
        this.style.flexDirection = value;
        return cast(This) this;
    }
    //--flexDirection--//

    //--padding--//
    public @property Spacing padding() const {
        return this.style.padding;
    }

    public @property float paddingTop() const {
        return this.style.padding.top;
    }

    public @property float paddingBottom() const {
        return this.style.padding.bottom;
    }

    public @property float paddingRight() const {
        return this.style.padding.right;
    }

    public @property float paddingLeft() const {
        return this.style.padding.left;
    }

    public @property This padding(this This)(Spacing value) {
        this.style.padding = value;
        return cast(This) this;
    }

    public @property This padding(this This)(float all) {
        this.style.padding = Spacing(all, all, all, all);
        return cast(This) this;
    }

    public This padding(this This)(float vertical, float horizontal) {
        this.style.padding.top = vertical;
        this.style.padding.bottom = vertical;
        this.style.padding.right = horizontal;
        this.style.padding.left = horizontal;
        return cast(This) this;
    }

    public This padding(this This)(float top, float right, float bottom, float left) {
        this.style.padding.top = top;
        this.style.padding.right = right;
        this.style.padding.bottom = bottom;
        this.style.padding.left = left;
        return cast(This) this;
    }

    public @property This paddingAll(this This)(float value) {
        this.style.padding = Spacing(value, value, value, value);
        return cast(This) this;
    }

    public @property This paddingHorizontal(this This)(float value) {
        this.style.padding.left = value;
        this.style.padding.right = value;
        return cast(This) this;
    }

    public @property This paddingVertical(this This)(float value) {
        this.style.padding.top = value;
        this.style.padding.bottom = value;
        return cast(This) this;
    }

    public @property This paddingTop(this This)(float value) {
        this.style.padding.top = value;
        return cast(This) this;
    }

    public @property This paddingBottom(this This)(float value) {
        this.style.padding.bottom = value;
        return cast(This) this;
    }

    public @property This paddingRight(this This)(float value) {
        this.style.padding.right = value;
        return cast(This) this;
    }

    public @property This paddingLeft(this This)(float value) {
        this.style.padding.left = value;
        return cast(This) this;
    }
    //--padding--//

    //--margin--//
    public @property Spacing margin() const {
        return this.style.margin;
    }

    public @property float marginTop() const {
        return this.style.margin.top;
    }

    public @property float marginBottom() const {
        return this.style.margin.bottom;
    }

    public @property float marginRight() const {
        return this.style.margin.right;
    }

    public @property float marginLeft() const {
        return this.style.margin.left;
    }

    public @property This margin(this This)(Spacing value) {
        this.style.margin = value;
        return cast(This) this;
    }

    public @property This margin(this This)(float all) {
        this.style.margin = Spacing(all, all, all, all);
        return cast(This) this;
    }

    public This margin(this This)(float vertical, float horizontal) {
        this.style.margin.top = vertical;
        this.style.margin.bottom = vertical;
        this.style.margin.right = horizontal;
        this.style.margin.left = horizontal;
        return cast(This) this;
    }

    public This margin(this This)(float top, float right, float bottom, float left) {
        this.style.margin.top = top;
        this.style.margin.right = right;
        this.style.margin.bottom = bottom;
        this.style.margin.left = left;
        return cast(This) this;
    }

    public @property This marginAll(this This)(float value) {
        this.style.margin = Spacing(value, value, value, value);
        return cast(This) this;
    }

    public @property This marginHorizontal(this This)(float value) {
        this.style.margin.left = value;
        this.style.margin.right = value;
        return cast(This) this;
    }

    public @property This marginVertical(this This)(float value) {
        this.style.margin.top = value;
        this.style.margin.bottom = value;
        return cast(This) this;
    }

    public @property This marginTop(this This)(float value) {
        this.style.margin.top = value;
        return cast(This) this;
    }

    public @property This marginBottom(this This)(float value) {
        this.style.margin.bottom = value;
        return cast(This) this;
    }

    public @property This marginRight(this This)(float value) {
        this.style.margin.right = value;
        return cast(This) this;
    }

    public @property This marginLeft(this This)(float value) {
        this.style.margin.left = value;
        return cast(This) this;
    }
    //--margin--//

    //--borderRadius--//
    public @property int borderRadius() const {
        return this.style.borderRadius;
    }

    public @property This borderRadius(this This)(int value) {
        this.style.borderRadius = value;
        return cast(This) this;
    }
    //--borderRadius--//

    //--gap--//
    public @property Gap gap() const {
        return this.style.gap;
    }

    public @property float rowGap() const {
        return this.style.gap.row;
    }

    public @property float columnGap() const {
        return this.style.gap.column;
    }

    public @property This gap(this This)(Gap value) {
        this.style.gap = value;
        return cast(This) this;
    }

    public @property This gap(this This)(float all) {
        this.style.gap = Gap(all, all);
        return cast(This) this;
    }

    public This gap(this This)(float row, float column) {
        this.style.gap.row = row;
        this.style.gap.column = column;
        return cast(This) this;
    }

    public @property This rowGap(this This)(float value) {
        this.style.gap.row = value;
        return cast(This) this;
    }

    public @property This columnGap(this This)(float value) {
        this.style.gap.column = value;
        return cast(This) this;
    }
    //--gap--//

    //--justifyContent--//
    public @property JUSTIFY_CONTENT justifyContent() const {
        return this.style.justifyContent;
    }

    public @property This justifyContent(this This)(JUSTIFY_CONTENT value) {
        this.style.justifyContent = value;
        return cast(This) this;
    }
    //--justifyContent--//

    //--alignItems--//
    public @property ALIGN_ITEMS alignItems() const {
        return this.style.alignItems;
    }

    public @property This alignItems(this This)(ALIGN_ITEMS value) {
        this.style.alignItems = value;
        return cast(This) this;
    }
    //--alignItems--//

    //--alignContent--//
    public @property ALIGN_CONTENT alignContent() const {
        return this.style.alignContent;
    }

    public @property This alignContent(this This)(ALIGN_CONTENT value) {
        this.style.alignContent = value;
        return cast(This) this;
    }
    //--alignContent--//

    //--alignSelf--//
    public @property ALIGN_SELF alignSelf() const {
        return this.style.alignSelf;
    }

    public @property This alignSelf(this This)(ALIGN_SELF value) {
        this.style.alignSelf = value;
        return cast(This) this;
    }
    //--alignSelf--//
}