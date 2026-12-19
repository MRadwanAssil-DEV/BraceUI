import view;
import bindbc.sdl;
import style;
import renderer;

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

    override public void eachFrame(SDL_Renderer* renderer) {
        immutable float x = this.beginX + this.transformX;
        immutable float y = this.beginY + this.transformY;
        if (this.centered) {
            Renderer.drawCenteredText(
                renderer,
                this.text,
                x, y,
                this.computedWidth,
                this.computedHeight,
                this.textColor,
                this.scale
            );
        } else {
            Renderer.drawText(renderer, this.text, x, y, this.textColor, this.scale);
        }
    }
}
