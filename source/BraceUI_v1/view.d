import style;
import renderer;
import bindbc.sdl;
import std.stdio;
import std.algorithm : max, min, clamp;
import node_element;

class View : NodeElement {
    View setReference(ref View view) {
        view = this;
        return this;
    }

    override View mySelf() {
        return this;
    }

    View content() {
        return null;
    }

    void eachFrame() {
        return;
    }

    void eachEvent(SDL_Event event) {
        return;
    }

    void mountChildAndUnMountChild() {
        View[] nextChildren;
        foreach (idx, child; children) {
            if (!child.isMounted) {
                unMountedChildren ~= UnMountedChild(child, idx);
            } else {
                nextChildren ~= child;
            }
        }
        children = nextChildren;

        UnMountedChild[] nextUnmounted;
        foreach (entry; unMountedChildren) {
            if (entry.view.isMounted) {
                if (entry.index <= children.length) {
                    children = children[0 .. entry.index] ~ entry.view ~ children[entry.index .. $];
                } else {
                    children ~= entry.view;
                }
            } else {
                nextUnmounted ~= entry;
            }
        }
        unMountedChildren = nextUnmounted;
    }

    void runEventHandler(SDL_Event event) {
        if (this is null) {
            return;
        }
        this.eachEvent(event);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEventHandler(event);
            }
        }
    }

    void setState(void delegate() callback) {
        callback();
        this.markDirty();
    }

    public this() {
        if (auto child = this.content()) {
            this.children ~= child;
        }
    }

    private static float applyMinMax(float val, float minVal, float maxVal) {
        float res = max(0.0f, val);
        if (minVal > 0.0f) {
            res = max(res, minVal);
        }
        if (maxVal >= 0.0f) {
            res = min(res, maxVal);
        }
        return res;
    }

    private float resolveOwnWidth(float contentW) {
        immutable float baseW = (this.style.frame.specWidth > 0.0f)
            ? this.style.frame.specWidth
            : contentW;
        return applyMinMax(baseW, this.style.frame.minWidth, this.style.frame.maxWidth);
    }

    private float resolveOwnHeight(float contentH) {
        immutable float baseH = (this.style.frame.specHeight > 0.0f)
            ? this.style.frame.specHeight
            : contentH;
        return applyMinMax(baseH, this.style.frame.minHeight, this.style.frame.maxHeight);
    }

    void calculateLayout() {
        this.mountChildAndUnMountChild();
        calculateLayoutAt(this.style.frame.offsetX, this.style.frame.offsetY);
    }

    void calculateLayoutAt(float originX, float originY) {
        this.clearDirt();
        this.style.frame.startX = originX;
        this.style.frame.startY = originY;

        immutable bool isRow = (this.style.flexDirection == FLEX_DIRECTION.ROW ||
            this.style.flexDirection == FLEX_DIRECTION.ROW_REVERSE);
        immutable bool isReverse = (this.style.flexDirection == FLEX_DIRECTION.ROW_REVERSE ||
            this.style.flexDirection == FLEX_DIRECTION.COLUMN_REVERSE);

        immutable float paddingX = this.style.padding.left + this.style.padding.right;
        immutable float paddingY = this.style.padding.top + this.style.padding.bottom;
        immutable float innerStartX = originX + this.style.padding.left;
        immutable float innerStartY = originY + this.style.padding.top;

        View[] flowChildren;
        View[] absChildren;
        flowChildren.reserve(this.children.length);
        absChildren.reserve(this.children.length);

        foreach (child; this.children) {
            if (child is null) {
                continue;
            }
            if (child.style.position == POSITION_TYPE.ABSOLUTE) {
                absChildren ~= child;
            } else {
                flowChildren ~= child;
            }
        }

        float[] childW = new float[flowChildren.length];
        float[] childH = new float[flowChildren.length];

        float totalMain = 0.0f;
        float maxCross = 0.0f;

        foreach (i, child; flowChildren) {
            child.calculateLayoutAt(0.0f, 0.0f);
            childW[i] = child.style.frame.width;
            childH[i] = child.style.frame.height;

            float mainOuter = isRow
                ? (child.style.margin.left + childW[i] + child.style.margin.right)
                : (child.style.margin.top + childH[i] + child.style.margin.bottom);

            float crossOuter = isRow
                ? (child.style.margin.top + childH[i] + child.style.margin.bottom)
                : (child.style.margin.left + childW[i] + child.style.margin.right);

            if (i > 0) {
                totalMain += isRow ? this.style.gap.column : this.style.gap.row;
            }
            totalMain += mainOuter;
            maxCross = max(maxCross, crossOuter);
        }

        float naturalW = isRow ? (totalMain + paddingX) : (maxCross + paddingX);
        float naturalH = isRow ? (maxCross + paddingY) : (totalMain + paddingY);

        float finalW = resolveOwnWidth(naturalW);
        float finalH = resolveOwnHeight(naturalH);

        this.style.frame.width = finalW;
        this.style.frame.height = finalH;

        immutable size_t count = flowChildren.length;
        if (count > 0) {
            immutable float availMain = isRow
                ? max(0.0f, finalW - paddingX)
                : max(0.0f, finalH - paddingY);
            immutable float availCross = isRow
                ? max(0.0f, finalH - paddingY)
                : max(0.0f, finalW - paddingX);

            immutable float baseGap = isRow ? this.style.gap.column : this.style.gap.row;
            immutable float totalGap = (count > 1) ? (baseGap * cast(float)(count - 1)) : 0.0f;

            float currentMainSum = 0.0f;
            foreach (i, child; flowChildren) {
                currentMainSum += isRow
                    ? (child.style.margin.left + childW[i] + child.style.margin.right)
                    : (child.style.margin.top + childH[i] + child.style.margin.bottom);
            }
            currentMainSum += totalGap;

            float deltaMain = availMain - currentMainSum;

            if (deltaMain > 0.0f) {
                float totalGrow = 0.0f;
                foreach (child; flowChildren) {
                    if (child.style.flexGrow > 0.0f) {
                        totalGrow += child.style.flexGrow;
                    }
                }
                if (totalGrow > 0.0f) {
                    foreach (i, child; flowChildren) {
                        if (child.style.flexGrow <= 0.0f) {
                            continue;
                        }
                        float add = deltaMain * (child.style.flexGrow / totalGrow);
                        if (isRow) {
                            childW[i] = applyMinMax(childW[i] + add, child.style.frame.minWidth, child.style.frame.maxWidth);
                        } else {
                            childH[i] = applyMinMax(childH[i] + add, child.style.frame.minHeight, child.style.frame.maxHeight);
                        }
                    }
                }
            } else if (deltaMain < 0.0f) {
                float shrinkNeed = -deltaMain;
                float totalShrinkWeight = 0.0f;
                foreach (i, child; flowChildren) {
                    if (child.style.flexShrink > 0.0f) {
                        float baseMain = isRow ? childW[i] : childH[i];
                        totalShrinkWeight += child.style.flexShrink * max(1.0f, baseMain);
                    }
                }
                if (totalShrinkWeight > 0.0f) {
                    foreach (i, child; flowChildren) {
                        if (child.style.flexShrink <= 0.0f) {
                            continue;
                        }
                        float baseMain = isRow ? childW[i] : childH[i];
                        float weight = child.style.flexShrink * max(1.0f, baseMain);
                        float sub = shrinkNeed * (weight / totalShrinkWeight);
                        if (isRow) {
                            childW[i] = applyMinMax(childW[i] - sub, child.style.frame.minWidth, child.style.frame.maxWidth);
                        } else {
                            childH[i] = applyMinMax(childH[i] - sub, child.style.frame.minHeight, child.style.frame.maxHeight);
                        }
                    }
                }
            }

            float finalMainSum = totalGap;
            foreach (i, child; flowChildren) {
                finalMainSum += isRow
                    ? (child.style.margin.left + childW[i] + child.style.margin.right)
                    : (child.style.margin.top + childH[i] + child.style.margin.bottom);
            }

            float freeMain = max(0.0f, availMain - finalMainSum);
            float mainOffset = 0.0f;
            float extraGap = 0.0f;

            final switch (this.style.justifyContent) {
                case JUSTIFY_CONTENT.FLEX_START:
                    break;

                case JUSTIFY_CONTENT.CENTER:
                    mainOffset = freeMain * 0.5f;
                    break;

                case JUSTIFY_CONTENT.FLEX_END:
                    mainOffset = freeMain;
                    break;

                case JUSTIFY_CONTENT.SPACE_BETWEEN:
                    if (count > 1) {
                        extraGap = freeMain / cast(float)(count - 1);
                    } else {
                        mainOffset = freeMain * 0.5f;
                    }
                    break;

                case JUSTIFY_CONTENT.SPACE_AROUND:
                    extraGap = freeMain / cast(float)count;
                    mainOffset = extraGap * 0.5f;
                    break;

                case JUSTIFY_CONTENT.SPACE_EVENLY:
                    extraGap = freeMain / cast(float)(count + 1);
                    mainOffset = extraGap;
                    break;
            }

            float posMain = isReverse ? (availMain - mainOffset) : mainOffset;

            foreach (idx, child; flowChildren) {
                float w = childW[idx];
                float h = childH[idx];

                float x = 0.0f;
                float y = 0.0f;

                if (isRow) {
                    final switch (this.style.alignItems) {
                        case ALIGN_ITEMS.STRETCH:
                            if (child.style.frame.specHeight <= 0.0f) {
                                float targetH = availCross - child.style.margin.top - child.style.margin.bottom;
                                h = applyMinMax(targetH, child.style.frame.minHeight, child.style.frame.maxHeight);
                            }
                            y = innerStartY + child.style.margin.top;
                            break;

                        case ALIGN_ITEMS.FLEX_START:
                        case ALIGN_ITEMS.BASELINE:
                            y = innerStartY + child.style.margin.top;
                            break;

                        case ALIGN_ITEMS.CENTER:
                            float freeCross = availCross - (child.style.margin.top + h + child.style.margin.bottom);
                            y = innerStartY + child.style.margin.top + freeCross * 0.5f;
                            break;

                        case ALIGN_ITEMS.FLEX_END:
                            float freeCross = availCross - (child.style.margin.top + h + child.style.margin.bottom);
                            y = innerStartY + child.style.margin.top + freeCross;
                            break;
                    }

                    float outerW = child.style.margin.left + w + child.style.margin.right;
                    if (idx > 0) {
                        float step = baseGap + extraGap;
                        posMain += isReverse ? -step : step;
                    }
                    if (isReverse) {
                        posMain -= outerW;
                    }
                    x = innerStartX + posMain + child.style.margin.left;
                    if (!isReverse) {
                        posMain += outerW;
                    }
                } else {
                    final switch (this.style.alignItems) {
                        case ALIGN_ITEMS.STRETCH:
                            if (child.style.frame.specWidth <= 0.0f) {
                                float targetW = availCross - child.style.margin.left - child.style.margin.right;
                                w = applyMinMax(targetW, child.style.frame.minWidth, child.style.frame.maxWidth);
                            }
                            x = innerStartX + child.style.margin.left;
                            break;

                        case ALIGN_ITEMS.FLEX_START:
                        case ALIGN_ITEMS.BASELINE:
                            x = innerStartX + child.style.margin.left;
                            break;

                        case ALIGN_ITEMS.CENTER:
                            float freeCross = availCross - (child.style.margin.left + w + child.style.margin.right);
                            x = innerStartX + child.style.margin.left + freeCross * 0.5f;
                            break;

                        case ALIGN_ITEMS.FLEX_END:
                            float freeCross = availCross - (child.style.margin.left + w + child.style.margin.right);
                            x = innerStartX + child.style.margin.left + freeCross;
                            break;
                    }

                    float outerH = child.style.margin.top + h + child.style.margin.bottom;
                    if (idx > 0) {
                        float step = baseGap + extraGap;
                        posMain += isReverse ? -step : step;
                    }
                    if (isReverse) {
                        posMain -= outerH;
                    }
                    y = innerStartY + posMain + child.style.margin.top;
                    if (!isReverse) {
                        posMain += outerH;
                    }
                }

                child.style.frame.width = w;
                child.style.frame.height = h;
                child.calculateLayoutAt(x, y);
            }
        }

        foreach (absChild; absChildren) {
            absChild.calculateLayoutAt(0.0f, 0.0f);
            float aw = absChild.resolveOwnWidth(absChild.style.frame.width);
            float ah = absChild.resolveOwnHeight(absChild.style.frame.height);
            absChild.style.frame.width = aw;
            absChild.style.frame.height = ah;
            float ax = innerStartX + absChild.style.frame.offsetX + absChild.style.margin.left;
            float ay = innerStartY + absChild.style.frame.offsetY + absChild.style.margin.top;
            absChild.calculateLayoutAt(ax, ay);
        }
    }

    void render(SDL_Renderer* renderer) {
        this.eachFrame();

        if (this.isLayoutDirty) {
            this.calculateLayout();
        }

        Renderer.renderBaseStyle(renderer, this.style);
        foreach (child; this.children) {
            if (child !is null) {
                child.render(renderer);
            }
        }
    }
}