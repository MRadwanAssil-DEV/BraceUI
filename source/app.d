import braceui;
import std.functional : toDelegate;
import std.conv : to;

class MenuItem : View {
    protected Label labelReference;

    void animateHover(bool isHovered, GestureDetector gestureDetector) {
        immutable float targetX = isHovered ? 24.0f : 0.0f;
        immutable float targetColor = isHovered ? 1.0f : 0.0f;
        immutable float duration = isHovered ? 20 : 120;

        this.createAnimation((View view) => Animation()
            .from(gestureDetector.transformX)
            .to(targetX)
            .withDuration(duration)
            .withEasing(toDelegate(&easeInOutCubic))
            .withSetter((float value) {
                gestureDetector.transformX(value);
                gestureDetector.markSelfLayoutDirty();
            })
            .start()
        );

        this.createAnimation((View view) => Animation()
            .from(1 - targetColor)
            .to(targetColor)
            .withDuration(duration)
            .withEasing(toDelegate(&easeInOutCubic))
            .withSetter((float value) {
                this.backgroundColor(Color.lerp(
                    Color(36, 40, 59, 255),
                    Color(41, 46, 66, 255),
                    cast(double) value
                ));
            })
            .start()
        );
    }

    void animatePress(bool effectIn) {
        this.createAnimation((View view) => Animation()
            .from(this.scale)
            .to(effectIn? 0.95f : 1f)
            .withDuration(effectIn ? 40 : 120)
            .withEasing(toDelegate(&easeInOutCubic))
            .withSetter((float value) {
                labelReference.scale(value + 0.1f);
            })
            .start()
        );
    }

    override View content() {
        return new GestureDetector(
            new Label("Hello, World!", textColor: Color(alpha: 200))
                .setReference(labelReference)
                .scale(1.1)
        )
        .gap(12)
        .backgroundColor(Color(alpha: 0))
        .widthPercent(100)
        .height(64)
        .paddingLeft(14)
        .justifyContent(JUSTIFY_CONTENT.CENTER)
        .alignItems(ALIGN_ITEMS.FLEX_START)
        .onHoverIn((SDL_Event event, GestureDetector gestureDetector) {
            this.animateHover(true, gestureDetector);
        })
        .onHoverOut((SDL_Event event, GestureDetector gestureDetector) {
            this.animateHover(false, gestureDetector);
        })
        .onPressIn((SDL_Event event, GestureDetector gestureDetector) {
            this.animatePress(true);
        })
        .onRelease((SDL_Event event, GestureDetector gestureDetector) {
            this.animatePress(false);
        });
    }
}

class CloseButton : GestureDetector {
    protected View iconReference;

    void animateHoverScaleEffect(float toValue) {
        iconReference.createAnimation((View view) => Animation()
            .from(this.iconReference.scale)
            .to(toValue)
            .withDuration(65)
            .withSetter((float value) {
                this.iconReference.scale(value);
            })
            .start()
        );
    }

    override void onHoverIn(SDL_Event event) {
        this.animateHoverScaleEffect(0.9f);
    }

    override void onHoverOut(SDL_Event event) {
        this.animateHoverScaleEffect(1.0f);
    }

    override void onPressIn(SDL_Event event) {
        this.animateHoverScaleEffect(0.7f);
    }

    void handleOnRelease(SDL_Event event) {
        this.animateHoverScaleEffect(1.0f);
    }

    override View content() {
        this.size(50, 50);
        this.justifyContent(JUSTIFY_CONTENT.CENTER);
        this.alignItems(ALIGN_ITEMS.CENTER);
        return new View()
            .size(20, 2)
            .setReference(this.iconReference)
            .backgroundColor(Color(alpha: 100))
            .borderRadius(5);
    }
}

class SideBar : View {
    bool isOpened = true;

    void changeState() {
        this.createAnimation((View view) => Animation()
            .from(this.transformX)
            .to(this.isOpened ? this.width * -1 : 0)
            .withDuration(300)
            .withEasing(toDelegate(&easeOutCubic))
            .withSetter((float value) {
                this.transformX(value);
                this.markLayoutDirty();
            })
            .start({ this.isOpened = !this.isOpened; })
        );
    }

    override View content() {
        this.width(250);
        this.heightPercent(100);
        return new View(
            new MenuItem(),
            new MenuItem(),
            new MenuItem(),
            new MenuItem(),
            new MenuItem(),
            new MenuItem(),
        )
        .widthPercent(100)
        .backgroundColor(Color(36, 40, 59, 255))
        .heightPercent(100);
    }
}

class ContentView : View {
    protected SideBar sideBarReferene;

    override View content() {
        this.heightPercent(100);
        return new View(
            new SideBar()
                .setReference(this.sideBarReferene),
            new CloseButton()
                .onRelease((SDL_Event event, CloseButton self) {
                    self.handleOnRelease(event);
                    this.sideBarReferene.changeState();
                })
        )
        .flexDirection(FLEX_DIRECTION.ROW)
        .heightPercent(100);
    }
}

void main() {
    new BraceApplication(new ContentView())
        .backgroundColor(Color(26, 27, 38, 255))
        .runApplication();
}