import braceui;

import std.conv : to;

class PulseButton : GestureDetector {
    private string label;
    private Color bg;

    alias onTap = GestureDetector.onTap;

    this(string label, Color bg) {
        this.label = label;
        this.bg = bg;
        super();
    }

    private void animScale(float scale, double ms) {
        this.createAnimation(
            Animation(0.0, 1.0, ms, (t) {
                this.transform(Transform(0.0f, scale, scale, 0.0f, 0.0f));
            }, toDelegate(&easeOutCubic)).start()
        );
    }

    override void onHoverIn(PointerEvent event) {
        animScale(1.06f, 100.0);
    }

    override void onHoverOut(PointerEvent event) {
        animScale(1.0f, 140.0);
    }

    override void onPressIn(PointerEvent event) {
        animScale(0.92f, 65.0);
    }

    override void onPressOut(PointerEvent event) {
        animScale(1.0f, 110.0);
    }

    override View content() {
        this
            .backgroundColor(bg)
            .padding(Spacing(12, 22, 12, 22))
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 14));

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
        return new GroupView(
            new Label("0", 4.0f, Color.textPrimaryLight),
            new GroupView(
                new PulseButton("-", Color.danger)
                    .onTap((event, self) => setCount(this.count - 1)),
                new PulseButton("Reset", Color.slate)
                    .onTap((event, self) => setCount(0)),
                new PulseButton("+", Color.primary)
                   .onTap((event, self) => setCount(this.count + 1))
            )
            .horizontal
            .horizontalGap(12)
            .mainCenter
        )
        .vertical
        .verticalGap(24)
        .stretch
        .mainCenter
        .crossCenter
        .backgroundColor(Color.surfaceLight);
    }
}