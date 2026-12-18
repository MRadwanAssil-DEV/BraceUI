import bindbc.sdl;
import style;

public class Renderer {
    public static void renderStyle(SDL_Renderer* renderer, ref const Style style, ref const LayoutFrame layout) {
        if (renderer is null || style.backgroundColor.alpha == 0) return;

        SDL_FRect rect = {
            layout.beginX + style.transform.transformX,
            layout.beginY + style.transform.transformY,
            layout.width, layout.height
        };
        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        SDL_SetRenderDrawColor(renderer,
            style.backgroundColor.red,
            style.backgroundColor.green,
            style.backgroundColor.blue,
            style.backgroundColor.alpha
        );
        SDL_RenderFillRect(renderer, &rect);
    }
}