import braceui;

class Slider : Button {
    override void onPressIn() {
        
    }
    
    override View content() {
        return new Button()
            .backgroundColor(Color(255, 0, 0, 255));
    }
}

class ContentView : View {
    override View content() {
        return new View();
    }
}

void main() {
    new BraceApplication()
        .size(600, 800)
        .backgroundColor(Color(0, 0, 0, 255))
        .runApplication();
}