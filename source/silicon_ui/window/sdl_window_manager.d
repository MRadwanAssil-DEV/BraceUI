module silicon_ui.window.sdl_window_manager;

import std.string : fromStringz, toStringz;

import silicon_ui.window.window_properties;
import silicon_ui.sdl.sdl3_c;

import silicon_ui.renderer.silicon_renderer;

public class SDLWindowManager {
    protected SDL_Window* window;
    protected SDL_Renderer* renderer;
    protected SDL_Event event;
    protected WindowProperties windowProperties;
    protected bool videoInitialized = false;
    protected bool ttfInitialized = false;

    public this(WindowProperties windowProperties) {
        this.windowProperties = windowProperties;
    }

    protected void throwSDLError() {
        auto errorPtr = SDL_GetError();
        string errorMessage;
        if (errorPtr !is null) errorMessage = errorPtr.fromStringz().idup;
        else errorMessage = "Unexpected SDL Error";
        throw new Exception("SDL: " ~ errorMessage);
    }

    public void initializeVideo() {
        if (this.videoInitialized) return;
        static if (__traits(compiles, loadSDL())) {
            if (loadSDL() != LoadMsg.success) throw new Exception("Failed to load the SDL library");
        }
        if (!SDL_Init(SDL_INIT_VIDEO)) this.throwSDLError();
        this.videoInitialized = true;
        if (!TTF_Init()) this.throwSDLError();
        this.ttfInitialized = true;
    }

    public void createWindow() {
        this.initializeVideo();
        immutable const(char*) title = this.windowProperties.title.toStringz();

        SDL_WindowFlags flags = SDL_WINDOW_RESIZABLE;
        int width = this.windowProperties.width;
        int height = this.windowProperties.height;

        version (Android) {
            enum bool isMobile = true;
        } else version (iOS) {
            enum bool isMobile = true;
        } else {
            enum bool isMobile = false;
        }

        static if (isMobile) {
            flags |= SDL_WINDOW_FULLSCREEN;

            const SDL_DisplayID displayId = SDL_GetPrimaryDisplay();
            const SDL_DisplayMode* mode = displayId != 0 ? SDL_GetCurrentDisplayMode(displayId) : null;
            if (mode !is null) {
                width = mode.w;
                height = mode.h;
                this.windowProperties.width = width;
                this.windowProperties.height = height;
            }
        }

        this.window = SDL_CreateWindow(title, width, height, flags);
        if (this.window is null) this.throwSDLError();

        static if (!isMobile) {
            SDL_RaiseWindow(this.window);
        }
    }

    public void createRenderer() {
        this.renderer = SDL_CreateRenderer(this.window, null);
        if (this.renderer is null) this.throwSDLError();
        SDL_SetRenderVSync(this.renderer, 1);
        SDL_SetRenderDrawBlendMode(this.renderer, SDL_BLENDMODE_BLEND);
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
        if (this.videoInitialized) {
            if (this.ttfInitialized) {
                TTF_Quit();
                this.ttfInitialized = false;
            }
            SDL_Quit();
            this.videoInitialized = false;
        }
    }

    public void stopRenderingLoop() {
        this.windowProperties.isRunning = false;
    }

    public void startRenderingLoop(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
        scope(exit) this.quitSDL();
        this.windowProperties.isRunning = true;
        while (this.windowProperties.isRunning) callback(this.renderer, this.event);
    }
}
