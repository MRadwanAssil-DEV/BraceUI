module braceui.brace_renderer.brace_renderer;

import braceui.style.style;
import braceui.view.view;

import bindbc.sdl;

import std.algorithm.comparison : clamp, max, min;
import std.math : PI, abs, cos, floor, pow, round, sin;
import std.string : toStringz;

private float sgnf(float v) {
    if (v > 0.0f) return 1.0f;
    if (v < 0.0f) return -1.0f;
    return 0.0f;
}

private struct UnitPoint {
    float x;
    float y;
}

public class BraceRenderer {
    private CORNER_RADIUS_TYPE cachedCornerType = CORNER_RADIUS_TYPE.SQUIRCLE;
    private float cachedRadiusInput = 0.0f;
    private float cachedExponent = 2.0f / 2.6f;
    private float cachedAaWidth = 0.8f;
    private int cachedSegs = 24;

    private SDL_FColor solidColor;
    private SDL_FColor edgeOuterColor;
    private ubyte rByte = 0;
    private ubyte gByte = 0;
    private ubyte bByte = 0;
    private ubyte aByte = 0;
    private float baseAlpha = 0.0f;

    private UnitPoint[][4] unitInnerPoints;
    private UnitPoint[][4] unitOuterPoints;

    private float[4] cornerStartAngles;
    private float[4] cornerCosStart;
    private float[4] cornerSinStart;
    private float[4] cornerCosEnd;
    private float[4] cornerSinEnd;
    private float[4] cornerMidCos;
    private float[4] cornerMidSin;

    private SDL_Vertex[] verts;
    private int[] indices;

    private string cachedText = "";
    private float cachedTextScale = 1.0f;
    private float cachedTextWidth = 0.0f;
    private float cachedTextHeight = 0.0f;
    private Color cachedTextColor = Color(255, 255, 255, 255);
    private bool textDirty = true;

    private static immutable float DEBUG_CHAR_W = 8.0f;
    private static immutable float DEBUG_CHAR_H = 8.0f;

    public this() {
        cornerStartAngles = [
            0.0f,
            cast(float)(PI * 0.5),
            cast(float)PI,
            cast(float)(PI * 1.5),
        ];

        for (int c = 0; c < 4; ++c) {
            float a0 = cornerStartAngles[c];
            float a1 = a0 + cast(float)(PI * 0.5);
            float mid = (a0 + a1) * 0.5f;
            cornerCosStart[c] = cos(a0);
            cornerSinStart[c] = sin(a0);
            cornerCosEnd[c] = cos(a1);
            cornerSinEnd[c] = sin(a1);
            cornerMidCos[c] = cos(mid);
            cornerMidSin[c] = sin(mid);
        }
    }

    public float measureTextWidth(string text, float scale = 1.0f) const {
        if (text.length == 0) return 0.0f;
        float s = max(0.1f, scale);
        return cast(float) text.length * DEBUG_CHAR_W * s;
    }

    public float measureTextHeight(string text, float scale = 1.0f) const {
        if (text.length == 0) return 0.0f;
        float s = max(0.1f, scale);
        return DEBUG_CHAR_H * s;
    }

    public void calculateText(
        string text,
        float scale = 1.0f,
        Color textColor = Color(255, 255, 255, 255)
    ) {
        float safeScale = max(0.1f, scale);

        if (!textDirty &&
            cachedText == text &&
            cachedTextScale == safeScale &&
            cachedTextColor.red == textColor.red &&
            cachedTextColor.green == textColor.green &&
            cachedTextColor.blue == textColor.blue &&
            cachedTextColor.alpha == textColor.alpha) {
            return;
        }

        cachedText = text;
        cachedTextScale = safeScale;
        cachedTextColor = textColor;

        if (cachedText.length == 0) {
            cachedTextWidth = 0.0f;
            cachedTextHeight = 0.0f;
            textDirty = false;
            return;
        }

        cachedTextWidth = measureTextWidth(cachedText, cachedTextScale);
        cachedTextHeight = measureTextHeight(cachedText, cachedTextScale);
        textDirty = false;
    }

