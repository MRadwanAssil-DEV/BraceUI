import braceui;

class ContentView : View {
    View innerContainer = new View();

    override void eachEvent(SDL_Event event) {
        switch (event.key.key) {
            case (SDLK_A):
                this.setState(() {
                    this.innerContainer.setSize(100, 100);
                });
                break;
            default:
                break;
        }
    }

    override View content() {
        return new View()
            .setBackgroundColor(Color(255, 255, 255, 255))
            .setSize(width: 150, height: 150)
            .setMargin(20)
            .setPadding(20)
            .setChildren(
                this.innerContainer
                    .setSize(20, 20)
                    .setBackgroundColor(Color(255, 0, 0, 100))
            );
    }
}

void main() {
    Viewport()
        .setTitle("BraceUI")
        .setWindowSize(800, 600)
        .setContent(new ContentView())
        .openWindow();
}