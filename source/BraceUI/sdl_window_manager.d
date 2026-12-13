import bindbc.sdl;
import std.stdio;
import std.string : toStringz;

class SDLWindowManager {
	protected SDL_Window* window;
	protected SDL_Renderer* renderer;
	protected SDL_Event event;
	protected bool isRunning;
	
	public void initializeSDL() {
		if (!SDL_Init(SDL_INIT_VIDEO)) return;
	}

	public void createWindow(const(char*) title, int width, int height) {
		this.window = SDL_CreateWindow(title, width, height, SDL_WINDOW_RESIZABLE);
		if (this.window is null) return;
	}

	public void createRenderer() {
		this.renderer = SDL_CreateRenderer(this.window, null);
		if (this.renderer is null) return;
	}

	public void close() {
	    SDL_DestroyRenderer(this.renderer);
		SDL_DestroyWindow(this.window);
		SDL_Quit();
	}

	public void startLoop(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
		this.isRunning = true;
		
		while (this.isRunning) {
			SDL_SetRenderDrawColor(this.renderer, 35, 40, 55, 255);
			SDL_RenderClear(this.renderer);

			callback(this.renderer, this.event);

			SDL_RenderPresent(this.renderer);
			SDL_Delay(8);
		}
	}
}