module braceui.window.sdl_window_manager;

import braceui.window.window_properties;

import bindbc.sdl;
import std.string;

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
        string errorMessage = (errorPtr !is null) ? errorPtr.fromStringz().idup : "Unexpected error";
        throw new Exception("SDL: " ~ errorMessage);
    }

    public void createWindow() {
        if (!SDL_Init(SDL_INIT_VIDEO)) {
            this.throwSDLError();
        }

        this.window = SDL_CreateWindow(
            this.windowProperties.title.toStringz(),
            this.windowProperties.width,
            this.windowProperties.height,
            SDL_WINDOW_RESIZABLE
        );
        if (this.window is null) {
            this.throwSDLError();
        }
    }

    public void createRenderer() {
        this.renderer = SDL_CreateRenderer(this.window, null);
        if (this.renderer is null) {
            this.throwSDLError();
        }
        SDL_SetRenderVSync(this.renderer, 1);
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
        this.quitSDL();
    }

    public void startRenderingLoop(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
        this.windowProperties.isRunning = true;

        while (this.windowProperties.isRunning) {
            while (SDL_PollEvent(&this.event)) {
                if (this.event.type == SDL_EVENT_QUIT) {
                    this.windowProperties.isRunning = false;
                }
                callback(this.renderer, this.event);
                if (!this.windowProperties.isRunning) break;
            }

            if (!this.windowProperties.isRunning) break;

            SDL_Event frameEvent;
            callback(this.renderer, frameEvent);
        }

        this.quitSDL();
    }
}