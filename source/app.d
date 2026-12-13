import braceui;

class ContentView : View {
    override View content() {
        return new View();
    }
}

void main() {
    Viewport()
        .setTitle("BraceUI")
        .setWindowSize(800, 600)
        .setContent(new ContentView())
        .openWindow();
}