import bindbc.sdl;
import style;

public class Renderer {
    public static void renderStyle(SDL_Renderer* renderer, ref const Style style) {
        if (renderer is null) return;

        SDL_FRect rect = {
            style.frame.beginX + style.transform.transformX,
            style.frame.beginY + style.transform.transformY,
            style.frame.width, style.frame.height
        };
        SDL_SetRenderDrawColor(renderer,
            style.backgroundColor.red,
            style.backgroundColor.green,
            style.backgroundColor.blue,
            style.backgroundColor.alpha
        );
        SDL_RenderFillRect(renderer, &rect);
    }
}