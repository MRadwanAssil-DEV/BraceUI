module silicon_ui.views.group_view;

import std.math : PI, abs, cos, floor, isFinite, isNaN, pow, round, sin, exp, sqrt;
import std.algorithm.comparison : max, min, clamp;

import silicon_ui.views.view;

import silicon_ui.style.style;

import silicon_ui.sdl.sdl3_c;

public class GroupView : View {
    public View[] children;

    private struct ChildPlacement {
        View view;
        Frame outerFrame;
        size_t lineIndex;
    }

    private struct LineInfo {
        size_t startIdx;
        size_t endIdx;
        float mainUsed;
        float crossMax;
        float lineBeginMain;
        float lineBeginCross;
    }

    private static bool usesPercent(View child, bool isHorizontal) {
        return !isNaN(isHorizontal ? child.layoutStyle.percentWidth : child.layoutStyle.percentHeight);
    }

    private static bool usesStretch(View child, bool isHorizontal) {
        if (usesPercent(child, isHorizontal)) return false;
        return isHorizontal ? child.layoutStyle.horizontalStretch : child.layoutStyle.verticalStretch;
    }

    public this(View[] children...) {
        super();
        this.children = children.dup;
        foreach (child; this.children) {
            if (child !is null) child.parentReference = this;
        }
    }

    public this(View[] children = null) {
        super();
        this.children = children;
        View[] content = this.content();
        if (content !is null) this.children ~= this.content();
        foreach (child; this.children) {
            if (child !is null) child.parentReference = this;
        }
    }

    protected this(View[] initialChildren, AXIS direction) {
        super();
        this.children = initialChildren.dup;
        View[] content = this.content();
        if (content !is null) this.children ~= content;
        foreach (child; this.children) {
            if (child !is null) child.parentReference = this;
        }
        this.layoutStyle.direction = direction;
    }

    public View[] content() {
        return null;
    }

    public override void runEachAnimationForEachChild(ulong ticks) {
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

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        this.eachFrame(renderer);
        if (this.eachFrameHandler !is null) this.eachFrameHandler(renderer);
        foreach (child; this.children) {
            if (child !is null) child.runEachFrameWithContent(renderer);
        }
    }

    public override void runEachEventWithContent(SDL_Event event) {
        this.eachEvent(event);
        if (this.eachEventHandler !is null) this.eachEventHandler(event);
        foreach (child; this.children) {
            if (child !is null) child.runEachEventWithContent(event);
        }
    }

    public void addChild(View child) {
        if (child is null) return;
        child.parentReference = this;
        if (this.appReference !is null) {
            child.setApplication(this.appReference);
        }
        this.children ~= child;
        this.markLayoutDirty();
    }

    public void removeChild(View child) {
        foreach (i, existing; this.children) {
            if (existing is child) {
                this.children = this.children[0 .. i] ~ this.children[i + 1 .. $];
                child.parentReference = null;
                this.markLayoutDirty();
                return;
            }
        }
    }

    public override void eachChild(scope void delegate(View child) visit) {
        foreach (child; this.children) {
            if (child !is null) visit(child);
        }
    }

    public override Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        View[] ordered;
        foreach (child; this.children) {
            if (child !is null) ordered ~= child;
        }
        if (ordered.length == 0) {
            return Frame(beginX, beginY, 0.0f, 0.0f);
        }

        if (this.layoutStyle.direction == AXIS.STACK) {
            return this.calculateStackFrame(ordered, beginX, beginY, boxConstraints);
        }

        immutable bool isHorizontal = (this.layoutStyle.direction == AXIS.HORIZONTAL);
        immutable float mainGap = isHorizontal ? this.layoutStyle.horizontalGap : this.layoutStyle.verticalGap;
        immutable float crossGap = isHorizontal ? this.layoutStyle.verticalGap : this.layoutStyle.horizontalGap;