    public void renderText(SDL_Renderer* renderer, Style style) {
        if (renderer is null || cachedText.length == 0) return;

        if (textDirty) {
            calculateText(cachedText, cachedTextScale, cachedTextColor);
        }

        float boxX = style.boxFrame.beginX;
        float boxY = style.boxFrame.beginY;
        float boxW = style.boxFrame.width;
        float boxH = style.boxFrame.height;

        if (boxW <= 0.0f || boxH <= 0.0f) return;

        float pad = style.padding.all;
        float innerX = boxX + pad;
        float innerY = boxY + pad;
        float innerW = max(0.0f, boxW - pad * 2.0f);
        float innerH = max(0.0f, boxH - pad * 2.0f);

        float targetX = round(innerX + max(0.0f, (innerW - cachedTextWidth) * 0.5f));
        float targetY = round(innerY + max(0.0f, (innerH - cachedTextHeight) * 0.5f));

        float prevScaleX = 1.0f;
        float prevScaleY = 1.0f;
        SDL_GetRenderScale(renderer, &prevScaleX, &prevScaleY);

        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        SDL_SetRenderScale(renderer, cachedTextScale, cachedTextScale);
        scope(exit) SDL_SetRenderScale(renderer, prevScaleX, prevScaleY);

        SDL_SetRenderDrawColor(
            renderer,
            cachedTextColor.red,
            cachedTextColor.green,
            cachedTextColor.blue,
            cachedTextColor.alpha
        );
        SDL_RenderDebugText(
            renderer,
            targetX / cachedTextScale,
            targetY / cachedTextScale,
            cachedText.toStringz()
        );
    }

    public void calculateRenderStyle(Style style) {
        rByte = style.backgroundColor.red;
        gByte = style.backgroundColor.green;
        bByte = style.backgroundColor.blue;
        aByte = style.backgroundColor.alpha;

        baseAlpha = aByte / 255.0f;
        float rBase = rByte / 255.0f;
        float gBase = gByte / 255.0f;
        float bBase = bByte / 255.0f;

        solidColor = SDL_FColor(rBase, gBase, bBase, baseAlpha);
        edgeOuterColor = SDL_FColor(rBase, gBase, bBase, 0.0f);

        cachedCornerType = style.cornerRadius.cornerRadiusType;
        cachedRadiusInput = style.cornerRadius.all;
        cachedAaWidth = 0.8f;

        float n = 2.0f;
        final switch (cachedCornerType) {
            case CORNER_RADIUS_TYPE.SQUIRCLE:
                n = 2.6f;
                break;
            case CORNER_RADIUS_TYPE.ROUND:
            case CORNER_RADIUS_TYPE.CIRCLE:
            case CORNER_RADIUS_TYPE.CUT:
                n = 2.0f;
                break;
        }
        cachedExponent = 2.0f / n;

        float refRadius = (cachedCornerType == CORNER_RADIUS_TYPE.CIRCLE)
            ? 32.0f
            : clamp(cachedRadiusInput, 0.0f, 64.0f);
        cachedSegs = cast(int) clamp(floor(refRadius * 2.0f), 16.0f, 64.0f);

        int count = cachedSegs + 1;
        for (int c = 0; c < 4; ++c) {
            unitInnerPoints[c].length = count;
            unitOuterPoints[c].length = count;
        }

        if (cachedCornerType == CORNER_RADIUS_TYPE.CUT) {
            return;
        }

        float step = cast(float)(PI * 0.5) / cachedSegs;
        for (int c = 0; c < 4; ++c) {
            float startAng = cornerStartAngles[c];
            for (int i = 0; i <= cachedSegs; ++i) {
                float ang = startAng + step * i;
                float cs = cos(ang);
                float sn = sin(ang);
                float ux = sgnf(cs) * pow(abs(cs), cachedExponent);
                float uy = sgnf(sn) * pow(abs(sn), cachedExponent);

                unitInnerPoints[c][i] = UnitPoint(ux, uy);
                unitOuterPoints[c][i] = UnitPoint(ux, uy);
            }
        }
    }

