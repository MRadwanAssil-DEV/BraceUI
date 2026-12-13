import braceui;

class Box : View {
    override View content() {
        return new View()
            .setSize(100, 100)
            .setBackgroundColor(Color(255, 0, 0, 100))
            .setBorderRadius(10);
    }
}

class ContentView : View {
    override void eachEvent(SDL_Event event) {
        switch (event.key.key) {
            case (SDLK_D):
                this.addChild(new Box());
                break;
            case (SDLK_A):
                if (this.style.flexDirection == FLEX_DIRECTION.ROW) {
                    this.setFlexDirection(FLEX_DIRECTION.COLUMN);
                    return;
                }
                this.setFlexDirection(FLEX_DIRECTION.ROW);
                break;
            default:
                break;
        }
    }
}

void main() {
    Viewport()
        .setTitle("BraceUI")
        .setWindowSize(800, 600)
        .setContent(new ContentView()
            .setBackgroundColor(Color(255, 255, 255, 255))
            .setMargin(20)
            .setBorderRadius(30)
            .setGap(10)
            .setPadding(20)
        )
        .openWindow();
}