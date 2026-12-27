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
        this.stretch.centerBoth.backgroundColor(Color.surfaceLight);
        return new Button().onTap((event, _) {
            ToastOverlay.addToastMessage("Hello", "BraceUI");
        });
    }
}

class ToastMessage : WrapperView {
    string title = "";
    string description;

    this(string title, string description) {
        this.title = title;
        this.description = description;
    }

    override View content() {
        this
            .height(0)
            .transform(Transform(transformX: -500))
            .mainAlignment(MAIN_ALIGNMENT.END)
            .crossAlignment(CROSS_ALIGNMENT.END)
            .createAnimation(Animation(0, 86, 260, (value) {
                this.height(value).updateState();
            }).start())
            .createAnimation(Animation(-500, 0, 460, (value) {
                this.transform(Transform(transformX: value)).updateState();
            }).start());
        return new GroupView(
            new GroupView(
                new LeafView()
                    .percentHeight(100)
                    .width(4)
                    .backgroundColor(Color.greenColor),
                new GroupView(
                    new Label(this.title, 1.4f, Color.black).stretch,
                    new Label(this.title, 1.4f, Color.black).stretch,
                )
                .stretch
            ).stretch(),
            new LeafView()
                .height(2)
                .backgroundColor(Color.orange)
        )
        .vertical
        .margin(vertical: 6, horizontal: 16)
        .horizontalStretch(true)
        .height(64)
        .backgroundColor(Color.cardLight)
        .border(BorderSide(width: 2.0f, Color.borderLight))
        .createAnimation((GroupView self) => Animation(0, 100, 2000, (value) {
            self.children[1].percentWidth(value).updateState();
        }, toDelegate(&easeLinear)).whenFinished({
            this
                .createAnimation(Animation(86, 0, 260, (value) {
                    this.height(value).updateState();
                }).delay(200).start())
                .createAnimation(Animation(0, -500, 460, (value) {
                    this.transform(Transform(transformX: value)).updateState();
                }).whenFinished({
                    ToastOverlay.removeToast(this);
                }).start());
        }).start());
    }
}

class ToastOverlay {
    static GroupView groupViewReference;
    static ToastMessage[] toastMessages;

    static addToastMessage(string title, string description) {
        this.groupViewReference.addChild(new ToastMessage(title, description));
        this.groupViewReference.updateState();
    }

    static removeToast(ToastMessage toastMessage) {
        this.groupViewReference.removeChild(toastMessage);
        this.groupViewReference.updateState();
    }

    public static View content() {
        return new GroupView()
        .stretch
        .paddingBottom(12)
        .mainAlignment(MAIN_ALIGNMENT.END)
        .setReference(groupViewReference);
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