        if (this.layoutStyle.reverse) {
            for (size_t i = 0; i < ordered.length / 2; i++) {
                immutable size_t j = ordered.length - 1 - i;
                auto tmp = ordered[i];
                ordered[i] = ordered[j];
                ordered[j] = tmp;
            }
        }

        immutable float mainBudget = isHorizontal ? boxConstraints.maxWidth : boxConstraints.maxHeight;

        float flexShare = float.infinity;
        if (!this.layoutStyle.wrap && mainBudget.isFinite) {
            float fixedMain = mainGap * cast(float)(ordered.length - 1);
            size_t flexCount = 0;
            foreach (child; ordered) {
                if (usesStretch(child, isHorizontal)) {
                    flexCount++;
                    continue;
                }
                immutable Frame probe = child.measure(
                    BoxConstraints(0.0f, 0.0f, boxConstraints.maxWidth, boxConstraints.maxHeight));
                fixedMain += isHorizontal ? probe.width : probe.height;
            }
            if (flexCount > 0) flexShare = max(0.0f, mainBudget - fixedMain) / flexCount;
        }

        ChildPlacement[] placements;
        placements.reserve(ordered.length);

        LineInfo[] lines;

        float cursorMain = isHorizontal ? beginX : beginY;
        float cursorCross = isHorizontal ? beginY : beginX;
        float remainingMain = mainBudget;

        size_t currentLineStart = 0;
        float currentLineMainUsed = 0.0f;
        float currentLineCrossMax = 0.0f;
        float currentLineBeginMain = cursorMain;
        float currentLineBeginCross = cursorCross;

        foreach (i, child; ordered) {
            float gapBefore = (i > currentLineStart) ? mainGap : 0.0f;

            if (this.layoutStyle.wrap && i > currentLineStart && mainBudget.isFinite) {
                immutable Frame probe = child.measure(
                    BoxConstraints(0.0f, 0.0f, boxConstraints.maxWidth, boxConstraints.maxHeight));
                immutable float probeMain = isHorizontal ? probe.width : probe.height;

                if (currentLineMainUsed + gapBefore + probeMain > mainBudget + 0.001f) {
                    lines ~= LineInfo(currentLineStart, i, currentLineMainUsed, currentLineCrossMax,
                        currentLineBeginMain, currentLineBeginCross);

                    cursorCross += currentLineCrossMax + crossGap;
                    cursorMain = isHorizontal ? beginX : beginY;
                    remainingMain = mainBudget;

                    currentLineStart = i;
                    currentLineMainUsed = 0.0f;
                    currentLineCrossMax = 0.0f;
                    currentLineBeginMain = cursorMain;
                    currentLineBeginCross = cursorCross;
                    gapBefore = 0.0f;
                }
            }

            float childMinW = 0.0f;
            float childMinH = 0.0f;

            immutable bool isFlex = flexShare.isFinite && usesStretch(child, isHorizontal);
            immutable bool isPercent = mainBudget.isFinite && usesPercent(child, isHorizontal);
            immutable float available = isPercent ? mainBudget
                : isFlex ? flexShare
                : (remainingMain.isFinite ? max(0.0f, remainingMain - gapBefore) : float.infinity);
            immutable float childMaxW = isHorizontal ? available : boxConstraints.maxWidth;
            immutable float childMaxH = isHorizontal ? boxConstraints.maxHeight : available;

            if (!this.layoutStyle.wrap && this.layoutStyle.crossAlignment == CROSS_ALIGNMENT.STRETCH) {
                if (isHorizontal && boxConstraints.maxHeight.isFinite
                    && isNaN(child.layoutStyle.height) && isNaN(child.layoutStyle.percentHeight)) {
                    childMinH = boxConstraints.maxHeight;
                } else if (!isHorizontal && boxConstraints.maxWidth.isFinite
                    && isNaN(child.layoutStyle.width) && isNaN(child.layoutStyle.percentWidth)) {
                    childMinW = boxConstraints.maxWidth;
                }
            }

            immutable float childBeginX = isHorizontal ? (cursorMain + gapBefore) : cursorCross;
            immutable float childBeginY = isHorizontal ? cursorCross : (cursorMain + gapBefore);

            immutable Frame childFrame = child.calculateOwnFrame(
                childBeginX,
                childBeginY,
                BoxConstraints(childMinW, childMinH, childMaxW, childMaxH));

            immutable float childMainSize = isHorizontal ? childFrame.width : childFrame.height;
            immutable float childCrossSize = isHorizontal ? childFrame.height : childFrame.width;

            placements ~= ChildPlacement(child, childFrame, lines.length);

            cursorMain = (isHorizontal ? childBeginX : childBeginY) + childMainSize;
            currentLineMainUsed = cursorMain - currentLineBeginMain;
            currentLineCrossMax = max(currentLineCrossMax, childCrossSize);

            if (remainingMain.isFinite) {
                remainingMain = max(0.0f, remainingMain - (gapBefore + childMainSize));
            }
        }

