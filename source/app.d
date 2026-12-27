import braceui;

import bindbc.sdl;

class CounterButton : GestureDetector {
    private string labelText;
    private Color baseColor;
    private Color hoverColor;

    this(string labelText, Color baseColor = Color.primary, Color hoverColor = Color.primaryHover) {
        this.labelText = labelText;
        this.baseColor = baseColor;
        this.hoverColor = hoverColor;
        super();
    }

    private void animScale(float to, double ms = 68.0) {
        immutable float from = this.boxStyle.transform.scaleX;
        this.createAnimation(
            Animation(from, to, ms, (v) {
                this.transform(Transform(0.0f, v, v, 0.0f, 0.0f));
            }, toDelegate(&easeInOutCubic)).start()
        );
    }

    private void animBg(Color from, Color to, double ms = 120.0) {
        this.createAnimation(
            Animation(0.0, 1.0, ms, (v) {
                this.backgroundColor(Color.lerp(from, to, v));
                this.markStyleDirty();
            }, toDelegate(&easeInOutCubic)).start()
        );
    }

    public override View content() {
        this
            .backgroundColor(this.baseColor)
            .padding(16, 24)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 16))
            .onHoverIn((event, _) => animBg(this.baseColor, this.hoverColor))
            .onHoverOut((event, _) => animBg(this.hoverColor, this.baseColor))
            .onPressIn((event, _) => animScale(0.92f))
            .onPressOut((event, _) => animScale(1.0f));

        return new Label(this.labelText, 2.0f, Color.surfaceLight);
    }
}

class CounterView : WrapperView {
    private int count = 0;
    private Label countLabel;

    private void setCount(int value) {
        this.count = value;
        if (this.countLabel !is null) {
            import std.conv : to;
            this.countLabel.setText(this.count.to!string);
        }
    }

    public override View content() {
        this
            .stretch
            .centerBoth
            .backgroundColor(Color.surfaceLight);

        return new GroupView(
            new Label("Counter", 2.0f, Color.textSecondaryLight),
            new Label("0", 5.0f, Color.textPrimaryLight)
                .setReference(this.countLabel),
            new GroupView(
                new CounterButton("-", Color.danger, Color.rose)
                    .onTap((event, _) {
                        setCount(this.count - 1);
                    }),
                new CounterButton("Reset", Color.slate, Color.gray600)
                    .onTap((event, _) {
                        setCount(0);
                    }),
                new CounterButton("+", Color.primary, Color.primaryHover)
                    .onTap((event, _) {
                        setCount(this.count + 1);
                    })
            )
            .horizontal
            .horizontalGap(12)
            .mainCenter
            .crossCenter
        )
        .vertical
        .verticalGap(28)
        .mainCenter
        .crossCenter;
    }
}

class Dot : LeafView {
    override void render(SDL_Renderer* renderer, Matrix matrix) {
        super.render(renderer, matrix);
        auto center = matrix.apply(
            boxStyle.frame.beginX + boxStyle.frame.width * 0.5f,
            boxStyle.frame.beginY + boxStyle.frame.height * 0.5f
        );
        SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
        SDL_RenderPoint(renderer, center.x, center.y);
    }
}

void main() {
    new BraceApplication(
        WindowProperties(title: "Counter", width: 480, height: 720),
        new  Dot()
    )
    .runApplication();
}