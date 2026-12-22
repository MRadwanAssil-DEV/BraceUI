module braceui.window.brace_application;

import braceui.window.sdl_window_manager;
import braceui.window.window_properties;
import braceui.window.viewport;

import braceui.style.box_constraints;

import braceui.view.views.wrapper_view;

import braceui.view.view;

import braceui.style.style;

import bindbc.sdl;

public class BraceApplication : WrapperView {
    protected Viewport viewport;
    protected WindowProperties windowProperties;

    this(View child) {
        super(Style(), child);
        this.calculateRenderStyleWithContent();
    }

    public void setWindowProperties(WindowProperties windowProperties) {
        this.windowProperties = windowProperties;
    }

    public void runApplication() {
        this.calculateOwnFrame(BoxConstraints());

        auto vp = new Viewport()
            .setWindowProperties(this.windowProperties)
            .setRendererLoopCallback((SDL_Renderer* renderer, SDL_Event event) {
                this.rendererLoopCallback(renderer, event);
            });

        this.viewport = vp;
        vp.initializeWindow();
    }

    public void rendererLoopCallback(SDL_Renderer* renderer, SDL_Event event) {
        while (SDL_PollEvent(&event)) {
            SDL_ConvertEventToRenderCoordinates(renderer, &event);

            if (event.type == SDL_EVENT_QUIT) {
                this.viewport.closeWindow();
                return;
            }

            this.runEachEventWithContent(event);
        }

        SDL_SetRenderDrawColor(renderer,
            this.style.backgroundColor.red,
            this.style.backgroundColor.green,
            this.style.backgroundColor.blue,
            this.style.backgroundColor.alpha,
        );
        SDL_RenderClear(renderer);

        this.renderWithContent(renderer);
        this.runEachFrameWithContent(renderer);
        
        SDL_RenderPresent(renderer);
    }
}