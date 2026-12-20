module renderer;

import bindbc.sdl;
import std.algorithm.comparison : min, max;
import std.math : cos, sin, PI;
import style;

public struct ScaledRect {
    float x;
    float y;
    float width;
    float height;
}

public class Renderer {
    public static ScaledRect getScaledBounds(ref const Style style, ref const LayoutFrame layout) {
        immutable float sx = max(0.0f, style.transform.scaleX);
        immutable float sy = max(0.0f, style.transform.scaleY);

        immutable float baseX = layout.beginX + style.transform.transformX;
        immutable float baseY = layout.beginY + style.transform.transformY;
        immutable float baseW = layout.width;
        immutable float baseH = layout.height;

        immutable float cx = baseX + baseW * 0.5f;
        immutable float cy = baseY + baseH * 0.5f;

        immutable float sw = baseW * sx;
        immutable float sh = baseH * sy;

        return ScaledRect(
            cx - sw * 0.5f,
            cy - sh * 0.5f,
            sw,
            sh
        );
    }

    public static ScaledRect resolveChildBounds(
        ref const Style childStyle,
        ref const LayoutFrame childLayout,
        ref const ScaledRect parentBounds,
        float parentScaleX = 1.0f,
        float parentScaleY = 1.0f,
        bool childLayoutIsRelativeToParent = false
    ) {
        immutable float psx = max(0.0f, parentScaleX);
        immutable float psy = max(0.0f, parentScaleY);

        immutable float parentCenterX = parentBounds.x + parentBounds.width * 0.5f;
        immutable float parentCenterY = parentBounds.y + parentBounds.height * 0.5f;

        immutable float rawX = childLayoutIsRelativeToParent
            ? (parentBounds.x + childLayout.beginX * psx + childStyle.transform.transformX)
            : (childLayout.beginX + childStyle.transform.transformX);
        immutable float rawY = childLayoutIsRelativeToParent
            ? (parentBounds.y + childLayout.beginY * psy + childStyle.transform.transformY)
            : (childLayout.beginY + childStyle.transform.transformY);

        immutable float scaledBaseW = childLayout.width * psx;
        immutable float scaledBaseH = childLayout.height * psy;

        // Parent'in merkez anchor'indan olan mesafeyi parent scale ile olcekle
        immutable float deltaX = (rawX - parentCenterX) * psx;
        immutable float deltaY = (rawY - parentCenterY) * psy;

        immutable float posX = parentCenterX + deltaX;
        immutable float posY = parentCenterY + deltaY;

        // Cocugun kendi scaleX / scaleY degeri varsa kendi merkezine gore olcekle
        immutable float csx = max(0.0f, childStyle.transform.scaleX);
        immutable float csy = max(0.0f, childStyle.transform.scaleY);

        immutable float finalW = scaledBaseW * csx;
        immutable float finalH = scaledBaseH * csy;

        immutable float childCenterX = posX + scaledBaseW * 0.5f;
        immutable float childCenterY = posY + scaledBaseH * 0.5f;

        return ScaledRect(
            childCenterX - finalW * 0.5f,
            childCenterY - finalH * 0.5f,
            finalW,
            finalH
        );
    }

    public static ScaledRect getScaledContentBounds(ref const Style style, ref const LayoutFrame layout) {
        immutable ScaledRect box = getScaledBounds(style, layout);
        immutable float sx = max(0.0f, style.transform.scaleX);
        immutable float sy = max(0.0f, style.transform.scaleY);

        immutable float padLeft = style.padding.left * sx;
        immutable float padRight = style.padding.right * sx;
        immutable float padTop = style.padding.top * sy;
        immutable float padBottom = style.padding.bottom * sy;

        immutable float innerW = max(0.0f, box.width - padLeft - padRight);
        immutable float innerH = max(0.0f, box.height - padTop - padBottom);

        return ScaledRect(
            box.x + padLeft,
            box.y + padTop,
            innerW,
            innerH
        );
    }

    public static void drawCenteredText(
        SDL_Renderer* renderer,
        const(char)[] text,
        float boxX,
        float boxY,
        float boxW,
        float boxH,
        Color color,
        float scale = 1.0f
    ) {
        immutable float textW = cast(float) text.length * 8.0f * scale;
        immutable float textH = 8.0f * scale;
        immutable float tx = boxX + (boxW - textW) * 0.5f;
        immutable float ty = boxY + (boxH - textH) * 0.5f;
        Renderer.drawText(renderer, text, tx, ty, color, scale);
    }

    private static char[] s_textBuf;

    public static void drawText(
        SDL_Renderer* renderer,
        const(char)[] text,
        float x,
        float y,
        Color color,
        float scale = 1.0f
    ) {
        if (renderer is null || text.length == 0 || color.alpha == 0 || scale <= 0.0f) return;

        immutable size_t needed = text.length + 1;
        if (s_textBuf.length < needed) {
            s_textBuf.length = needed;
        }
        s_textBuf[0 .. text.length] = text[0 .. text.length];
        s_textBuf[text.length] = '\0';

        SDL_SetRenderScale(renderer, scale, scale);
        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        SDL_SetRenderDrawColor(renderer, color.red, color.green, color.blue, color.alpha);
        SDL_RenderDebugText(renderer, x / scale, y / scale, s_textBuf.ptr);
        SDL_SetRenderScale(renderer, 1.0f, 1.0f);
    }

    public static void renderBounds(
        SDL_Renderer* renderer,
        ref const Style style,
        ref const ScaledRect bounds,
        float effectiveScale = 1.0f
    ) {
        if (renderer is null || style.backgroundColor.alpha == 0) return;

        immutable float x = bounds.x;
        immutable float y = bounds.y;
        immutable float w = bounds.width;
        immutable float h = bounds.height;

        if (w <= 0 || h <= 0 || effectiveScale <= 0.0f) return;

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

        immutable float r = min(cast(float) style.borderRadius * effectiveScale, min(w, h) * 0.5f);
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
        immutable float[4] startAngle = [
            -cast(float)(PI * 0.5),
            0.0f,
            cast(float)(PI * 0.5),
            cast(float) PI
        ];

        int vIdx = 1;
        foreach (corner; 0 .. 4) {
            foreach (sIdx; 0 .. segments + 1) {
                immutable float angle = startAngle[corner] + (cast(float) sIdx / segments) * cast(float)(PI * 0.5);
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

    public static void renderStyle(SDL_Renderer* renderer, ref const Style style, ref const LayoutFrame layout) {
        if (renderer is null || style.backgroundColor.alpha == 0) return;
        if (layout.width <= 0 || layout.height <= 0) return;

        immutable float sx = max(0.0f, style.transform.scaleX);
        immutable float sy = max(0.0f, style.transform.scaleY);
        if (sx <= 0.0f || sy <= 0.0f) return;

        immutable ScaledRect bounds = getScaledBounds(style, layout);
        renderBounds(renderer, style, bounds, min(sx, sy));
    }
}