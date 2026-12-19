import braceui;
import std.conv : to;

class ContentView : View {
    protected float sliderValue = 0;
    private Label valueLabel;

    override View content() {
        return new View(
            new Slider(this.sliderValue, stepSize: 10, onChange: (float value) {
                this.sliderValue = value;
                this.valueLabel.text = to!string(value);
            }),
            new Label(to!string(this.sliderValue))
                .setReference(this.valueLabel)
        );
    }
}

void main() {
    new BraceApplication(new ContentView())
        .size(600, 800)
        .backgroundColor(Color(alpha: 255))
        .runApplication();
}