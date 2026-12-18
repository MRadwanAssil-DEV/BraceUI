import braceui;

void main() {
    new BraceApplication(
        new View()
            .size(200, 200)
            .backgroundColor(Color(255, 255, 0, 255))
            .eachEvent((SDL_Event event, View view) {
                
            })
    )
    .size(width: 600, height: 800)
    .backgroundColor(Color(200, 100, 100, 255))
    .runApplication();
}
