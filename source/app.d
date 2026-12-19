import braceui;

class Slider : Button {
    public float sliderPoint;
    protected View notchReference;

    public this(int sliderPoint) {
        this.sliderPoint = sliderPoint;
        this
            .size(300, 20)
            .backgroundColor(Color(200, 200, 200, 255));
        super();
    }

    override void onHold(SDL_Event event) {
        this.sliderPoint = this.beginX + this.transformX + event.motion.x;
        this.notchReference.transformX(this.sliderPoint);
    }
    
    override View content() {
        return new View()
            .setReference(this.notchReference)
            .size(20, 20)
            .transformX(10)
            .backgroundColor(Color(255, 0, 0, 255));
    }
}

class ContentView : View {
    override View content() {
        return new Slider(10);
    }
}

void main() {
    new BraceApplication(new ContentView())
        .size(600, 800)
        .backgroundColor(Color(0, 0, 0, 255))
        .runApplication();
}