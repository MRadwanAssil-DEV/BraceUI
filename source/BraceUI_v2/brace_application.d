import view;
import viewport;
import bindbc.sdl;
import window_properties;
import style;

public class BraceApplication : View {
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
        this.calculateLayout();
        this.windowProperties.width = cast(int) this.width;
        this.windowProperties.height = cast(int) this.height;

        this.viewport = new Viewport(
            windowProperties: this.windowProperties,
            rendererCallback: (SDL_Renderer* renderer, SDL_Event event) {
                this.rendererCallback(renderer, event);
            }
        );
        this.viewport.initializeWindow();
        return this;
    }

    protected void rendererCallback(SDL_Renderer* renderer, SDL_Event event) {
        while (SDL_PollEvent(&event)) {
            SDL_ConvertEventToRenderCoordinates(renderer, &event);
            if (event.type == SDL_EVENT_QUIT) {
                this.viewport.closeWindow();
                this.runEachEventForEachChild(event);
                return;
            }

            if (event.type == SDL_EVENT_MOUSE_MOTION) {
                this.runEachMotionEventForEachChild(event);
            }
            
            this.runEachEventForEachChild(event);
        }

        this.runEachFrameForEachChild(renderer);
    }

    public this(View[] children...) {
        super(children);
    }
}