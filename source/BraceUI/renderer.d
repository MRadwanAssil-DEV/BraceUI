import bindbc.sdl;
import std.math : PI, cos, fmax, fmin, sin;
import style;

struct Renderer {
    // Mevcut view.d cagrilarinin kirilmamasi icin wrapper
    public static void renderBaseStyle(SDL_Renderer* renderer, ref const Style style) {
        renderSelf(renderer, style);
    }

    // Yalnizca bu Style'in kendi gorsel ozelliklerini cizer (layout alanlarina karismaz)
    public static void renderSelf(SDL_Renderer* renderer, ref const Style style) {
        if (renderer is null) return;

        const float x = style.frame.startX;
        const float y = style.frame.startY;
        const float w = style.frame.width;
        const float h = style.frame.height;

        if (w <= 0.0f || h <= 0.0f) return;

        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);

        const float maxR = 0.5f * fmin(w, h);
        const float r = fmax(0.0f, fmin(style.borderRadius, maxR));
        const float bw = fmax(0.0f, fmin(style.borderWidth, maxR));

        const Color bg = style.backgroundColor;
        if (bg.a > 0) {
            if (r <= 0.0f) {
                fillRect(renderer, x, y, w, h, bg);
            } else {
                fillRoundedRect(renderer, x, y, w, h, r, bg);
            }
        }

