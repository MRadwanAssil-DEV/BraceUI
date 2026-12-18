import bindbc.sdl;
import style;

public class Renderer {
    public static void renderStyle(SDL_Renderer* renderer, ref const Style style) {
        if (renderer is null || style.backgroundColor.alpha == 0) return;

        SDL_FRect rect = {
            style.frame.beginX + style.transform.transformX,
            style.frame.beginY + style.transform.transformY,
            style.frame.width, style.frame.height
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