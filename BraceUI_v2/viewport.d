import bindbc.sdl;
import sdl_window_manager;
import window_properties;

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
        this.sdlWindowManager.stopRenderer();
    }
}