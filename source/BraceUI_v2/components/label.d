import view;
import bindbc.sdl;
import style;
import renderer;
import std.algorithm.comparison : max, min;
import std.math : isNaN;

class Label : View {
    public string text;
    public Color textColor;
    public float scale;
    public bool centered;

    public this(
        string text,
        Color textColor = Color(15, 23, 42, 255),
        float scale = 1.25f,
        bool centered = false
    ) {
        this.text = text;
        this.textColor = textColor;
        this.scale = scale;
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

    override public void eachFrame(SDL_Renderer* renderer) {
        immutable float x = this.beginX + this.transformX + this.paddingLeft;
        immutable float y = this.beginY + this.transformY + this.paddingTop;
        immutable float innerW = max(0.0f, this.computedWidth - this.paddingLeft - this.paddingRight);
        immutable float innerH = max(0.0f, this.computedHeight - this.paddingTop - this.paddingBottom);

        if (this.centered) {
            Renderer.drawCenteredText(
                renderer,
                this.text,
                x, y,
                innerW,
                innerH,
                this.textColor,
                this.scale
            );
        } else {
            Renderer.drawText(renderer, this.text, x, y, this.textColor, this.scale);
        }
    }
}