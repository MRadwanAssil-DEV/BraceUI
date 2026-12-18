import braceui;

class ContentView : View {
    override View content() {
        return new View()
            .height(200)
            .eachMotionEvent((SDL_Event event, View view) {
                float x = event.motion.x;
                float y = event.motion.y;

                if (x > view.beginX && y > view.beginY && x < view.endX && y < view.endY) {
                    view.transformY(-10);
                } else {
                    view.transformY(0);
                }

                view.children ~= new View()
                    .padding(10)
                    .size(20, 20)
                    .backgroundColor(Color(255, 0, 0, 255));
                view.calculateLayout();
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