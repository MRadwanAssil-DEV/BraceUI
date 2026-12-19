import braceui;

class TopAppBar : View {
    protected string title;

    public this(string title) {
        this.title = title;
        super();
    }

    override View content() {
        return new View(
            new Label(this.title, textColor: Color(alpha: 255), scale: 2),
            new Button()
                .size(60, 30)
                .backgroundColor(Color(225, 69, 41, 255))
                .borderRadius(8)
                .onHoverIn((Button button) {
                    button.transformY(-3);
                    button.calculateLayout();
                })
                .onHoverOut((Button button) {
                    button.transformY(0);
                    button.calculateLayout();
                })
                .onPressIn((Button button) {
                    button.transformY(0);
                    button.calculateLayout();
                })
                .onRelease((Button button) {
                    button.transformY(-3);
                    button.calculateLayout();
                })
        )
        .size(380, 64)
        .backgroundColor(Color(255, 99, 71, 255))
        .alignItems(ALIGN_ITEMS.CENTER)
        .justifyContent(JUSTIFY_CONTENT.SPACE_BETWEEN)
        .flexDirection(FLEX_DIRECTION.ROW)
        .paddingHorizontal(24);
    }
}

class ContentView : View {
    override View content() {
        return new View(
            new TopAppBar("BraceUI"),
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