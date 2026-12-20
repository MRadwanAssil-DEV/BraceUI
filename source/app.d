import braceui;
import std.functional : toDelegate;
import std.conv : to;

class MenuItem : View {
    protected Label labelReference;

    void animateHover(bool isHovered, GestureDetector gestureDetector) {
        immutable float targetX = isHovered ? 10.0f : 0.0f;
        immutable float targetColor = isHovered ? 1.0f : 0.0f;
        immutable float duration = isHovered ? 10 : 120;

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
                this.scale(value);
                labelReference.scale = value + 0.1f;
            })
            .start()
        );
    }

    override View content() {
        return new GestureDetector(
            new Label("Hello, World!", scale: 1.1f, textColor: Color(alpha: 200))
                .setReference(labelReference)
        )
        .backgroundColor(Color(alpha: 0))
        .widthPercent(100)
        .height(64)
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

class SideBar : View {
    override View content() {
        this.heightPercent(100);
        return new View(
            new MenuItem(),
            new MenuItem(),
            new MenuItem(),
            new MenuItem(),
            new MenuItem(),
            new MenuItem(),
        )
        .width(250)
        .backgroundColor(Color(36, 40, 59, 255))
        .heightPercent(100);
    }
}

class ContentView : View {
    override View content() {
        this.heightPercent(100);
        return new View(
            new SideBar()
        )
        .heightPercent(100);
    }
}

void main() {
    new BraceApplication(new ContentView())
        .backgroundColor(Color(26, 27, 38, 255))
        .runApplication();
}