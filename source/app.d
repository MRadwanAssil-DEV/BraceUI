import braceui;

class ContentView : View {
    override public View content() {
        return new Button()
            .size(300, 300)
            .onHover((Button button) {
                button.backgroundColor(Color(255, 0, 0, 255));
            })
            .onActive((Button button) {
                button.backgroundColor(Color(255, 0, 255, 255));
            })
            .onClick((Button button) {
                button.transformX(-10);
                this.calculateLayout();
            })
            .onNoEvent((Button button) {
                button.transformX(0);
                button.backgroundColor(Color());
                this.calculateLayout();
            });
    }
}

void main() {
    new BraceApplication(new ContentView())
        .size(600, 800)
        .backgroundColor(Color(0, 0, 0, 255))
        .runApplication();
}