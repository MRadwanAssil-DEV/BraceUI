import braceui;

class ContentView : View {
    override View content() {
        return new View(
            new View()
                .size(20, 20)
                .backgroundColor(Color(255, 0, 0, 255))
        )
        .flexGrow(1.0f)
        .flexDirection(FLEX_DIRECTION.COLUMN)
        .justifyContent(JUSTIFY_CONTENT.CENTER)
        .alignItems(ALIGN_ITEMS.CENTER)
        .backgroundColor(Color(40, 40, 40, 255));
    }
}

void main() {
    new BraceApplication(new ContentView().flexGrow(1.0f))
        .runApplication();
}