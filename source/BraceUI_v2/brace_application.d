import view;
import viewport;
import bindbc.sdl;
import window_properties;
import style;

public class BraceApplication : View {
    protected Viewport viewport;
    protected WindowProperties windowProperties;

    private int lastResizeWidth = -1;
    private int lastResizeHeight = -1;

    public @property string title() const {
        return cast(string) this.windowProperties.title;
    }

    public @property BraceApplication title(string title) {
        this.windowProperties.title = title;
        return this;
    }

    protected void onScreenSizeChanged(int newWidth, int newHeight) {
        this.layoutFrame.beginX = 0;
        this.layoutFrame.beginY = 0;
        this.style.frame.width = cast(float) newWidth;
        this.style.frame.height = cast(float) newHeight;
        this.layoutFrame.width = cast(float) newWidth;
        this.layoutFrame.height = cast(float) newHeight;
        this.width = newWidth;
        this.height = newHeight;
        this.markSubtreeDirty();
        this.markLayoutDirty(false);
        this.calculateLayout();
    }

    public BraceApplication runApplication() {
        this.calculateLayout();
        this.windowProperties.width = cast(int) this.width;
        this.windowProperties.height = cast(int) this.height;

        this.lastResizeWidth = this.windowProperties.width;
        this.lastResizeHeight = this.windowProperties.height;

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

            if (event.type == SDL_EVENT_WINDOW_RESIZED || event.type == SDL_EVENT_WINDOW_PIXEL_SIZE_CHANGED) {
                int newW = event.window.data1;
                int newH = event.window.data2;

                if (newW != this.lastResizeWidth || newH != this.lastResizeHeight) {
                    this.lastResizeWidth = newW;
                    this.lastResizeHeight = newH;
                    this.onScreenSizeChanged(newW, newH);
                }
            }

            if (event.type == SDL_EVENT_MOUSE_MOTION) {
                this.runEachMotionEventForEachChild(event);
            }

            this.runEachEventForEachChild(event);
        }

        this.runEachAnimationForEachChild(SDL_GetTicks());
        this.render(renderer);
        this.runEachFrameForEachChild(renderer);
        this.calculateLayout();
    }

    public this(View[] children...) {
        super(children);
    }
}