    public void render(SDL_Renderer* renderer, Style style) {
        if (renderer is null || baseAlpha <= 0.0f) return;

        float x = style.boxFrame.beginX;
        float y = style.boxFrame.beginY;
        float w = style.boxFrame.width;
        float h = style.boxFrame.height;

        if (w <= 0.0f || h <= 0.0f) return;

        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);

        float maxR = min(w, h) * 0.5f;
        float r = 0.0f;

        final switch (cachedCornerType) {
            case CORNER_RADIUS_TYPE.ROUND:
            case CORNER_RADIUS_TYPE.SQUIRCLE:
            case CORNER_RADIUS_TYPE.CUT:
                r = clamp(style.cornerRadius.all, 0.0f, maxR);
                break;
            case CORNER_RADIUS_TYPE.CIRCLE:
                r = maxR;
                break;
        }

        verts.length = 0;
        indices.length = 0;

        void addQuad(float x0, float y0, float x1, float y1) {
            if (x1 <= x0 || y1 <= y0) return;
            int baseIdx = cast(int) verts.length;
            verts ~= SDL_Vertex(SDL_FPoint(x0, y0), solidColor, SDL_FPoint(0.0f, 0.0f));
            verts ~= SDL_Vertex(SDL_FPoint(x1, y0), solidColor, SDL_FPoint(0.0f, 0.0f));
            verts ~= SDL_Vertex(SDL_FPoint(x1, y1), solidColor, SDL_FPoint(0.0f, 0.0f));
            verts ~= SDL_Vertex(SDL_FPoint(x0, y1), solidColor, SDL_FPoint(0.0f, 0.0f));
            indices ~= [
                baseIdx, baseIdx + 1, baseIdx + 2,
                baseIdx, baseIdx + 2, baseIdx + 3,
            ];
        }

        void addEdgeAa(float x0, float y0, float x1, float y1, float nx, float ny) {
            int b = cast(int) verts.length;
            verts ~= SDL_Vertex(SDL_FPoint(x0, y0), solidColor, SDL_FPoint(0.0f, 0.0f));
            verts ~= SDL_Vertex(SDL_FPoint(x1, y1), solidColor, SDL_FPoint(0.0f, 0.0f));
            verts ~= SDL_Vertex(SDL_FPoint(x1 + nx * cachedAaWidth, y1 + ny * cachedAaWidth), edgeOuterColor, SDL_FPoint(0.0f, 0.0f));
            verts ~= SDL_Vertex(SDL_FPoint(x0 + nx * cachedAaWidth, y0 + ny * cachedAaWidth), edgeOuterColor, SDL_FPoint(0.0f, 0.0f));
            indices ~= [b, b + 1, b + 2, b, b + 2, b + 3];
        }

        if (r <= 0.0f) {
            addQuad(x, y, x + w, y + h);
            addEdgeAa(x, y, x + w, y, 0.0f, -1.0f);
            addEdgeAa(x + w, y + h, x, y + h, 0.0f, 1.0f);
            addEdgeAa(x, y + h, x, y, -1.0f, 0.0f);
            addEdgeAa(x + w, y, x + w, y + h, 1.0f, 0.0f);

            SDL_RenderGeometry(
                renderer,
                null,
                verts.ptr,
                cast(int) verts.length,
                indices.ptr,
                cast(int) indices.length
            );
            return;
        }

        float innerLeft = x + r;
        float innerRight = x + w - r;
        float innerTop = y + r;
        float innerBottom = y + h - r;

        addQuad(innerLeft, y, innerRight, y + h);
        addQuad(x, innerTop, innerLeft, innerBottom);
        addQuad(innerRight, innerTop, x + w, innerBottom);

        if (innerRight > innerLeft) {
            addEdgeAa(innerLeft, y, innerRight, y, 0.0f, -1.0f);
            addEdgeAa(innerRight, y + h, innerLeft, y + h, 0.0f, 1.0f);
        }
        if (innerBottom > innerTop) {
            addEdgeAa(x + w, innerTop, x + w, innerBottom, 1.0f, 0.0f);
            addEdgeAa(x, innerBottom, x, innerTop, -1.0f, 0.0f);
        }

