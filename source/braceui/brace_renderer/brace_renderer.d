module braceui.renderer.brace_renderer;

import braceui.style.style;

import bindbc.sdl;

public static class BraceRenderer {
    public void renderStyle(SDL_Renderer* renderer, Style style) {
        SDL_FRect rect = SDL_FRect(
            style.frame.beginX + style.margin.all,
            style.frame.beginY + style.margin.all,
            style.frame.width,
            style.frame.height,
        );

        SDL_SetRenderDrawColor(renderer,
            style.backgroundColor.red,
            style.backgroundColor.green,
            style.backgroundColor.blue,
            style.backgroundColor.alpha,
        );

        SDL_RenderFillRect(renderer, &rect);
    }
}