import view;
import viewport;
import bindbc.sdl;
import window_properties;
import style;

public class BraceApplication : View!BraceApplication {
    protected Viewport viewport;
    protected WindowProperties windowProperties;

    public @property string title() const {
        return cast(string) this.windowProperties.title;
    }
    
    public @property BraceApplication title(string title) {
        this.windowProperties.title = title;
        return this;
    }

    public BraceApplication runApplication() {
        this.viewport = new Viewport(
            windowProperties: this.windowProperties,
            rendererCallback: (SDL_Renderer* renderer, SDL_Event event) {
                this.rendererCallback(renderer, event);
            }
        ).initializeWindow();
        return this;
    }

    protected void rendererCallback(SDL_Renderer* renderer, SDL_Event event) {
        this.calculateLayout();

        while (SDL_PollEvent(&event)) {
            if (event.type == SDL_EVENT_QUIT) {
                this.viewport.closeWindow();
            }
        }

        this.render(renderer);
    }

    public this(View!BraceApplication[] children...) {
        super(children);
        this.windowProperties = WindowProperties(
            title: this.title,
            width: cast(int) this.width,
            height: cast(int) this.height
        );
    }

    override public View!BraceApplication content() {
        return new Container() (
            new Container()
                .size(50, 50)
                .backgroundColor(Color(255, 255, 255, 255))
        )
        .size(100, 100);
    }
}