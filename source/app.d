import braceui;

class Button : GestureDetector {
    private void animScale(float to, double ms = 68.0) {
        immutable float from = this.boxStyle.transform.scaleX;
        this.createAnimation(
            Animation(from, to, ms, (v) {
                this.transform(Transform(0.0f, v, v, 0.0f, 0.0f));
                this.updateStyles();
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
            .backgroundColor(Color.primary)
            .padding(Spacing(24, 32, 24, 32))
            .cornerRadius(CornerRadius(CORNER_RADIUS_TYPE.SQUIRCLE, 24, 24, 24, 24))
            .onHoverIn((event, _) => animBg(Color.primary, Color.primaryHover))
            .onHoverOut((event, _) => animBg(Color.primaryHover, Color.primary))
            .onPressIn((event, _) => animScale(0.9f))
            .onPressOut((event, _) => animScale(1.0f));

        return new Label("Hello, BraceUI", 2.0f, Color.surfaceLight);
    }
}

class ContentView : WrapperView {
    override View content() {
        this.stretch.centerBoth;
        return new Button().onTap((event, _) {
            this.backgroundColor(Color.greenColor);
            this.updateState();
        });
    }
}

class ToastOverlay {
    public static View content() {
        return new GroupView(
            
        );
    }
}

void main() {
    new BraceApplication(
        WindowProperties(title: "BraceUI", width: 480, height: 720),
        new ContentView(),
        [ToastOverlay.content()]
    )
    .runApplication();
}