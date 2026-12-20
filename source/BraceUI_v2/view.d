module view;

import std.algorithm.comparison : max, min;
import std.math : isNaN;
import renderer;
import style;
import style_builder;
import bindbc.sdl;
import animation;

public class View : StyleBuilder {
    protected View parent;
    protected View[] children;

    protected void delegate(SDL_Renderer* renderer) eachFrameCallback;
    protected void delegate(SDL_Event event) eachEventCallback;
    protected void delegate(SDL_Event event) eachMotionEventCallback;

    protected bool _layoutDirty = true;
    protected bool _subtreeLayoutDirty = true;

    private struct FlexLine {
        size_t startIdx;
        size_t endIdx;
        float mainSize;
        float crossSize;
    }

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
        foreach (child; this.children) {
            if (child !is null) {
                child._layoutDirty = true;
                child.markSubtreeDirty();
            }
        }
    }

    public void markLayoutDirty(bool checkParentImpact = true) nothrow @nogc {
        immutable bool wasAlreadyDirty = this._layoutDirty;
        this._layoutDirty = true;

        if (!checkParentImpact || this.parent is null) {
            return;
        }

        immutable bool parentSizeDependsOnChildren =
            (this.parent.style.frame.width.isNaN && this.parent.style.frame.widthPercent.isNaN) ||
            (this.parent.style.frame.height.isNaN && this.parent.style.frame.heightPercent.isNaN);

        immutable bool parentArrangementDependsOnChildren =
            this.parent.style.justifyContent != JUSTIFY_CONTENT.FLEX_START ||
            this.parent.style.alignItems != ALIGN_ITEMS.STRETCH ||
            this.parent.style.alignContent != ALIGN_CONTENT.FLEX_START ||
            this.parent.style.flex.wrap != FLEX_WRAP.NO_WRAP;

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

    private float getParentInnerWidth() const nothrow @nogc {
        if (this.parent is null) {
            return float.nan;
        }
        immutable float pw = this.parent.layoutFrame.width;
        if (pw.isNaN || pw <= 0.0f) {
            return float.nan;
        }
        return max(0.0f, pw - this.parent.style.padding.left - this.parent.style.padding.right);
    }

    private float getParentInnerHeight() const nothrow @nogc {
        if (this.parent is null) {
            return float.nan;
        }
        immutable float ph = this.parent.layoutFrame.height;
        if (ph.isNaN || ph <= 0.0f) {
            return float.nan;
        }
        return max(0.0f, ph - this.parent.style.padding.top - this.parent.style.padding.bottom);
    }

    private float resolveChildWidth(const View child, float parentInnerW = float.nan) const nothrow @nogc {
        immutable float pw = parentInnerW.isNaN ? child.getParentInnerWidth() : parentInnerW;
        if (!child.style.frame.widthPercent.isNaN && !pw.isNaN && pw > 0.0f) {
            return (pw * child.style.frame.widthPercent) / 100.0f;
        }
        return child.style.frame.width;
    }

    private float resolveChildHeight(const View child, float parentInnerH = float.nan) const nothrow @nogc {
        immutable float ph = parentInnerH.isNaN ? child.getParentInnerHeight() : parentInnerH;
        if (!child.style.frame.heightPercent.isNaN && !ph.isNaN && ph > 0.0f) {
            return (ph * child.style.frame.heightPercent) / 100.0f;
        }
        return child.style.frame.height;
    }

    private float resolveSelfWidth() const nothrow @nogc {
        immutable float pw = this.getParentInnerWidth();
        if (!this.style.frame.widthPercent.isNaN && !pw.isNaN && pw > 0.0f) {
            return (pw * this.style.frame.widthPercent) / 100.0f;
        }
        return this.style.frame.width;
    }

    private float resolveSelfHeight() const nothrow @nogc {
        immutable float ph = this.getParentInnerHeight();
        if (!this.style.frame.heightPercent.isNaN && !ph.isNaN && ph > 0.0f) {
            return (ph * this.style.frame.heightPercent) / 100.0f;
        }
        return this.style.frame.height;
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

    private float getChildMainMargin(const View child, bool isRow) const nothrow @nogc {
        return isRow
            ? (child.style.margin.left + child.style.margin.right)
            : (child.style.margin.top + child.style.margin.bottom);
    }

    private float getChildCrossMargin(const View child, bool isRow) const nothrow @nogc {
        return isRow
            ? (child.style.margin.top + child.style.margin.bottom)
            : (child.style.margin.left + child.style.margin.right);
    }

    private float getChildInitialMainSize(const View child, bool isRow, float innerW = float.nan, float innerH = float.nan) const nothrow @nogc {
        if (!child.style.flex.basis.isNaN) {
            return max(0.0f, child.style.flex.basis);
        }
        if (isRow) {
            immutable float w = this.resolveChildWidth(child, innerW);
            return !w.isNaN
                ? max(0.0f, w)
                : max(0.0f, child.layoutFrame.width);
        } else {
            immutable float h = this.resolveChildHeight(child, innerH);
            return !h.isNaN
                ? max(0.0f, h)
                : max(0.0f, child.layoutFrame.height);
        }
    }

    private float getChildInitialCrossSize(const View child, bool isRow, float innerW = float.nan, float innerH = float.nan) const nothrow @nogc {
        if (isRow) {
            immutable float h = this.resolveChildHeight(child, innerH);
            return !h.isNaN
                ? max(0.0f, h)
                : max(0.0f, child.layoutFrame.height);
        } else {
            immutable float w = this.resolveChildWidth(child, innerW);
            return !w.isNaN
                ? max(0.0f, w)
                : max(0.0f, child.layoutFrame.width);
        }
    }

    private float clampChildMainSize(const View child, float size, bool isRow) const nothrow @nogc {
        float clamped = max(0.0f, size);
        if (isRow && child.style.frame.minimumWidth >= 0) {
            clamped = max(clamped, child.style.frame.minimumWidth);
        } else if (!isRow && child.style.frame.minimumHeight >= 0) {
            clamped = max(clamped, child.style.frame.minimumHeight);
        }
        return clamped;
    }

    private float clampChildCrossSize(const View child, float size, bool isRow) const nothrow @nogc {
        float clamped = max(0.0f, size);
        if (isRow && child.style.frame.minimumHeight >= 0) {
            clamped = max(clamped, child.style.frame.minimumHeight);
        } else if (!isRow && child.style.frame.minimumWidth >= 0) {
            clamped = max(clamped, child.style.frame.minimumWidth);
        }
        return clamped;
    }

    private void setChildDimensions(View child, float mainSize, float crossSize, bool isRow) nothrow @nogc {
        if (isRow) {
            child.layoutFrame.width = mainSize;
            child.layoutFrame.height = crossSize;
        } else {
            child.layoutFrame.width = crossSize;
            child.layoutFrame.height = mainSize;
        }
    }

    protected void measureLayout() {
        if (!this._layoutDirty && !this._subtreeLayoutDirty) {
            return;
        }

        immutable bool isRow = (this.style.flexDirection == FLEX_DIRECTION.ROW);
        immutable float gapMain = isRow ? this.style.gap.column : this.style.gap.row;
        immutable float gapCross = isRow ? this.style.gap.row : this.style.gap.column;
        immutable bool wraps = (this.style.flex.wrap != FLEX_WRAP.NO_WRAP);

        immutable float effW = this.resolveSelfWidth();
        immutable float effH = this.resolveSelfHeight();

        immutable float paddingX = this.style.padding.left + this.style.padding.right;
        immutable float paddingY = this.style.padding.top + this.style.padding.bottom;

        immutable float baseW = !effW.isNaN ? effW : this.layoutFrame.width;
        immutable float baseH = !effH.isNaN ? effH : this.layoutFrame.height;
        immutable float innerW = max(0.0f, baseW - paddingX);
        immutable float innerH = max(0.0f, baseH - paddingY);

        View[] activeChildren;
        activeChildren.reserve(this.children.length);

        foreach (child; this.children) {
            if (child is null) continue;
            if (child.isLayoutDirty) {
                child.measureLayout();
            }
            activeChildren ~= child;
        }

        immutable bool hasExplicitMain = isRow ? !effW.isNaN : !effH.isNaN;

        float maxMainContent = 0.0f;
        float totalCrossContent = 0.0f;

        if (activeChildren.length > 0) {
            if (!wraps || !hasExplicitMain) {
                float lineMain = 0.0f;
                float lineCross = 0.0f;
                foreach (i, child; activeChildren) {
                    immutable float mainSize = this.getChildInitialMainSize(child, isRow, innerW, innerH);
                    immutable float crossSize = this.getChildInitialCrossSize(child, isRow, innerW, innerH);
                    lineMain += mainSize + this.getChildMainMargin(child, isRow);
                    if (i > 0) {
                        lineMain += gapMain;
                    }
                    lineCross = max(lineCross, crossSize + this.getChildCrossMargin(child, isRow));
                }
                maxMainContent = lineMain;
                totalCrossContent = lineCross;
            } else {
                immutable float explicitMain = isRow ? effW : effH;
                immutable float paddingMain = isRow ? paddingX : paddingY;
                immutable float availableMain = max(0.0f, explicitMain - paddingMain);

                float currentLineMain = 0.0f;
                float currentLineCross = 0.0f;
                size_t lineItemCount = 0;
                size_t lineCount = 0;

                foreach (child; activeChildren) {
                    immutable float itemMain = this.getChildInitialMainSize(child, isRow, innerW, innerH) + this.getChildMainMargin(child, isRow);
                    immutable float itemCross = this.getChildInitialCrossSize(child, isRow, innerW, innerH) + this.getChildCrossMargin(child, isRow);
                    immutable float nextGap = (lineItemCount > 0) ? gapMain : 0.0f;

                    if (lineItemCount > 0 && (currentLineMain + nextGap + itemMain) > availableMain) {
                        maxMainContent = max(maxMainContent, currentLineMain);
                        totalCrossContent += currentLineCross;
                        ++lineCount;

                        currentLineMain = itemMain;
                        currentLineCross = itemCross;
                        lineItemCount = 1;
                    } else {
                        currentLineMain += nextGap + itemMain;
                        currentLineCross = max(currentLineCross, itemCross);
                        ++lineItemCount;
                    }
                }

                if (lineItemCount > 0) {
                    maxMainContent = max(maxMainContent, currentLineMain);
                    totalCrossContent += currentLineCross;
                    ++lineCount;
                }

                if (lineCount > 1) {
                    totalCrossContent += gapCross * cast(float)(lineCount - 1);
                }
            }
        }

        immutable float rawWidth = isRow ? (maxMainContent + paddingX) : (totalCrossContent + paddingX);
        immutable float rawHeight = isRow ? (totalCrossContent + paddingY) : (maxMainContent + paddingY);

        float computedWidth = effW.isNaN ? rawWidth : effW;
        if (this.style.frame.minimumWidth >= 0) {
            computedWidth = max(computedWidth, this.style.frame.minimumWidth);
        }

        float computedHeight = effH.isNaN ? rawHeight : effH;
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
        immutable float gapCross = isRow ? this.style.gap.row : this.style.gap.column;
        immutable bool wraps = (this.style.flex.wrap != FLEX_WRAP.NO_WRAP);
        immutable bool wrapReverse = (this.style.flex.wrap == FLEX_WRAP.WRAP_REVERSE);

        immutable float originX = this.layoutFrame.beginX + this.style.padding.left + this.style.transform.transformX;
        immutable float originY = this.layoutFrame.beginY + this.style.padding.top + this.style.transform.transformY;

        immutable float innerW = max(0.0f, this.layoutFrame.width - this.style.padding.left - this.style.padding.right);
        immutable float innerH = max(0.0f, this.layoutFrame.height - this.style.padding.top - this.style.padding.bottom);

        immutable float innerMainSize = isRow ? innerW : innerH;
        immutable float innerCrossSize = isRow ? innerH : innerW;

        View[] activeChildren;
        activeChildren.reserve(this.children.length);
        foreach (child; this.children) {
            if (child !is null) {
                activeChildren ~= child;
            }
        }

        if (activeChildren.length == 0) {
            this._layoutDirty = false;
            this._subtreeLayoutDirty = false;
            return;
        }

        float[] mainSizes = new float[activeChildren.length];
        float[] crossSizes = new float[activeChildren.length];

        foreach (i, child; activeChildren) {
            mainSizes[i] = this.clampChildMainSize(child, this.getChildInitialMainSize(child, isRow, innerW, innerH), isRow);
            crossSizes[i] = this.clampChildCrossSize(child, this.getChildInitialCrossSize(child, isRow, innerW, innerH), isRow);
        }

        FlexLine[] lines;
        {
            size_t start = 0;
            float lineMain = 0.0f;
            float lineCross = 0.0f;
            size_t countInLine = 0;

            foreach (i, child; activeChildren) {
                immutable float itemMain = mainSizes[i] + this.getChildMainMargin(child, isRow);
                immutable float itemCross = crossSizes[i] + this.getChildCrossMargin(child, isRow);
                immutable float nextGap = (countInLine > 0) ? gapMain : 0.0f;

                if (wraps && countInLine > 0 && (lineMain + nextGap + itemMain) > innerMainSize) {
                    lines ~= FlexLine(start, i, lineMain, lineCross);
                    start = i;
                    lineMain = itemMain;
                    lineCross = itemCross;
                    countInLine = 1;
                } else {
                    lineMain += nextGap + itemMain;
                    lineCross = max(lineCross, itemCross);
                    ++countInLine;
                }
            }

            if (countInLine > 0) {
                lines ~= FlexLine(start, activeChildren.length, lineMain, lineCross);
            }
        }

        foreach (ref line; lines) {
            immutable size_t itemCount = line.endIdx - line.startIdx;
            immutable float totalGaps = (itemCount > 1) ? gapMain * cast(float)(itemCount - 1) : 0.0f;

            float baseUsedMain = totalGaps;
            float totalGrow = 0.0f;
            float totalShrinkWeighted = 0.0f;

            for (size_t i = line.startIdx; i < line.endIdx; ++i) {
                auto child = activeChildren[i];
                baseUsedMain += mainSizes[i] + this.getChildMainMargin(child, isRow);
                totalGrow += max(0.0f, child.style.flex.grow);
                immutable float shrinkFactor = max(0.0f, child.style.flex.shrink);
                totalShrinkWeighted += mainSizes[i] * shrinkFactor;
            }

            immutable float deltaMain = innerMainSize - baseUsedMain;

            if (deltaMain > 0.0f && totalGrow > 0.0f) {
                float updatedLineMain = totalGaps;
                for (size_t i = line.startIdx; i < line.endIdx; ++i) {
                    auto child = activeChildren[i];
                    immutable float g = max(0.0f, child.style.flex.grow);
                    if (g > 0.0f) {
                        immutable float share = deltaMain * (g / totalGrow);
                        mainSizes[i] = this.clampChildMainSize(child, mainSizes[i] + share, isRow);
                    }
                    updatedLineMain += mainSizes[i] + this.getChildMainMargin(child, isRow);
                }
                line.mainSize = updatedLineMain;
            } else if (deltaMain < 0.0f && totalShrinkWeighted > 0.0f) {
                immutable float deficit = -deltaMain;
                float updatedLineMain = totalGaps;
                for (size_t i = line.startIdx; i < line.endIdx; ++i) {
                    auto child = activeChildren[i];
                    immutable float shrinkFactor = max(0.0f, child.style.flex.shrink);
                    if (shrinkFactor > 0.0f) {
                        immutable float weight = mainSizes[i] * shrinkFactor;
                        immutable float reduction = deficit * (weight / totalShrinkWeighted);
                        mainSizes[i] = this.clampChildMainSize(child, mainSizes[i] - reduction, isRow);
                    }
                    updatedLineMain += mainSizes[i] + this.getChildMainMargin(child, isRow);
                }
                line.mainSize = updatedLineMain;
            }
        }

        float totalLinesCross = 0.0f;
        foreach (line; lines) {
            totalLinesCross += line.crossSize;
        }
        if (lines.length > 1) {
            totalLinesCross += gapCross * cast(float)(lines.length - 1);
        }

        immutable float freeLinesCross = max(0.0f, innerCrossSize - totalLinesCross);

        float lineCursor = 0.0f;
        float lineGap = gapCross;

        if (lines.length == 1 && !wraps) {
            lineCursor = 0.0f;
            lineGap = 0.0f;
        } else {
            final switch (this.style.alignContent) {
                case ALIGN_CONTENT.FLEX_START:
                    lineCursor = 0.0f;
                    break;
                case ALIGN_CONTENT.FLEX_END:
                    lineCursor = freeLinesCross;
                    break;
                case ALIGN_CONTENT.CENTER:
                    lineCursor = freeLinesCross * 0.5f;
                    break;
                case ALIGN_CONTENT.STRETCH:
                    lineCursor = 0.0f;
                    if (lines.length > 0 && freeLinesCross > 0.0f) {
                        immutable float perLineAdd = freeLinesCross / cast(float)lines.length;
                        foreach (ref line; lines) {
                            line.crossSize += perLineAdd;
                        }
                    }
                    break;
                case ALIGN_CONTENT.SPACE_BETWEEN:
                    if (lines.length <= 1) {
                        lineCursor = 0.0f;
                    } else {
                        lineCursor = 0.0f;
                        lineGap = gapCross + (freeLinesCross / cast(float)(lines.length - 1));
                    }
                    break;
                case ALIGN_CONTENT.SPACE_AROUND:
                    if (lines.length == 1) {
                        lineCursor = freeLinesCross * 0.5f;
                    } else if (lines.length > 1) {
                        immutable float extra = freeLinesCross / cast(float)lines.length;
                        lineCursor = extra * 0.5f;
                        lineGap = gapCross + extra;
                    }
                    break;
            }
        }

        if (wrapReverse) {
            lineCursor = innerCrossSize - lineCursor;
        }

        foreach (line; lines) {
            immutable size_t itemCount = line.endIdx - line.startIdx;
            immutable float freeMainSpace = max(0.0f, innerMainSize - line.mainSize);

            float mainCursor = 0.0f;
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
                    if (itemCount <= 1) {
                        mainCursor = freeMainSpace * 0.5f;
                    } else {
                        mainCursor = 0.0f;
                        effectiveGap = gapMain + (freeMainSpace / cast(float)(itemCount - 1));
                    }
                    break;
                case JUSTIFY_CONTENT.SPACE_AROUND:
                    if (itemCount == 1) {
                        mainCursor = freeMainSpace * 0.5f;
                    } else if (itemCount > 1) {
                        immutable float extra = freeMainSpace / cast(float)itemCount;
                        mainCursor = extra * 0.5f;
                        effectiveGap = gapMain + extra;
                    }
                    break;
                case JUSTIFY_CONTENT.SPACE_EVENLY:
                    if (itemCount == 1) {
                        mainCursor = freeMainSpace * 0.5f;
                    } else if (itemCount > 1) {
                        immutable float extra = freeMainSpace / cast(float)(itemCount + 1);
                        mainCursor = extra;
                        effectiveGap = gapMain + extra;
                    }
                    break;
            }

            immutable float availableLineCross = (lines.length == 1 && !wraps)
                ? innerCrossSize
                : line.crossSize;

            float lineStartCross = lineCursor;
            if (wrapReverse) {
                lineStartCross = lineCursor - availableLineCross;
            }

            for (size_t i = line.startIdx; i < line.endIdx; ++i) {
                auto child = activeChildren[i];
                immutable ALIGN_ITEMS alignMode = this.resolveChildAlign(child);

                float childMain = mainSizes[i];
                float childCross = crossSizes[i];

                if (alignMode == ALIGN_ITEMS.STRETCH) {
                    immutable bool hasExplicitCross = isRow
                        ? !this.resolveChildHeight(child, innerH).isNaN
                        : !this.resolveChildWidth(child, innerW).isNaN;
                    if (!hasExplicitCross) {
                        immutable float stretched = max(0.0f, availableLineCross - this.getChildCrossMargin(child, isRow));
                        childCross = this.clampChildCrossSize(child, stretched, isRow);
                    }
                }

                this.setChildDimensions(child, childMain, childCross, isRow);

                immutable float childOuterCross = childCross + this.getChildCrossMargin(child, isRow);
                immutable float freeCrossSpace = max(0.0f, availableLineCross - childOuterCross);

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
                    childY = originY + lineStartCross + crossOffset + child.style.margin.top;
                    mainCursor += child.style.margin.left + childMain + child.style.margin.right + effectiveGap;
                } else {
                    childX = originX + lineStartCross + crossOffset + child.style.margin.left;
                    childY = originY + mainCursor + child.style.margin.top;
                    mainCursor += child.style.margin.top + childMain + child.style.margin.bottom + effectiveGap;
                }

                child.begin(childX, childY);
                child.layoutChildren();
            }

            if (wrapReverse) {
                lineCursor -= (availableLineCross + lineGap);
            } else {
                lineCursor += (availableLineCross + lineGap);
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
        immutable ScaledRect selfBounds = Renderer.getScaledBounds(this.style, this.layoutFrame);
        immutable float ownSx = max(0.0f, this.style.transform.scaleX);
        immutable float ownSy = max(0.0f, this.style.transform.scaleY);

        Renderer.renderBounds(renderer, this.style, selfBounds, min(ownSx, ownSy));

        if (this.eachFrameCallback !is null) {
            this.eachFrameCallback(renderer);
        }
        this.eachFrame(renderer);

        foreach (child; this.children) {
            if (child !is null) {
                child.eachFrameWithParent(renderer, selfBounds, ownSx, ownSy);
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

    public void eachFrameWithParent(
        SDL_Renderer* renderer,
        ref const ScaledRect parentBounds,
        float parentScaleX,
        float parentScaleY
    ) {
        immutable ScaledRect resolvedBounds = Renderer.resolveChildBounds(
            this.style,
            this.layoutFrame,
            parentBounds,
            parentScaleX,
            parentScaleY,
            false
        );

        immutable float ownSx = max(0.0f, this.style.transform.scaleX);
        immutable float ownSy = max(0.0f, this.style.transform.scaleY);
        immutable float accumSx = parentScaleX * ownSx;
        immutable float accumSy = parentScaleY * ownSy;

        if (this.eachFrameCallback !is null) {
            this.eachFrameCallback(renderer);
        }
        this.eachFrame(renderer);

        foreach (child; this.children) {
            if (child !is null) {
                child.eachFrameWithParent(renderer, resolvedBounds, accumSx, accumSy);
            }
        }
    }

    public void render(SDL_Renderer* renderer) {
        immutable ScaledRect selfBounds = Renderer.getScaledBounds(this.style, this.layoutFrame);
        immutable float ownSx = max(0.0f, this.style.transform.scaleX);
        immutable float ownSy = max(0.0f, this.style.transform.scaleY);

        Renderer.renderBounds(renderer, this.style, selfBounds, min(ownSx, ownSy));

        foreach (child; this.children) {
            if (child !is null) {
                child.renderWithParent(renderer, selfBounds, ownSx, ownSy);
            }
        }
    }

    public void renderWithParent(
        SDL_Renderer* renderer,
        ref const ScaledRect parentBounds,
        float parentScaleX,
        float parentScaleY
    ) {
        immutable ScaledRect resolvedBounds = Renderer.resolveChildBounds(
            this.style,
            this.layoutFrame,
            parentBounds,
            parentScaleX,
            parentScaleY,
            false // layoutFrame mutlak koordinat ise false; parent ici goreceli ise true yapin
        );

        immutable float ownSx = max(0.0f, this.style.transform.scaleX);
        immutable float ownSy = max(0.0f, this.style.transform.scaleY);
        immutable float accumSx = parentScaleX * ownSx;
        immutable float accumSy = parentScaleY * ownSy;

        Renderer.renderBounds(renderer, this.style, resolvedBounds, min(accumSx, accumSy));

        foreach (grandChild; this.children) {
            if (grandChild !is null) {
                grandChild.renderWithParent(renderer, resolvedBounds, accumSx, accumSy);
            }
        }
    }



    protected Animation[] animations = [];

    public This createAnimation(this This, V)(Animation delegate(V self) animation)
    if (is(This : V)) {
        assert(this !is null, "createAnimation: 'this' is null");

        V target = cast(V) this;
        assert(target !is null, "createAnimation: cast(V) failed");

        this.animations ~= animation(target);
        return cast(This) this;
    }

    public This createAnimation(this This)(Animation anim) {
        assert(this !is null, "createAnimation: 'this' is null");
        this.animations ~= anim;
        return cast(This) this;
    }

    public void runEachAnimationForEachChild(ulong ticks) {
        foreach (child; this.children) {
            child.runEachAnimationForEachChild(ticks);
        }

        if (this.animations.length == 0) return;

        for (size_t i = 0; i < this.animations.length; ) {
            auto anim = &this.animations[i];
            anim.getValue(ticks);

            if (anim.isFinished) {
                this.animations = this.animations[0 .. i] ~ this.animations[i + 1 .. $];
            } else {
                i++;
            }
        }
    }
}
