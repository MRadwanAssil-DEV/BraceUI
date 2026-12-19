module view;

import std.algorithm.comparison : max;
import std.math : isNaN;
import renderer;
import style;
import style_builder;
import bindbc.sdl;

public class View : StyleBuilder {
    protected View parent;
    protected View[] children;

    protected void delegate(SDL_Renderer* renderer) eachFrameCallback;
    protected void delegate(SDL_Event event) eachEventCallback;
    protected void delegate(SDL_Event event) eachMotionEventCallback;

    protected bool _layoutDirty = true;
    protected bool _subtreeLayoutDirty = true;

    public this(View[] children...) {
        foreach (child; children) {
            this.addChildInternal(child);
        }

        if (auto contentView = this.content()) {
            if (!this.hasExplicitBackgroundColor) {
                this.style.backgroundColor = Color(0, 0, 0, 0);
            }
            this.addChildInternal(contentView);
        }
    }

    public View content() {
        return null;
    }

    public This setReference(this This, V)(ref V view) if (is(This : V)) {
        view = cast(This) this;
        return cast(This) this;
    }

    @property public bool isLayoutDirty() const pure nothrow @nogc {
        return this._layoutDirty || this._subtreeLayoutDirty;
    }

    protected void markSubtreeDirty() nothrow @nogc {
        this._subtreeLayoutDirty = true;
    }

    public void markLayoutDirty(bool checkParentImpact = true) nothrow @nogc {
        immutable bool wasAlreadyDirty = this._layoutDirty;
        this._layoutDirty = true;

        if (!checkParentImpact || this.parent is null) {
            return;
        }

        immutable bool parentSizeDependsOnChildren =
            this.parent.style.frame.width.isNaN ||
            this.parent.style.frame.height.isNaN;

        immutable bool parentArrangementDependsOnChildren =
            this.parent.style.justifyContent != JUSTIFY_CONTENT.FLEX_START ||
            this.parent.style.alignItems != ALIGN_ITEMS.STRETCH ||
            this.parent.style.alignContent != ALIGN_CONTENT.FLEX_START;

        if (parentSizeDependsOnChildren || parentArrangementDependsOnChildren) {
            if (!wasAlreadyDirty) {
                this.parent.markSubtreeDirty();
            }
            this.parent.markLayoutDirty(true);
        } else if (!wasAlreadyDirty) {
            this.parent.markSubtreeDirty();
        }
    }

    public void markSelfLayoutDirty() nothrow @nogc {
        this._layoutDirty = true;
        View p = this.parent;
        while (p !is null) {
            if (p._subtreeLayoutDirty) break;
            p._subtreeLayoutDirty = true;
            p = p.parent;
        }
    }

    protected void addChildInternal(View child) nothrow {
        if (child is null) return;
        child.parent = this;
        this.children ~= child;
        this.markLayoutDirty(true);
    }

    public void addChild(View child) nothrow {
        this.addChildInternal(child);
    }

    public void removeChild(View child) nothrow {
        if (child is null) return;
        View[] nextChildren;
        nextChildren.reserve(this.children.length);
        bool removed = false;
        foreach (c; this.children) {
            if (c is child && !removed) {
                c.parent = null;
                removed = true;
                continue;
            }
            nextChildren ~= c;
        }
        if (removed) {
            this.children = nextChildren;
            this.markLayoutDirty(true);
        }
    }

    protected ALIGN_ITEMS resolveChildAlign(const View child) const nothrow @nogc {
        final switch (child.style.alignSelf) {
            case ALIGN_SELF.AUTO:
                return this.style.alignItems;
            case ALIGN_SELF.STRETCH:
                return ALIGN_ITEMS.STRETCH;
            case ALIGN_SELF.FLEX_START:
                return ALIGN_ITEMS.FLEX_START;
            case ALIGN_SELF.FLEX_END:
                return ALIGN_ITEMS.FLEX_END;
            case ALIGN_SELF.CENTER:
                return ALIGN_ITEMS.CENTER;
            case ALIGN_SELF.BASELINE:
                return ALIGN_ITEMS.BASELINE;
        }
    }

