module braceui.view.views.group_view;

import std.algorithm.comparison : max;

import braceui.brace_renderer.brace_renderer;
import braceui.style.style;
import braceui.view.view;

import bindbc.sdl;

public class GroupView : View {
    protected View[] children;

    public this(Style style = Style(), View[] children...) {
        this.children = children.dup;
        super(style);
    }

    public override void renderWithContent(SDL_Renderer* renderer) {
        this.render(renderer);
        foreach (child; this.children) {
            if (child !is null) {
                child.renderWithContent(renderer);
            }
        }
    }

    public override void calculateRenderStyleWithContent() {
        this.calculateRenderStyle();
        foreach (child; this.children) {
            if (child !is null) {
                child.calculateRenderStyleWithContent();
            }
        }
    }

    public override void runEachEventWithContent(SDL_Event event) {
        this.eachEvent(event);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEachEventWithContent(event);
            }
        }
    }

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        this.eachFrame(renderer);
        foreach (child; this.children) {
            if (child !is null) {
                child.runEachFrameWithContent(renderer);
            }
        }
    }

    public override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        float cursorX = beginX;
        float cursorY = beginY;

        float contentWidth = 0.0f;
        float contentHeight = 0.0f;
        float gap = this.style.gap;

        bool isFirstChild = true;

        foreach (child; this.children) {
            if (child is null) continue;

            if (!isFirstChild) {
                if (this.style.flexDirection == FLEX_DIRECTION.ROW) {
                    cursorX += gap;
                    contentWidth += gap;
                } else {
                    cursorY += gap;
                    contentHeight += gap;
                }
            }

            Frame childFrame = child.calculateOwnFrame(boxConstraints, cursorX, cursorY);

            float childW = childFrame.width;
            float childH = childFrame.height;

            if (this.style.flexDirection == FLEX_DIRECTION.ROW) {
                contentWidth += childW;
                contentHeight = max(contentHeight, childH);
                cursorX += childW;
            } else {
                contentWidth = max(contentWidth, childW);
                contentHeight += childH;
                cursorY += childH;
            }

            isFirstChild = false;
        }

        return Frame(
            width: contentWidth,
            height: contentHeight,
        );
    }
}