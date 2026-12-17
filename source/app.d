import std.string;
import bindbc.sdl;

public struct Frame {
    float width, height = -1;
    float beginX, beginY = 0;

    @property float endX() const {
        return this.beginX + this.width;
    }

    @property float endY() const {
        return this.beginX + this.width;
    }
}

public struct Color {
    ubyte red, green, blue, alpha = 255;
}

public struct Style {
    Color backgroundColor;
    Frame frame;
}

public abstract class StyleBuilder(T) {
    protected Style style;

    //--backgroundColor--//
    public @property Color backgroundColor() const {
        return this.style.backgroundColor;
    }

    public @property T backgroundColor(Color value) {
        this.backgroundColor = value;
        return cast(T) this;
    }
    //--backgroundColor--//

    //--frame--//
    public @property Frame frame() const {
        return this.style.frame;
    }

    public @property float height() const {
        return this.style.frame.height;
    }

    public @property float width() const {
        return this.style.frame.width;
    }

    public @property float beginX() const {
        return this.style.frame.beginX;
    }

    public @property float beginY() const {
        return this.style.frame.beginY;
    }

    public @property float endX() const {
        return this.style.frame.endX;
    }

    public @property float endY() const {
        return this.style.frame.endY;
    }

    public @property T frame(Frame frame) {
        this.style.frame = frame;
        return cast(T) this;
    }

    public @property T height(float value) {
        this.style.frame.height = value;
        return cast(T) this;
    }

    public @property T width(float value) {
        this.style.frame.width = value;
        return cast(T) this;
    }

    public @property T size(float width, float height) {
        this.style.frame.width = width;
        this.style.frame.height = height;
        return cast(T) this;
    }

    public @property T beginX(float value) {
        this.style.frame.beginX = value;
        return cast(T) this;
    }

    public @property T beginY(float value) {
        this.style.frame.beginY = value;
        return cast(T) this;
    }

    public @property T begin(float beginX, float beginY) {
        this.style.frame.beginX = beginX;
        this.style.frame.beginY = beginY;
        return cast(T) this;
    }
    //--frame--//
}

public struct WindowProperties {
    string title;
    int height = -1;
    int width = -1;
    protected bool isRunning;
}

public class SDLWindowManager {
    protected SDL_Window* window;
    protected SDL_Renderer* renderer;
    protected SDL_Event event;
    protected WindowProperties windowProperties;

    public this(WindowProperties windowProperties) {
        this.windowProperties = windowProperties;
    }

    protected void throwSDLError() {
        auto errPtr = SDL_GetError();
        string errMsg = errPtr !is null ?  errPtr.fromStringz().idup : "Unexpected error";
        this.quitSDL();
        throw new Exception("SDL: " ~ errMsg);
    }

    public this() {
        if (SDL_Init(SDL_INIT_VIDEO)) return;
        this.throwSDLError();
    }

    public void createWindow() {
 	    this.window = SDL_CreateWindow(
            cast(const(char*)) this.windowProperties.title,
            this.windowProperties.width,
            this.windowProperties.height,
            SDL_WINDOW_RESIZABLE
        );
		if (window is null) this.throwSDLError();
    }

    public void createRenderer() {
		this.renderer = SDL_CreateRenderer(this.window, null);
        if (renderer is null) this.throwSDLError();
	}

    public void quitSDL() {
        if (this.renderer !is null) SDL_DestroyRenderer(this.renderer);
        if (this.window !is null) SDL_DestroyWindow(this.window);
        SDL_Quit();
    }
    
    public void startRenderer(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
        this.windowProperties.isRunning = true;

        while (this.windowProperties.isRunning) {
            callback(this.renderer, this.event);
        }

        this.quitSDL();
    }
}

class Renderer {
    public static void renderStyle(SDL_Renderer* renderer, ref const Style style) {
        if (renderer is null) return;

        SDL_FRect rect = {
            style.frame.beginX, style.frame.beginY,
            style.frame.width, style.frame.height
        };
        SDL_SetRenderDrawColor(renderer,
            style.backgroundColor.red,
            style.backgroundColor.green,
            style.backgroundColor.blue,
            style.backgroundColor.alpha
        );
        SDL_RenderFillRect(renderer, &rect);
    }
}

public class Viewport {
    protected SDLWindowManager sdlWindowManager;
    protected WindowProperties windowProperties;
    protected void delegate(SDL_Renderer* renderer, SDL_Event event) rendererCallback;

    public this(
        WindowProperties windowProperties,
        void delegate(SDL_Renderer* renderer, SDL_Event event) rendererCallback,
    ) {
        this.sdlWindowManager = new SDLWindowManager(this.windowProperties);
    }

    public void initializeWindow() {
        this.sdlWindowManager.createWindow();
        this.sdlWindowManager.createRenderer();
        this.sdlWindowManager.startRenderer(this.rendererCallback);
    }
}

public class View : StyleBuilder!View {
    protected View[] children;

    public this(View[] children...) {
        this.children = children;
    }

    public void calculateLayout() {
        
    }

    public void render() {

    }
}

public class BraceApplication : View {
    protected Viewport viewport;
    protected WindowProperties windowProperties;

    public @property BraceApplication title(string title) {
        this.windowProperties.title = title;
        return this;
    }

    public @property string title() const {
        return cast(string) this.windowProperties.title;
    }

    public BraceApplication runApplication() {
        this.viewport = new Viewport(
            windowProperties: this.windowProperties,
            rendererCallback: (SDL_Renderer* renderer, SDL_Event event) {
                this.render();
            }
        );
        return this;
    }

    public this(View[] children...) {
        super(children);
        this.windowProperties = WindowProperties(title: this.title);
    }

    public View content() {
        return new View();
    }
}

void main() {

}