    protected void measureLayout() {
        if (!this._layoutDirty && !this._subtreeLayoutDirty) {
            return;
        }

        immutable bool isRow = (this.style.flexDirection == FLEX_DIRECTION.ROW);
        immutable float gapMain = isRow ? this.style.gap.column : this.style.gap.row;
        immutable float gapCross = isRow ? this.style.gap.row : this.style.gap.column;

        size_t activeCount = 0;
        float mainContent = 0;
        float crossContent = 0;

        foreach (child; this.children) {
            if (child is null) continue;

            if (child.isLayoutDirty) {
                child.measureLayout();
            }

            ++activeCount;

            immutable float childOuterMain = isRow
                ? (child.layoutFrame.width + child.style.margin.left + child.style.margin.right)
                : (child.layoutFrame.height + child.style.margin.top + child.style.margin.bottom);

            immutable float childOuterCross = isRow
                ? (child.layoutFrame.height + child.style.margin.top + child.style.margin.bottom)
                : (child.layoutFrame.width + child.style.margin.left + child.style.margin.right);

            mainContent += childOuterMain;
            crossContent = max(crossContent, childOuterCross);
        }

        if (activeCount > 1) {
            mainContent += gapMain * cast(float)(activeCount - 1);
        }

        if (activeCount > 1 && this.style.alignContent != ALIGN_CONTENT.FLEX_START) {
            crossContent += gapCross * cast(float)(activeCount - 1);
        }

        immutable float paddingX = this.style.padding.left + this.style.padding.right;
        immutable float paddingY = this.style.padding.top + this.style.padding.bottom;

        immutable float rawWidth = isRow ? (mainContent + paddingX) : (crossContent + paddingX);
        immutable float rawHeight = isRow ? (crossContent + paddingY) : (mainContent + paddingY);

        float computedWidth = this.style.frame.width.isNaN
            ? rawWidth
            : this.style.frame.width;
        if (this.style.frame.minimumWidth >= 0) {
            computedWidth = max(computedWidth, this.style.frame.minimumWidth);
        }

        float computedHeight = this.style.frame.height.isNaN
            ? rawHeight
            : this.style.frame.height;
        if (this.style.frame.minimumHeight >= 0) {
            computedHeight = max(computedHeight, this.style.frame.minimumHeight);
        }

        this.layoutFrame.width = computedWidth;
        this.layoutFrame.height = computedHeight;
    }

    protected void layoutChildren() {
        if (!this._layoutDirty && !this._subtreeLayoutDirty) {
            return;
        }

        immutable bool isRow = (this.style.flexDirection == FLEX_DIRECTION.ROW);
        immutable float gapMain = isRow ? this.style.gap.column : this.style.gap.row;

        immutable float originX = this.layoutFrame.beginX + this.style.padding.left + this.style.transform.transformX;
        immutable float originY = this.layoutFrame.beginY + this.style.padding.top + this.style.transform.transformY;

        immutable float innerMainSize = isRow
            ? max(0.0f, this.layoutFrame.width - this.style.padding.left - this.style.padding.right)
            : max(0.0f, this.layoutFrame.height - this.style.padding.top - this.style.padding.bottom);

        immutable float innerCrossSize = isRow
            ? max(0.0f, this.layoutFrame.height - this.style.padding.top - this.style.padding.bottom)
            : max(0.0f, this.layoutFrame.width - this.style.padding.left - this.style.padding.right);

        size_t activeCount = 0;
        float totalChildrenMain = 0;

        foreach (child; this.children) {
            if (child is null) continue;
            ++activeCount;
            totalChildrenMain += isRow
                ? (child.layoutFrame.width + child.style.margin.left + child.style.margin.right)
                : (child.layoutFrame.height + child.style.margin.top + child.style.margin.bottom);
        }

        immutable float totalGapsMain = (activeCount > 1)
            ? gapMain * cast(float)(activeCount - 1)
            : 0.0f;

        immutable float freeMainSpace = max(0.0f, innerMainSize - (totalChildrenMain + totalGapsMain));

        float mainCursor = 0.0f;
        float extraSpacing = 0.0f;
        float effectiveGap = gapMain;

        final switch (this.style.justifyContent) {
            case JUSTIFY_CONTENT.FLEX_START:
                mainCursor = 0.0f;
                break;
            case JUSTIFY_CONTENT.FLEX_END:
                mainCursor = freeMainSpace;
                break;
            case JUSTIFY_CONTENT.CENTER:
                mainCursor = freeMainSpace * 0.5f;
                break;
            case JUSTIFY_CONTENT.SPACE_BETWEEN:
                if (activeCount <= 1) {
                    mainCursor = freeMainSpace * 0.5f;
                } else {
                    mainCursor = 0.0f;
                    effectiveGap = gapMain + (freeMainSpace / cast(float)(activeCount - 1));
                }
                break;
            case JUSTIFY_CONTENT.SPACE_AROUND:
                if (activeCount == 1) {
                    mainCursor = freeMainSpace * 0.5f;
                } else if (activeCount > 1) {
                    extraSpacing = freeMainSpace / cast(float)activeCount;
                    mainCursor = extraSpacing * 0.5f;
                    effectiveGap = gapMain + extraSpacing;
                }
                break;
            case JUSTIFY_CONTENT.SPACE_EVENLY:
                if (activeCount == 1) {
                    mainCursor = freeMainSpace * 0.5f;
                } else if (activeCount > 1) {
                    extraSpacing = freeMainSpace / cast(float)(activeCount + 1);
                    mainCursor = extraSpacing;
                    effectiveGap = gapMain + extraSpacing;
                }
                break;
        }

        size_t visitedIndex = 0;

        foreach (child; this.children) {
            if (child is null) continue;

            immutable ALIGN_ITEMS alignMode = this.resolveChildAlign(child);

            float childWidth = child.layoutFrame.width;
            float childHeight = child.layoutFrame.height;

            if (alignMode == ALIGN_ITEMS.STRETCH) {
                if (isRow) {
                    if (child.style.frame.height.isNaN) {
                        immutable float stretchedH = max(
                            0.0f,
                            innerCrossSize - child.style.margin.top - child.style.margin.bottom
                        );
                        childHeight = (child.style.frame.minimumHeight >= 0)
                            ? max(stretchedH, child.style.frame.minimumHeight)
                            : stretchedH;
                        child.layoutFrame.height = childHeight;
                    }
                } else {
                    if (child.style.frame.width.isNaN) {
                        immutable float stretchedW = max(
                            0.0f,
                            innerCrossSize - child.style.margin.left - child.style.margin.right
                        );
                        childWidth = (child.style.frame.minimumWidth >= 0)
                            ? max(stretchedW, child.style.frame.minimumWidth)
                            : stretchedW;
                        child.layoutFrame.width = childWidth;
                    }
                }
            }

            immutable float childOuterCross = isRow
                ? (childHeight + child.style.margin.top + child.style.margin.bottom)
                : (childWidth + child.style.margin.left + child.style.margin.right);

            immutable float freeCrossSpace = max(0.0f, innerCrossSize - childOuterCross);

            float crossOffset = 0.0f;
            final switch (alignMode) {
                case ALIGN_ITEMS.STRETCH:
                case ALIGN_ITEMS.FLEX_START:
                case ALIGN_ITEMS.BASELINE:
                    crossOffset = 0.0f;
                    break;
                case ALIGN_ITEMS.FLEX_END:
                    crossOffset = freeCrossSpace;
                    break;
                case ALIGN_ITEMS.CENTER:
                    crossOffset = freeCrossSpace * 0.5f;
                    break;
            }

            float childX = 0.0f;
            float childY = 0.0f;

            if (isRow) {
                childX = originX + mainCursor + child.style.margin.left;
                childY = originY + crossOffset + child.style.margin.top;
                mainCursor += child.style.margin.left + childWidth + child.style.margin.right;
            } else {
                childX = originX + crossOffset + child.style.margin.left;
                childY = originY + mainCursor + child.style.margin.top;
                mainCursor += child.style.margin.top + childHeight + child.style.margin.bottom;
            }

            child.begin(childX, childY);
            child.layoutChildren();

            ++visitedIndex;
            if (visitedIndex < activeCount) {
                mainCursor += effectiveGap;
            }
        }

        this._layoutDirty = false;
        this._subtreeLayoutDirty = false;
    }

