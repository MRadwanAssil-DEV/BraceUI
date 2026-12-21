module braceui.window.viewport;

import braceui.window.sdl_window_manager;
import braceui.window.window_properties;

import bindbc.sdl;

public class Viewport {
    protected SDLWindowManager sdlWindowManager;
    protected WindowProperties windowProperties;
    protected void delegate(SDL_Renderer* renderer, SDL_Event event) rendererLoopCallback;

    public Viewport setWindowProperties(WindowProperties windowProperties) {
        this.windowProperties = windowProperties;
        return this;
    }

    public Viewport setRendererLoopCallback(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
        this.rendererLoopCallback = callback;
        return this;
    }

    public void closeWindow() {
        this.sdlWindowManager.stopRenderingLoop();
    }

    public Viewport initializeWindow() {
        this.sdlWindowManager = new SDLWindowManager(this.windowProperties);
        this.sdlWindowManager.createWindow();
        this.sdlWindowManager.createRenderer();
        this.sdlWindowManager.startRenderingLoop(this.rendererLoopCallback);
        return this;
    }
}