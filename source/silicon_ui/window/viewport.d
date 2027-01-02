module silicon_ui.window.viewport;

import silicon_ui.window.sdl_window_manager;
import silicon_ui.window.window_properties;
import silicon_ui.sdl.sdl3_c;

public class Viewport {
    protected SDLWindowManager sdlWindowManager;
    protected WindowProperties windowProperties;
    protected void delegate(SDL_Renderer* renderer, SDL_Event event) rendererLoopCallback;

    public void setWindowProperties(WindowProperties windowProperties) {
        this.windowProperties = windowProperties;
    }

    public void setRendererLoopCallback(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
        this.rendererLoopCallback = callback;
    }

    private void ensureWindowManager() {
        if (this.sdlWindowManager is null) {
            this.sdlWindowManager = new SDLWindowManager(windowProperties: this.windowProperties);
        }
    }

    public void initializeVideo() {
        this.ensureWindowManager();
        this.sdlWindowManager.initializeVideo();
    }

    public void initializeWindow() {
        this.ensureWindowManager();
        scope(failure) this.sdlWindowManager.quitSDL();
        this.sdlWindowManager.createWindow();
        this.sdlWindowManager.createRenderer();
        this.sdlWindowManager.startRenderingLoop(this.rendererLoopCallback);
    }

    public void shutdown() {
        if (this.sdlWindowManager !is null) this.sdlWindowManager.quitSDL();
    }

    public void closeWindow() {
        this.sdlWindowManager.stopRenderingLoop();
    }
}
