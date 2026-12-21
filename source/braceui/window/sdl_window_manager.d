module braceui.window.sdl_window_manager;

import bindbc.sdl;
import std.string;

public struct WindowProperties {
    protected bool isRunning;
    protected string title;
    protected int height;
    protected int width;
    protected uint targetFPS;
}

public class SDLWindowManager {
    protected WindowProperties windowProperties;
    protected SDL_Window* window;
    protected SDL_Renderer* renderer;
    protected SDL_Event event;

    public this(WindowProperties windowProperties) {
        this.windowProperties = windowProperties;
    }

    protected void throwSDLError() {
        auto errorPtr = SDL_GetError();
        string errorMessage;
        if (errorPtr !is null) errorMessage = errorPtr.fromStringz().idup;
        else errorMessage = "Unexpected error";
        throw new Exception("SDL: " ~ errorMessage);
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
        if (this.renderer is null || !SDL_SetRenderVSync(this.renderer, 1)) {
            this.throwSDLError();
        }
    }

    public void quitSDL() {
        this.windowProperties.isRunning = false;
        if (this.renderer !is null) {
            SDL_DestroyRenderer(this.renderer);
            this.renderer = null;
        }
        if (this.window !is null) {
            SDL_DestroyWindow(this.window);
            this.window = null;
        }
        SDL_Quit();
    }

    public void stopRenderingLoop() {
        this.windowProperties.isRunning = false;
    }

    public void startRenderingLoop(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
        this.windowProperties.isRunning = true;

        immutable uint delayMS = 1000 / this.windowProperties.targetFPS;

        while (this.windowProperties.isRunning) {
            if (!this.windowProperties.isRunning) break;
            callback(this.renderer, this.event);
            SDL_Delay(delayMS);
        }
    }
}
