import bindbc.sdl;
import std.algorithm.comparison : min;
import std.math : cos, sin, PI;
import style;

public class Renderer {
    public static void renderStyle(SDL_Renderer* renderer, ref const Style style, ref const LayoutFrame layout) {
        if (renderer is null || style.backgroundColor.alpha == 0) return;
        if (layout.width <= 0 || layout.height <= 0) return;

        immutable float x = layout.beginX + style.transform.transformX;
        immutable float y = layout.beginY + style.transform.transformY;
        immutable float w = layout.width;
        immutable float h = layout.height;

        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);

        if (style.borderRadius <= 0) {
            SDL_FRect rect = { x, y, w, h };
            SDL_SetRenderDrawColor(renderer,
                style.backgroundColor.red,
                style.backgroundColor.green,
                style.backgroundColor.blue,
                style.backgroundColor.alpha
            );
            SDL_RenderFillRect(renderer, &rect);
            return;
        }

        immutable float r = min(cast(float) style.borderRadius, min(w, h) * 0.5f);
        enum int segments = 10;
        enum int perimeterCount = 4 * (segments + 1);

        SDL_FColor fcolor = {
            style.backgroundColor.red / 255.0f,
            style.backgroundColor.green / 255.0f,
            style.backgroundColor.blue / 255.0f,
            style.backgroundColor.alpha / 255.0f
        };

        SDL_Vertex[1 + perimeterCount] vertices;
        int[perimeterCount * 3] indices;

        vertices[0].position = SDL_FPoint(x + w * 0.5f, y + h * 0.5f);
        vertices[0].color = fcolor;
        vertices[0].tex_coord = SDL_FPoint(0, 0);

        immutable float[4] cx = [x + w - r, x + w - r, x + r, x + r];
        immutable float[4] cy = [y + r, y + h - r, y + h - r, y + r];
        immutable float[4] startAngle = [-cast(float)(PI * 0.5), 0.0f, cast(float)(PI * 0.5), cast(float) PI];

        int vIdx = 1;
        foreach (corner; 0 .. 4) {
            foreach (s; 0 .. segments + 1) {
                immutable float angle = startAngle[corner] + (cast(float) s / segments) * cast(float)(PI * 0.5);
                vertices[vIdx].position = SDL_FPoint(
                    cx[corner] + cos(angle) * r,
                    cy[corner] + sin(angle) * r
                );
                vertices[vIdx].color = fcolor;
                vertices[vIdx].tex_coord = SDL_FPoint(0, 0);
                vIdx++;
            }
        }

        foreach (i; 0 .. perimeterCount) {
            indices[i * 3 + 0] = 0;
            indices[i * 3 + 1] = 1 + i;
            indices[i * 3 + 2] = 1 + ((i + 1) % perimeterCount);
        }

        SDL_RenderGeometry(
            renderer,
            null,
            vertices.ptr,
            cast(int) vertices.length,
            indices.ptr,
            cast(int) indices.length
        );
    }
}