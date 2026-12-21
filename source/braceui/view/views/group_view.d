module braceui.view.views.group_view;

import std.algorithm.comparison : clamp;
import std.math : isNaN;

import braceui.view.view;
import braceui.style.style;

public class GroupView : View {
    protected View[] children;

    public override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        this.style.frame.beginX = beginX;
        this.style.frame.beginY = beginY;

        float contentWidth = 0.0f;
        float contentHeight = 0.0f;

        float paddingAll = !isNaN(this.style.padding.all) ? this.style.padding.all : 0.0f;
        float marginAll = !isNaN(this.style.margin.all) ? this.style.margin.all : 0.0f;

        float cursorX = beginX + paddingAll;
        float cursorY = beginY + paddingAll;

        float childMaxWidth = !isNaN(this.style.frame.width)
            ? (this.style.frame.width - paddingAll > 0.0f ? this.style.frame.width - paddingAll : 0.0f)
            : (!isNaN(boxConstraints.maxWidth)
                ? (boxConstraints.maxWidth - paddingAll - marginAll > 0.0f
                ? boxConstraints.maxWidth - paddingAll - marginAll : 0.0f)
                : float.infinity);

        float childMaxHeight = !isNaN(this.style.frame.height)
            ? (this.style.frame.height - paddingAll > 0.0f ? this.style.frame.height - paddingAll : 0.0f)
            : (!isNaN(boxConstraints.maxHeight)
                ? (boxConstraints.maxHeight - paddingAll - marginAll > 0.0f
                ? boxConstraints.maxHeight - paddingAll - marginAll : 0.0f)
                : float.infinity);

        BoxConstraints childConstraints = BoxConstraints(
            boxConstraints.minWidth,
            boxConstraints.minHeight,
            childMaxWidth,
            childMaxHeight
        );

        foreach (child; children) {
            if (child is null) continue;

            child.style.frame.beginX = cursorX;
            child.style.frame.beginY = cursorY;

            Frame childFrame = child.calculateOwnFrame(childConstraints);
            float childW = !isNaN(childFrame.width) ? childFrame.width : 0.0f;
            float childH = !isNaN(childFrame.height) ? childFrame.height : 0.0f;

            if (this.style.flexDirection == FLEX_DIRECTION.ROW) {
                contentWidth += childW;
                contentHeight = contentHeight > childH ? contentHeight : childH;
                cursorX += childW;
            } else {
                contentWidth = contentWidth > childW ? contentWidth : childW;
                contentHeight += childH;
                cursorY += childH;
            }
        }

        Frame result;
        result.beginX = beginX;
        result.beginY = beginY;
        result.width = contentWidth;
        result.height = contentHeight;
        return result;
    }
}