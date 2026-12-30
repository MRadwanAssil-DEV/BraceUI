import braceui;

import std.conv : to;

class PulseButton : GestureDetector {
    private string label;
    private Color bg;
    private void delegate() onClick;

    this(string label, Color bg, void delegate() onClick) {
        this.label = label;
        this.bg = bg;
        this.onClick = onClick;
        super();
    }

    private void animScale(float scale, double ms) {
        this.createAnimation(
            Animation(0.0, 1.0, ms, (t) {
                this.transform(Transform(0.0f, scale, scale, 0.0f, 0.0f));
            }, toDelegate(&easeOutCubic)).start()
        );
    }

    override View content() {
        this
            .backgroundColor(bg)
            .padding(Spacing(12, 22, 12, 22))
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 14))
            .onHoverIn((event, self) => animScale(1.06f, 100.0))
            .onHoverOut((event, self) => animScale(1.0f, 140.0))
            .onPressIn((event, self) => animScale(0.92f, 65.0))
            .onPressOut((event, self) => animScale(1.0f, 110.0))
            .onTap((event, self) {
                if (onClick !is null) onClick();
            });

        return new Label(label, 1.25f, Color.white);
    }
}

@entryPoint
class CounterApp : BraceApplication {
    private Label counterLabel;
    private int count = 0;

    private void setCount(int next) {
        this.count = next;
        counterLabel.setText(this.count.to!string);
        counterLabel.createAnimation(
            Animation(1.25, 1.0, 160.0, (scale) {
                counterLabel.transform(Transform(0.0f, scale, scale, 0.0f, 0.0f));
            }, toDelegate(&easeOutCubic)).start()
        );
    }

    override View content() {
        counterLabel = new Label("0", 4.0f, Color.textPrimaryLight);

        auto row = new GroupView(
            new PulseButton("-", Color.danger, () => setCount(this.count - 1)),
            new PulseButton("Reset", Color.slate, () => setCount(0)),
            new PulseButton("+", Color.primary, () => setCount(this.count + 1))
        )
        .horizontal
        .horizontalGap(12)
        .mainCenter;

        return new GroupView(
            counterLabel,
            row
        )
        .vertical
        .verticalGap(24)
        .stretch
        .mainCenter
        .crossCenter
        .backgroundColor(Color.surfaceLight);
    }
}