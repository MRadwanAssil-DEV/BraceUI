import braceui;

class ContentView : View {
    override View content() {
        return new View()
            .size(200, 200)
            .eachEvent((SDL_Event event, View view) {
                if (event.type == SDL_EVENT_MOUSE_MOTION) {
                    float x = event.motion.x;
                    float y = event.motion.y;

                    if (x > view.beginX && y > view.beginY && x < view.endX && y < view.endY) {
                        view.transformY(-10);
                    } else {
                        view.transformY(0);
                    }
                }
            });
    }
}

void main() {
    new BraceApplication(new ContentView())
        .backgroundColor(Color(0, 0, 0, 100))
        .size(800, 800)
        .paddingAll(100)
        .runApplication();
}