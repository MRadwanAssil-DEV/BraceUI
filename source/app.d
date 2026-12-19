import braceui;

class TopAppBar : View {
    protected string title;

    public this(string title) {
        this.title = title;
        this
            .size(380, 64)
            .backgroundColor(Color(230, 230, 230, 255))
            .alignItems(ALIGN_ITEMS.CENTER)
            .padding(24);
        super();
    }

    override View content() {
        return new Label(this.title, scale: 2);
    }
}

class ContentView : View {
    override View content() {
        return new View(
            new TopAppBar("BraceUI")
        )
        .size(380, 800);
    }
}

void main() {
    new BraceApplication(new ContentView)
        .backgroundColor(Color(255, 255, 255, 255))
        .size(380, 800)
        .runApplication();
}