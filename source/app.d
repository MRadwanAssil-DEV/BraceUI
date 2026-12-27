import braceui;

View appBar(string title) {
    return new GroupView(
        new GestureDetector()
            .size(30, 30)
            .cornerRadius(CornerRadius(CORNER_RADIUS_TYPE.CIRCLE))
            .backgroundColor(Color.gray300.withAlpha(100))
            .centerBoth()
            .onTap((event, self) {
                Drawer.toggle();
            }),
        new Label(title, 1.7f, Color.surfaceLight),
        new LeafView().size(30, 30),
    )
    .horizontal
    .mainAlignment(MAIN_ALIGNMENT.SPACE_BETWEEN)
    .crossAlignment(CROSS_ALIGNMENT.CENTER)
    .percentWidth(100)
    .padding(horizontal: 18, vertical: 0)
    .height(64)
    .cornerRadius(CornerRadius(CORNER_RADIUS_TYPE.SQUIRCLE, 0, 0, 12, 12))
    .backgroundColor(Color.redColor);
}

class ContentView : GroupView {
    override View[] content() {
        this
            .stretch()
            .backgroundColor(Color.surfaceLight);
        return [
            appBar("Hello, BraceUI")
        ];
    }
}

class CloseButton : GestureDetector {
    override void onPressOut(PointerEvent events) {
        Drawer.toggle();
    }

    override View content() {
        this
            .size(34, 34)
            .cornerRadius(CornerRadius(CORNER_RADIUS_TYPE.CIRCLE))
            .backgroundColor(Color.gray300.withAlpha(100))
            .centerBoth();
        return new Label("x", 1.0f, Color.black);
    }
}

class Drawer {
    static bool isOpen = false;
    private static WrapperView drawerReference;

    static void toggle() {
        if (isOpen) {
            drawerReference.parentReference.pointerEvents(POINTER_EVENTS.NONE);
            drawerReference.createAnimation(Animation(drawerReference.boxStyle.transform.transformX, -250, 240, (value) {
                drawerReference.transform(Transform(transformX: value));
            }).start());
            drawerReference.parentReference.createAnimation(Animation(0, 1, 250, (value) {
                drawerReference.parentReference.backgroundColor(Color.lerp(Color.black.withAlpha(100), Color.transparent, value));
                drawerReference.parentReference.updateState();
            }).start());
        } else {
            drawerReference.parentReference.pointerEvents(POINTER_EVENTS.BLOCK);
            drawerReference.createAnimation(Animation(drawerReference.boxStyle.transform.transformX, 0, 240, (value) {
                drawerReference.transform(Transform(transformX: value));
            }).start());
            drawerReference.parentReference.createAnimation(Animation(1, 0, 250, (value) {
                drawerReference.parentReference.backgroundColor(Color.lerp(Color.black.withAlpha(100), Color.transparent, value));
                drawerReference.parentReference.updateState();
            }).start());
        }

        isOpen = !isOpen;
    }

    static View content() {
        return new GestureDetector(
            new WrapperView(
                new WrapperView(
                    new CloseButton()
                )
                .padding(14)
                .height(160)
                .backgroundColor(Color.redColor)
                .crossAlignment(CROSS_ALIGNMENT.END)
                .horizontalStretch(true)
                .cornerRadius(CornerRadius(CORNER_RADIUS_TYPE.SQUIRCLE, 0, 24, 0, 24))
            )
            .percentHeight(100)
            .width(240)
            .transform(Transform(transformX: -250))
            .backgroundColor(Color.surfaceLight)
            .setReference(drawerReference)
            .cornerRadius(CornerRadius(CORNER_RADIUS_TYPE.SQUIRCLE, 0, 24, 0, 24))
            .pointerEvents(POINTER_EVENTS.BLOCK)
        )
        .stretch
        .pointerEvents(POINTER_EVENTS.NONE)
        .backgroundColor(Color.black.withAlpha(0))
        .onPressOut((event, self) {
            toggle();
        });
    }
}

void main() {
    new BraceApplication(
        WindowProperties(title: "Hello, BraceUI", width: 380, height: 780),
        new ContentView(),
        [Drawer.content()]
    ).runApplication();
}