import bindbc.sdl;
import std.stdio;
import std.string : toStringz;
import sdl_window_manager;
import renderer;
import style;
import view;

struct Viewport {
    protected auto sdlWindowmanager = new SDLWindowManager;
    protected Renderer renderer;
    protected string title;
    protected int width;
    protected int height;
    protected View content;

    public Viewport setTitle(string title) {
        this.title = title;
        return this;
    }

    public Viewport setWindowSize(int width, int height) {
        this.width = width;
        this.height = height;
        return this;
    }

    public Viewport setContent(View content) {
        this.content = content;
        return this;
    }

    public void openWindow() {
        this.sdlWindowmanager.initializeSDL();
       	this.sdlWindowmanager.createWindow(this.title.toStringz, this.width, this.height);
        this.sdlWindowmanager.createRenderer();

        this.sdlWindowmanager.startLoop((SDL_Renderer* renderer, SDL_Event event) {
            while (SDL_PollEvent(&event)) {
                if (event.type == SDL_EVENT_QUIT) {
                    this.sdlWindowmanager.close();
                }
                this.content.runEventHandler(event);
            }

            this.content.render(renderer);
    	});
    }
}
