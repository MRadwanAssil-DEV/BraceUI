import bindbc.sdl;
import std.string;
import window_properties;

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