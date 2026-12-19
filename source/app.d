import braceui;
import std.conv : to;
import std.stdio;

class MenuElement : View {
    protected string label;
    protected Label labelReference;
    protected bool isActivated = false;
    protected void delegate(MenuElement menuElement) onClick;

    public this(string label, void delegate(MenuElement menuElement) onClick) {
        this.label = label;
        this.onClick = onClick;
        super();
    }

    public void activate(bool active = true) {
        this.isActivated = active;

        if (this.isActivated) {
            this.backgroundColor(Color(alpha: 255));
            this.labelReference.textColor = Color(30, 70, 100, 255);
        } else {
            this.backgroundColor(Color(0, 0, 0, 0));            
            this.labelReference.textColor = Color(alpha: 255);
        }

        this.markSelfLayoutDirty();
    }

    override View content() {
        this.widthPercent(100);
        this.height(46);

        return new GestureDetector(
            new Label(this.label, textColor: Color(alpha: 255), scale: 1.4)
                .setReference(this.labelReference)
        )
        .backgroundColor(Color(255, 255, 255, 0))
        .justifyContent(JUSTIFY_CONTENT.CENTER)
        .alignItems(ALIGN_ITEMS.FLEX_START)
        .percentSize(100, 100)
        .paddingHorizontal(16)
        .onHoverIn((SDL_Event event, GestureDetector gestureDetector) {
            this.labelReference.transformX(10);
            gestureDetector.backgroundColor(Color(255, 255, 255, 50));
            gestureDetector.markSelfLayoutDirty();
        })
        .onHoverOut((SDL_Event event, GestureDetector gestureDetector) {
            this.labelReference.transformX(0);
            gestureDetector.backgroundColor(Color(255, 255, 255, 0));
            gestureDetector.markSelfLayoutDirty();
        })
        .onRelease((SDL_Event event, GestureDetector gestureDetector) {
            this.onClick(this);
        });
    }
}

class SideBar : View {
    protected MenuElement[] menuElements;
    protected void delegate(MenuElement menuElement) onMenuElementClicked;

    public this(void delegate(MenuElement menuElement) onMenuElementClicked) {
        this.onMenuElementClicked = onMenuElementClicked;
        for (int i = 0; i < 10; i++) {
            menuElements ~= new MenuElement(
                "label id: " ~ to!string(i),
                (MenuElement menuElement) {
                    foreach (element; this.menuElements) {
                        element.activate(false);
                    }
                    menuElement.activate();
                    this.onMenuElementClicked(menuElement);
                }
            );
        }
        super();
    }

    override View content() {
        this.heightPercent(100);
        return new View(
            new View(
                new Label("Welcome!", textColor: Color(alpha: 255), scale: 2)
            )
            .marginBottom(12)
            .alignItems(ALIGN_ITEMS.CENTER)
            .justifyContent(JUSTIFY_CONTENT.CENTER)
            ~ cast(View[]) menuElements
        )
        .width(200)
        .margin(6)
        .marginRight(0)
        .paddingTop(38)
        .heightPercent(100)
        .backgroundColor(Color(30, 70, 100, 255))
        .borderRadius(12);
    }
}

class TopAppBar : View {
    override View content() {
        return new View(
            new View(
                new Label("BraceUI", scale: 1.8f, textColor: Color(alpha: 255)),
                new Label("Hello, World!", scale: 1.2f, textColor: Color(alpha: 200))
            )
            .gap(8)
        )
        .height(64)
        .backgroundColor(Color(30, 70, 100, 255))
        .widthPercent(100)
        .borderRadius(12)
        .marginBottom(6)
        .paddingHorizontal(18)
        .flexDirection(FLEX_DIRECTION.ROW)
        .alignItems(ALIGN_ITEMS.CENTER)
        .justifyContent(JUSTIFY_CONTENT.FLEX_START);
    }
}

class Board : View {
    protected Label labelReference;

    public void setText(string text) {
        this.labelReference.text = text;
        this.markSelfLayoutDirty();
    }

    override View content() {
        this.flexGrow(1.0f);
        return new View(
            new TopAppBar(),
            new View(
                new Label("No Selected")
                    .setReference(this.labelReference)
            )
            .widthPercent(100)
            .flexGrow(1.0f)
            .justifyContent(JUSTIFY_CONTENT.CENTER)
            .alignItems(ALIGN_ITEMS.CENTER)
        )
        .percentSize(100, 100)
        .padding(6)
        .backgroundColor(Color(alpha: 255));
    }
}

class ContentView : View {
    protected Board boardReference;

    void onMenuElementClick(MenuElement menuElement) {
        this.boardReference.setText(menuElement.label);
    }

    override View content() {
        this.percentSize(100, 100);
        return new View(
            new SideBar((MenuElement menuElement) {
                this.onMenuElementClick(menuElement);
            }),
            new Board().setReference(this.boardReference)
        )
        .percentSize(100, 100)
        .flexDirection(FLEX_DIRECTION.ROW);
    }
}

void main() {
    new BraceApplication(new ContentView())
        .backgroundColor(Color(alpha: 255))
        .runApplication();
}