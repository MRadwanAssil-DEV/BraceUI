import std.string;
import std.algorithm.comparison : min;
import std.math : isNaN;
import bindbc.sdl;

public struct Frame {
    float width = float.nan;
    float height = float.nan;
    float minimumHeight = -1;
    float minimumWidth = -1;
    float beginX = 0;
    float beginY = 0;

    @property float endX() const {
        return this.beginX + (this.width.isNaN ? 0 : this.width);
    }

    @property float endY() const {
        return this.beginY + (this.height.isNaN ? 0 : this.height);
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
        this.style.backgroundColor = value;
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

    public @property float minimumWidth() const {
        return this.style.frame.minimumWidth;
    }

    public @property float minimumHeight() const {
        return this.style.frame.minimumHeight;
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

    public @property T minimumWidth(float value) {
        this.style.frame.minimumWidth = value;
        return cast(T) this;
    }

    public @property T minimumHeight(float value) {
        this.style.frame.minimumHeight = value;
        return cast(T) this;
    }

    public @property T minimumSize(float minimumWidth, float minimumHeight) {
        this.style.frame.minimumWidth = minimumWidth;
        this.style.frame.minimumHeight = minimumHeight;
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
        if (!SDL_Init(SDL_INIT_VIDEO)) {
            this.throwSDLError();
        }
    }

    protected void throwSDLError() {
        auto errPtr = SDL_GetError();
        string errMsg = errPtr !is null ?  errPtr.fromStringz().idup : "Unexpected error";
        this.quitSDL();
        throw new Exception("SDL: " ~ errMsg);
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
            SDL_RenderClear(this.renderer);
            callback(this.renderer, this.event);
            SDL_RenderPresent(this.renderer);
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
        this.windowProperties = windowProperties;
        this.rendererCallback = rendererCallback;
        this.sdlWindowManager = new SDLWindowManager(this.windowProperties);
    }

    public Viewport initializeWindow() {
        this.sdlWindowManager.createWindow();
        this.sdlWindowManager.createRenderer();
        this.sdlWindowManager.startRenderer(this.rendererCallback);
        return this;
    }

    public void closeWindow() {
        this.sdlWindowManager.quitSDL();
    }
}

public class View : StyleBuilder!View {
    protected View[] children;

    public this(View[] children...) {
        this.children = children.dup;
        if (auto child = this.content()) {
            this.children ~= child;
        }
    }

    public View content() {
        return null;
    }

    public View setReference(ref View view) {
        view = this;
        return this;
    }

    public void calculateLayout() {
        float contentWidth = 0;
        float contentHeight = 0;

        foreach (child; this.children) {
            if (child is null) continue;
            child.calculateLayout();
            if (!child.width.isNaN) contentWidth += child.width;
            if (!child.height.isNaN) contentHeight += child.height;
        }

        if (this.width.isNaN) {
            float computedWidth = contentWidth;
            if (this.minimumWidth >= 0) {
                computedWidth = min(computedWidth, this.minimumWidth);
            }
            this.width(computedWidth);
        }

        if (this.height.isNaN) {
            float computedHeight = contentHeight;
            if (this.minimumHeight >= 0) {
                computedHeight = min(computedHeight, this.minimumHeight);
            }
            this.height(computedHeight);
        }
    }

    public void render(SDL_Renderer* renderer) {
        Renderer.renderStyle(renderer, this.style);
        foreach(child; this.children) {
            if (child !is null) {
                child.render(renderer);
            }
        }
    }
}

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
        this.viewport = new Viewport(
            windowProperties: this.windowProperties,
            rendererCallback: (SDL_Renderer* renderer, SDL_Event event) {
                this.calculateLayout();

                while (SDL_PollEvent(&event)) {
                    if (event.type == SDL_EVENT_QUIT) {
                        this.viewport.closeWindow();
                    }
                }

                this.render(renderer);
            }
        ).initializeWindow();
        return this;
    }

    public this(View[] children...) {
        super(children);
        this.windowProperties = WindowProperties(
            title: this.title,
            width: cast(int) this.width,
            height: cast(int) this.height
        );
    }

    override public View content() {
        return new View(
            new View()
                .size(50, 50)
                .backgroundColor(Color(255, 255, 255, 255))
        )
        .size(100, 100);
    }
}

void main() {
    auto braceApplication = new BraceApplication();

    braceApplication.size(width: 600, height: 800);
    braceApplication.backgroundColor(Color(200, 100, 100, 255));
    braceApplication.runApplication();
}