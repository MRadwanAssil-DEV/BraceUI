module label;

import view;
import bindbc.sdl;
import style;
import renderer;
import std.algorithm.comparison : max, min;
import std.math : isNaN;

class Label : View {
    public string text;
    public Color textColor;
    public bool centered;

    public this(
        string text,
        Color textColor = Color(15, 23, 42, 255),
        bool centered = false
    ) {
        this.text = text;
        this.textColor = textColor;
        this.centered = centered;
        super();
        this.backgroundColor(Color(0, 0, 0, 0));
    }

    override protected void measureLayout() {
        size_t maxLineLen = 0;
        size_t lineCount = 1;
        size_t currentLen = 0;

        foreach (ch; this.text) {
            if (ch == '\n') {
                if (currentLen > maxLineLen) maxLineLen = currentLen;
                currentLen = 0;
                ++lineCount;
            } else {
                ++currentLen;
            }
        }
        if (currentLen > maxLineLen) maxLineLen = currentLen;

        immutable float charW = 8.0f * this.scale;
        immutable float lineH = 8.0f * this.scale;
        immutable float lineGap = (lineCount > 1) ? (2.0f * this.scale) : 0.0f;

        immutable float padW = this.paddingLeft + this.paddingRight;
        immutable float padH = this.paddingTop + this.paddingBottom;

        immutable float measuredW = cast(float) maxLineLen * charW + padW;
        immutable float measuredH = cast(float) lineCount * lineH + cast(float)(lineCount - 1) * lineGap + padH;

        float w = this.style.frame.width.isNaN ? measuredW : this.style.frame.width;
        float h = this.style.frame.height.isNaN ? measuredH : this.style.frame.height;

        if (this.style.frame.minimumWidth >= 0) w = max(w, this.style.frame.minimumWidth);
        if (this.style.frame.minimumHeight >= 0) h = max(h, this.style.frame.minimumHeight);

        this.layoutFrame.width = w;
        this.layoutFrame.height = h;
        this._layoutDirty = false;
        this._subtreeLayoutDirty = false;
    }

    private void drawLabelInRect(
        SDL_Renderer* renderer,
        ref const ScaledRect bounds,
        float effectiveScaleX,
        float effectiveScaleY
    ) {
        immutable float padLeft = this.paddingLeft * effectiveScaleX;
        immutable float padRight = this.paddingRight * effectiveScaleX;
        immutable float padTop = this.paddingTop * effectiveScaleY;
        immutable float padBottom = this.paddingBottom * effectiveScaleY;

        immutable float x = bounds.x + padLeft;
        immutable float y = bounds.y + padTop;
        immutable float innerW = max(0.0f, bounds.width - padLeft - padRight);
        immutable float innerH = max(0.0f, bounds.height - padTop - padBottom);

        immutable float textScale = this.scale * min(effectiveScaleX, effectiveScaleY);

        if (this.centered) {
            Renderer.drawCenteredText(
                renderer,
                this.text,
                x, y,
                innerW,
                innerH,
                this.textColor,
                textScale
            );
        } else {
            Renderer.drawText(renderer, this.text, x, y, this.textColor, textScale);
        }
    }

    override public void eachFrame(SDL_Renderer* renderer) {
        immutable ScaledRect selfBounds = Renderer.getScaledBounds(this.style, this.layoutFrame);
        immutable float ownSx = max(0.0f, this.style.transform.scaleX);
        immutable float ownSy = max(0.0f, this.style.transform.scaleY);

        this.drawLabelInRect(renderer, selfBounds, ownSx, ownSy);

        foreach (child; this.children) {
            if (child !is null) {
                child.eachFrameWithParent(renderer, selfBounds, ownSx, ownSy);
            }
        }
    }

    override public void eachFrameWithParent(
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

        this.drawLabelInRect(renderer, resolvedBounds, accumSx, accumSy);

        foreach (child; this.children) {
            if (child !is null) {
                child.eachFrameWithParent(renderer, resolvedBounds, accumSx, accumSy);
            }
        }
    }
}