        const Color border = style.borderColor;
        if (bw > 0.0f && border.a > 0) {
            if (r <= 0.0f) {
                strokeRect(renderer, x, y, w, h, bw, border);
            } else {
                strokeRoundedRect(renderer, x, y, w, h, r, bw, border);
            }
        }
    }

    private static void fillRect(SDL_Renderer* renderer, float x, float y, float w, float h, Color col) {
        SDL_SetRenderDrawColor(renderer, col.r, col.g, col.b, col.a);
        SDL_FRect rect = SDL_FRect(x, y, w, h);
        SDL_RenderFillRect(renderer, &rect);
    }

    private static void strokeRect(SDL_Renderer* renderer, float x, float y, float w, float h, float bw, Color col) {
        SDL_SetRenderDrawColor(renderer, col.r, col.g, col.b, col.a);

        // Ust ve alt kenarlar
        SDL_FRect top = SDL_FRect(x, y, w, bw);
        SDL_FRect bottom = SDL_FRect(x, y + h - bw, w, bw);
        SDL_RenderFillRect(renderer, &top);
        SDL_RenderFillRect(renderer, &bottom);

        // Sol ve sag ara kenarlar (kose cakismasini onlemek icin bw kadar iceriden)
        const float innerH = h - 2.0f * bw;
        if (innerH > 0.0f) {
            SDL_FRect left = SDL_FRect(x, y + bw, bw, innerH);
            SDL_FRect right = SDL_FRect(x + w - bw, y + bw, bw, innerH);
            SDL_RenderFillRect(renderer, &left);
            SDL_RenderFillRect(renderer, &right);
        }
    }

    private static SDL_FColour toFColour(Color col) {
        SDL_FColour fc;
        fc.r = cast(float) col.r / 255.0f;
        fc.g = cast(float) col.g / 255.0f;
        fc.b = cast(float) col.b / 255.0f;
        fc.a = cast(float) col.a / 255.0f;
        return fc;
    }

    private static SDL_Vertex makeVertex(float x, float y, SDL_FColour col) {
        SDL_Vertex v;
        v.position = SDL_FPoint(x, y);
        v.color = col;
        v.tex_coord = SDL_FPoint(0.0f, 0.0f);
        return v;
    }

    private static void submitGeometry(
        SDL_Renderer* renderer,
        ref SDL_Vertex[] verts,
        ref int[] indices
    ) {
        if (renderer is null || verts.length == 0 || indices.length == 0) return;
        if (!SDL_RenderGeometry(
            renderer,
            null,
            verts.ptr,
            cast(int) verts.length,
            indices.ptr,
            cast(int) indices.length
        )) {
            SDL_Log("SDL_RenderGeometry failed: %s", SDL_GetError());
            throw new Error("");
        }
    }

    // Yuvarlatilmis dolu dikdortgen: orta dikdortgen + yan dikdortgenler + 4 kose yayı
    private static void fillRoundedRect(
        SDL_Renderer* renderer,
        float x,
        float y,
        float w,
        float h,
        float r,
        Color col
    ) {
        const float innerW = w - 2.0f * r;
        const float innerH = h - 2.0f * r;

        if (innerW > 0.0f && innerH > 0.0f) {
            fillRect(renderer, x + r, y + r, innerW, innerH, col);
        }
        if (innerW > 0.0f) {
            fillRect(renderer, x + r, y, innerW, r, col);
            fillRect(renderer, x + r, y + h - r, innerW, r, col);
        }
        if (innerH > 0.0f) {
            fillRect(renderer, x, y + r, r, innerH, col);
            fillRect(renderer, x + w - r, y + r, r, innerH, col);
        }

        enum int segments = 12;
        const SDL_FColour sdlCol = toFColour(col);

        // Saat yonu: sag-ust, sol-ust, sol-alt, sag-alt
        const float[2][4] centers = [
            [x + w - r, y + r],
            [x + r,     y + r],
            [x + r,     y + h - r],
            [x + w - r, y + h - r]
        ];
        const float[2][4] angles = [
            [-PI * 0.5f, 0.0f],
            [-PI,        -PI * 0.5f],
            [PI * 0.5f,  PI],
            [0.0f,       PI * 0.5f]
        ];

        SDL_Vertex[] verts;
        int[] indices;

        for (int c = 0; c < 4; c++) {
            const float cx = centers[c][0];
            const float cy = centers[c][1];
            const float a0 = angles[c][0];
            const float a1 = angles[c][1];

            const int centerIdx = cast(int) verts.length;
            verts ~= makeVertex(cx, cy, sdlCol);

            const int arcStartIdx = cast(int) verts.length;
            for (int s = 0; s <= segments; s++) {
                const float t = cast(float) s / cast(float) segments;
                const float ang = a0 + (a1 - a0) * t;
                verts ~= makeVertex(cx + cos(ang) * r, cy + sin(ang) * r, sdlCol);
            }

            for (int s = 0; s < segments; s++) {
                indices ~= centerIdx;
                indices ~= arcStartIdx + s;
                indices ~= arcStartIdx + s + 1;
            }
        }

        submitGeometry(renderer, verts, indices);
    }

    // Yuvarlatilmis kenarlik: 4 duz kenar + 4 kose yay bandi
    private static void strokeRoundedRect(
        SDL_Renderer* renderer,
        float x,
        float y,
        float w,
        float h,
        float r,
        float bw,
        Color col
    ) {
        const float innerW = w - 2.0f * r;
        const float innerH = h - 2.0f * r;

        if (innerW > 0.0f) {
            fillRect(renderer, x + r, y, innerW, bw, col);
            fillRect(renderer, x + r, y + h - bw, innerW, bw, col);
        }
        if (innerH > 0.0f) {
            fillRect(renderer, x, y + r, bw, innerH, col);
            fillRect(renderer, x + w - bw, y + r, bw, innerH, col);
        }

        enum int segments = 12;
        const SDL_FColour sdlCol = toFColour(col);
        const float innerR = fmax(0.0f, r - bw);

        const float[2][4] centers = [
            [x + w - r, y + r],
            [x + r,     y + r],
            [x + r,     y + h - r],
            [x + w - r, y + h - r]
        ];
        const float[2][4] angles = [
            [-PI * 0.5f, 0.0f],
            [-PI,        -PI * 0.5f],
            [PI * 0.5f,  PI],
            [0.0f,       PI * 0.5f]
        ];

        SDL_Vertex[] verts;
        int[] indices;

        for (int c = 0; c < 4; c++) {
            const float cx = centers[c][0];
            const float cy = centers[c][1];
            const float a0 = angles[c][0];
            const float a1 = angles[c][1];
            const int baseIdx = cast(int) verts.length;

            for (int s = 0; s <= segments; s++) {
                const float t = cast(float) s / cast(float) segments;
                const float ang = a0 + (a1 - a0) * t;
                const float ca = cos(ang);
                const float sa = sin(ang);

                verts ~= makeVertex(cx + ca * r, cy + sa * r, sdlCol);
                verts ~= makeVertex(cx + ca * innerR, cy + sa * innerR, sdlCol);
            }

            for (int s = 0; s < segments; s++) {
                const int o0 = baseIdx + s * 2;
                const int i0 = o0 + 1;
                const int o1 = baseIdx + (s + 1) * 2;
                const int i1 = o1 + 1;

                indices ~= o0;
                indices ~= i0;
                indices ~= o1;

                indices ~= o1;
                indices ~= i0;
                indices ~= i1;
            }
        }

        submitGeometry(renderer, verts, indices);
    }
}