        float[4] cxArr = [innerRight, innerLeft, innerLeft, innerRight];
        float[4] cyArr = [innerBottom, innerBottom, innerTop, innerTop];

        final switch (cachedCornerType) {
            case CORNER_RADIUS_TYPE.CUT: {
                for (int c = 0; c < 4; ++c) {
                    float cx = cxArr[c];
                    float cy = cyArr[c];

                    float p0x = cx + cornerCosStart[c] * r;
                    float p0y = cy + cornerSinStart[c] * r;
                    float p1x = cx + cornerCosEnd[c] * r;
                    float p1y = cy + cornerSinEnd[c] * r;

                    int centerIdx = cast(int) verts.length;
                    verts ~= SDL_Vertex(SDL_FPoint(cx, cy), solidColor, SDL_FPoint(0.0f, 0.0f));
                    int v0 = cast(int) verts.length;
                    verts ~= SDL_Vertex(SDL_FPoint(p0x, p0y), solidColor, SDL_FPoint(0.0f, 0.0f));
                    int v1 = cast(int) verts.length;
                    verts ~= SDL_Vertex(SDL_FPoint(p1x, p1y), solidColor, SDL_FPoint(0.0f, 0.0f));
                    indices ~= [centerIdx, v0, v1];

                    float outNx = cornerMidCos[c];
                    float outNy = cornerMidSin[c];

                    int o0 = cast(int) verts.length;
                    verts ~= SDL_Vertex(SDL_FPoint(p0x + outNx * cachedAaWidth, p0y + outNy * cachedAaWidth), edgeOuterColor, SDL_FPoint(0.0f, 0.0f));
                    int o1 = cast(int) verts.length;
                    verts ~= SDL_Vertex(SDL_FPoint(p1x + outNx * cachedAaWidth, p1y + outNy * cachedAaWidth), edgeOuterColor, SDL_FPoint(0.0f, 0.0f));
                    indices ~= [v0, o0, o1, v0, o1, v1];
                }
                break;
            }

            case CORNER_RADIUS_TYPE.ROUND:
            case CORNER_RADIUS_TYPE.SQUIRCLE:
            case CORNER_RADIUS_TYPE.CIRCLE: {
                int segs = cachedSegs;
                float outerScale = (r > 0.0f) ? ((r + cachedAaWidth) / r) : 1.0f;

                for (int c = 0; c < 4; ++c) {
                    float cx = cxArr[c];
                    float cy = cyArr[c];

                    int centerIdx = cast(int) verts.length;
                    verts ~= SDL_Vertex(SDL_FPoint(cx, cy), solidColor, SDL_FPoint(0.0f, 0.0f));

                    int innerRingStart = cast(int) verts.length;
                    int outerRingStart = innerRingStart + (segs + 1);

                    for (int i = 0; i <= segs; ++i) {
                        UnitPoint up = unitInnerPoints[c][i];
                        verts ~= SDL_Vertex(
                            SDL_FPoint(cx + up.x * r, cy + up.y * r),
                            solidColor,
                            SDL_FPoint(0.0f, 0.0f)
                        );
                    }

                    for (int i = 0; i <= segs; ++i) {
                        UnitPoint up = unitOuterPoints[c][i];
                        float scaledR = r * outerScale;
                        verts ~= SDL_Vertex(
                            SDL_FPoint(cx + up.x * scaledR, cy + up.y * scaledR),
                            edgeOuterColor,
                            SDL_FPoint(0.0f, 0.0f)
                        );
                    }

                    for (int i = 0; i < segs; ++i) {
                        int in0 = innerRingStart + i;
                        int in1 = innerRingStart + i + 1;
                        int out0 = outerRingStart + i;
                        int out1 = outerRingStart + i + 1;

                        indices ~= [centerIdx, in0, in1];
                        indices ~= [in0, out0, out1, in0, out1, in1];
                    }
                }
                break;
            }
        }

        if (verts.length > 0 && indices.length > 0) {
            SDL_RenderGeometry(
                renderer,
                null,
                verts.ptr,
                cast(int) verts.length,
                indices.ptr,
                cast(int) indices.length
            );
        }
    }
}