    public void calculateLayout() {
        if (!this.isLayoutDirty) {
            return;
        }
        this.measureLayout();
        this.layoutChildren();
    }

    public void eachFrame(SDL_Renderer* renderer) {
        return;
    }

    public void eachEvent(SDL_Event event) {
        return;
    }

    public void eachMotionEvent(SDL_Event event) {
        return;
    }

    public This eachFrame(this This)(void delegate(SDL_Renderer* renderer, This view) callback) {
        auto self = cast(This) this;
        this.eachFrameCallback = (SDL_Renderer* renderer) {
            callback(renderer, self);
        };
        return self;
    }

    public This eachEvent(this This)(void delegate(SDL_Event event, This view) callback) {
        auto self = cast(This) this;
        this.eachEventCallback = (SDL_Event event) {
            callback(event, self);
        };
        return self;
    }

    public This eachMotionEvent(this This)(void delegate(SDL_Event event, This view) callback) {
        auto self = cast(This) this;
        this.eachMotionEventCallback = (SDL_Event event) {
            callback(event, self);
        };
        return self;
    }

    public void runEachEventForEachChild(SDL_Event event) {
        if (this.eachEventCallback !is null) {
            this.eachEventCallback(event);
        }
        this.eachEvent(event);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEachEventForEachChild(event);
            }
        }
    }

    public void runEachFrameForEachChild(SDL_Renderer* renderer) {
        Renderer.renderStyle(renderer, this.style, this.layoutFrame);
        if (this.eachFrameCallback !is null) {
            this.eachFrameCallback(renderer);
        }
        this.eachFrame(renderer);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEachFrameForEachChild(renderer);
            }
        }
    }

    public void runEachMotionEventForEachChild(SDL_Event event) {
        if (this.eachMotionEventCallback !is null) {
            this.eachMotionEventCallback(event);
        }
        this.eachMotionEvent(event);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEachMotionEventForEachChild(event);
            }
        }
    }

    public void render(SDL_Renderer* renderer) {
        Renderer.renderStyle(renderer, this.style, this.layoutFrame);
        foreach (child; this.children) {
            if (child !is null) {
                child.render(renderer);
            }
        }
    }
}