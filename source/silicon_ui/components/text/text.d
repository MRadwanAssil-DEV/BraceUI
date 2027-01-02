module silicon_ui.components.text.text;

import std.algorithm.comparison : max;

import silicon_ui.renderer.silicon_renderer;
import silicon_ui.style.style;
import silicon_ui.views.leaf_view;
import silicon_ui.sdl.sdl3_c;

public class Text : LeafView {
    private string text;
    private Color textColor;
    private string textFontPath;
    private float textFontSize = 16.0f;
    private int textFontWeight = 400;
    private float textLetterSpacing = 0.0f;
    private float textLineHeight = 0.0f;

    public this(string text = "", Color textColor = Color.textPrimaryLight) {
        super();
        this.text = text;
        this.textFontPath = defaultTTFFontPath();
        this.textFontSize = max(1.0f, 16.0f);
        this.textColor = textColor;
        this.layoutStyle.wrap = true;
    }

    public override Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        auto measured = this.siliconRenderer.calculateText(this.text, this.textFontPath,
            this.textFontSize, this.textFontWeight, this.textLetterSpacing, this.textLineHeight,
            this.layoutStyle.wrap, boxConstraints.maxWidth, this.textColor);
        return Frame(beginX, beginY, measured.width, measured.height);
    }

    public override void calculateRendererBoxStyle() {
        super.calculateRendererBoxStyle();
        const float maxWidth = max(0.0f, this.boxStyle.frame.width
            - max(0.0f, this.layoutStyle.padding.left) - max(0.0f, this.layoutStyle.padding.right));
        this.siliconRenderer.calculateText(this.text, this.textFontPath,
            this.textFontSize, this.textFontWeight, this.textLetterSpacing, this.textLineHeight,
            this.layoutStyle.wrap, maxWidth, this.textColor);
    }

    private void invalidateTextStyle() {
        this.markStyleDirty();
        this.markLayoutDirty();
    }

    public override @property bool wrap() const @safe @nogc pure nothrow {
        return this.layoutStyle.wrap;
    }

    public @property This wrap(this This)(bool value) {
        if (value == this.layoutStyle.wrap) return cast(This)this;
        this.layoutStyle.wrap = value;
        this.invalidateTextStyle();
        return cast(This)this;
    }

    public @property string fontPath() const @trusted @nogc pure nothrow {
        return this.textFontPath;
    }

    public @property This fontPath(this This)(string value) {
        if (value == this.textFontPath) return cast(This)this;
        this.textFontPath = value;
        return cast(This)this;
    }

    public @property float fontSize() const @safe @nogc pure nothrow {
        return this.textFontSize;
    }

    public @property This fontSize(this This)(float value) {
        value = max(1.0f, value);
        if (value == this.textFontSize) return cast(This)this;
        this.textFontSize = value;
        return cast(This)this;
    }

    public @property int fontWeight() const @safe @nogc pure nothrow {
        return this.textFontWeight;
    }

    public @property This fontWeight(this This)(int value) {
        value = clamp(value, 100, 900);
        if (value == this.textFontWeight) return cast(This)this;
        this.textFontWeight = value;
        this.invalidateTextStyle();
        return cast(This)this;
    }

    public @property Color fontColor() const @safe @nogc pure nothrow {
        return this.textColor;
    }

    public @property This fontColor(this This)(Color color) {
        if (color == this.textColor) return cast(This)this;
        this.textColor = color;
        this.invalidateTextStyle();
        return cast(This)this;
    }

    public @property float letterSpacing() const @safe @nogc pure nothrow {
        return this.textLetterSpacing;
    }

    public @property This letterSpacing(this This)(float value) {
        if (value == this.textLetterSpacing) return cast(This)this;
        this.textLetterSpacing = value;
        this.invalidateTextStyle();
        return cast(This)this;
    }

    public @property float lineHeight() const @safe @nogc pure nothrow {
        return this.textLineHeight;
    }

    public @property This lineHeight(this This)(float value) {
        if (value < 0.0f) value = 0.0f;
        if (value == this.textLineHeight) return cast(This)this;
        this.textLineHeight = value;
        this.invalidateTextStyle();
        return cast(This)this;
    }

    public This setText(this This)(string value) {
        This self = cast(This) this;
        if (value == this.text) return self;
        self.text = value;
        self.markStyleDirty();
        self.markLayoutDirty();
        return self;
    }

    public string getText() {
        return this.text;
    }

    public override void render(SDL_Renderer* renderer, Matrix matrix, float opacity = 1.0f) {
        super.render(renderer, matrix, opacity);
        this.siliconRenderer.renderText(renderer, this.boxStyle, matrix, opacity, this.activeClipShapes);
    }
}