        lines ~= LineInfo(currentLineStart, ordered.length, currentLineMainUsed, currentLineCrossMax,
            currentLineBeginMain, currentLineBeginCross);

        float maxGroupMain = 0.0f;
        foreach (ref line; lines) {
            maxGroupMain = max(maxGroupMain, line.mainUsed);
        }

        immutable float maxGroupCross =
            (lines[$ - 1].lineBeginCross - (isHorizontal ? beginY : beginX)) + lines[$ - 1].crossMax;

        float finalW = isHorizontal ? maxGroupMain : maxGroupCross;
        float finalH = isHorizontal ? maxGroupCross : maxGroupMain;

        finalW = max(finalW, boxConstraints.minWidth);
        finalH = max(finalH, boxConstraints.minHeight);

        applyLineAlignments(
            placements,
            lines,
            isHorizontal,
            crossGap,
            isHorizontal ? finalW : finalH,
            isHorizontal ? finalH : finalW,
            isHorizontal ? beginX : beginY,
            isHorizontal ? beginY : beginX);

        return Frame(beginX, beginY, finalW, finalH);
    }

    private void applyLineAlignments(
        ChildPlacement[] placements,
        LineInfo[] lines,
        bool isHorizontal,
        float crossGap,
        float groupMainSize,
        float groupCrossSize,
        float groupBeginMain,
        float groupBeginCross
    ) {
        if (lines.length == 0) return;

        float totalLinesCross = 0.0f;
        foreach (i, line; lines) {
            totalLinesCross += line.crossMax;
            if (i + 1 < lines.length) totalLinesCross += crossGap;
        }
        immutable float crossFreeTotal = max(0.0f, groupCrossSize - totalLinesCross);

        float lineCrossShift = 0.0f;
        if (lines.length > 1) {
            final switch (this.layoutStyle.crossAlignment) {
                case CROSS_ALIGNMENT.START:
                case CROSS_ALIGNMENT.STRETCH:
                    break;
                case CROSS_ALIGNMENT.CENTER:
                    lineCrossShift = crossFreeTotal * 0.5f;
                    break;
                case CROSS_ALIGNMENT.END:
                    lineCrossShift = crossFreeTotal;
                    break;
            }
        }

        foreach (line; lines) {
            immutable size_t n = line.endIdx - line.startIdx;
            if (n == 0) continue;

            immutable float freeMain = max(0.0f, groupMainSize - line.mainUsed);

            float mainOffset = 0.0f;
            float extraBetween = 0.0f;

            final switch (this.layoutStyle.mainAlignment) {
                case MAIN_ALIGNMENT.START:
                    break;
                case MAIN_ALIGNMENT.CENTER:
                    mainOffset = freeMain * 0.5f;
                    break;
                case MAIN_ALIGNMENT.END:
                    mainOffset = freeMain;
                    break;
                case MAIN_ALIGNMENT.SPACE_BETWEEN:
                    if (n > 1) extraBetween = freeMain / cast(float)(n - 1);
                    else mainOffset = freeMain * 0.5f;
                    break;
                case MAIN_ALIGNMENT.SPACE_AROUND:
                    extraBetween = freeMain / cast(float)n;
                    mainOffset = extraBetween * 0.5f;
                    break;
                case MAIN_ALIGNMENT.SPACE_EVENLY:
                    extraBetween = freeMain / cast(float)(n + 1);
                    mainOffset = extraBetween;
                    break;
            }

            float accumMain = mainOffset;
            for (size_t i = line.startIdx; i < line.endIdx; i++) {
                auto p = placements[i];
                immutable float childCross = isHorizontal ? p.outerFrame.height : p.outerFrame.width;
                immutable float crossOffset = lineCrossShift + computeSingleLineCrossOffset(
                    lines.length == 1 ? groupCrossSize : line.crossMax, childCross);

                p.view.move(
                    isHorizontal ? accumMain : crossOffset,
                    isHorizontal ? crossOffset : accumMain);
                accumMain += extraBetween;
            }
        }
    }

    private Frame calculateStackFrame(View[] ordered, float beginX, float beginY, BoxConstraints boxConstraints) {
        immutable bool stretched = this.layoutStyle.crossAlignment == CROSS_ALIGNMENT.STRETCH;
        Frame[] frames;
        frames.reserve(ordered.length);

        float finalW = boxConstraints.minWidth;
        float finalH = boxConstraints.minHeight;

        foreach (child; ordered) {
            float childMinW = 0.0f;
            float childMinH = 0.0f;

            if (stretched && boxConstraints.maxWidth.isFinite
                && isNaN(child.layoutStyle.width) && isNaN(child.layoutStyle.percentWidth)) {
                childMinW = boxConstraints.maxWidth;
            }
            if (stretched && boxConstraints.maxHeight.isFinite
                && isNaN(child.layoutStyle.height) && isNaN(child.layoutStyle.percentHeight)) {
                childMinH = boxConstraints.maxHeight;
            }

            immutable Frame childFrame = child.calculateOwnFrame(beginX, beginY,
                BoxConstraints(childMinW, childMinH, boxConstraints.maxWidth, boxConstraints.maxHeight));

            frames ~= childFrame;
            finalW = max(finalW, childFrame.width);
            finalH = max(finalH, childFrame.height);
        }

        foreach (i, child; ordered) {
            child.move(
                this.computeSingleLineCrossOffset(finalW, frames[i].width),
                this.computeStackMainOffset(finalH, frames[i].height));
        }

        return Frame(beginX, beginY, finalW, finalH);
    }

    private float computeStackMainOffset(float groupSize, float childSize) const {
        immutable float free = max(0.0f, groupSize - childSize);
        final switch (this.layoutStyle.mainAlignment) {
            case MAIN_ALIGNMENT.START:
                return 0.0f;
            case MAIN_ALIGNMENT.CENTER:
            case MAIN_ALIGNMENT.SPACE_BETWEEN:
            case MAIN_ALIGNMENT.SPACE_AROUND:
            case MAIN_ALIGNMENT.SPACE_EVENLY:
                return free * 0.5f;
            case MAIN_ALIGNMENT.END:
                return free;
        }
    }

    private float computeSingleLineCrossOffset(float groupCrossSize, float childCrossSize) {
        immutable float freeCross = max(0.0f, groupCrossSize - childCrossSize);
        final switch (this.layoutStyle.crossAlignment) {
            case CROSS_ALIGNMENT.START:
            case CROSS_ALIGNMENT.STRETCH:
                return 0.0f;
            case CROSS_ALIGNMENT.CENTER:
                return freeCross * 0.5f;
            case CROSS_ALIGNMENT.END:
                return freeCross;
        }
    }
}
