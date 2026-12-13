import braceui;
import core.sys.freebsd.sys.mount;

class HomePage : View {
   override View content() {
        return new View()
            .setSize(200, 300)
            .setBorderRadius(20)
            .setBackgroundColor(0, 0, 255, 255);
    }
}

class GreetingsPage : View {
    override View content() {
        return new View()
            .setSize(200, 200)
            .setBorderRadius(20)
            .setBackgroundColor(255, 0, 0, 255);
    }
}

class ContentView : View {
    View greetingsPageRef;
    View homePageRef;

    this() {
        this.setChildren(
            new GreetingsPage()
                .setReference(this.greetingsPageRef),
            new HomePage()
                .setReference(homePageRef)
                .unMount()
        );
    }

    override void eachEvent(SDL_Event event) {
        switch (event.key.key) {
            case (SDLK_1):
                this.greetingsPageRef.unMount();
                this.homePageRef.mount();
                break;
            case (SDLK_2):
                this.greetingsPageRef.mount();
                this.homePageRef.unMount();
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
            .setMargin(10)
            .setBorderRadius(30)
            .setGap(10)
            .setPadding(10)
        )
        .openWindow();
}