module silicon_ui;

import std.conv : to;

import bindbc.sdl;

import std.algorithm.comparison : max, min, clamp;
import std.math : PI, abs, cos, floor, isFinite, isNaN, pow, round, sin, exp;
import std.string : fromStringz, toStringz;
import std.utf : utfCount = count;

import std.algorithm : filter;
import std.algorithm.searching : any, canFind;
import std.array : array;

import std.algorithm : clamp;
import std.functional : toDelegate;

public import std.functional : toDelegate;

import std.meta : AliasSeq;
import std.traits : hasUDA;

enum EntryPoint;

template FindMainActivity(alias Mod) {
    private template Impl(size_t i, Members...) {
        static if (i == Members.length) {
            static assert(false, "No class annotated with @EntryPoint found in " ~ Mod.stringof ~ ".");
        } else {
            enum name = Members[i];
            static if (__traits(compiles, __traits(getMember, Mod, name))) {
                alias sym = __traits(getMember, Mod, name);
                static if (is(sym == class) && hasUDA!(sym, EntryPoint)) {
                    alias Impl = sym;
                } else {
                    alias Impl = Impl!(i + 1, Members);
                }
            } else {
                alias Impl = Impl!(i + 1, Members);
            }
        }
    }

    alias FindMainActivity = Impl!(0, __traits(allMembers, Mod));
}

void runEntryPoint(alias Mod)() {
    alias Activity = FindMainActivity!Mod;
    new Activity().runApplication();
}

public struct WindowProperties {
    public bool isRunning = false;
    public string title = "SiliconUI";
    public int height = 800;
    public int width = 600;
    public uint targetFPS = 120;
}

public class SDLWindowManager {
    protected SDL_Window* window;
    protected SDL_Renderer* renderer;
    protected SDL_Event event;
    protected WindowProperties windowProperties;
    protected bool videoInitialized = false;

    public this(WindowProperties windowProperties) {
        this.windowProperties = windowProperties;
    }

    protected void throwSDLError() {
        auto errorPtr = SDL_GetError();
        string errorMessage;
        if (errorPtr !is null) errorMessage = errorPtr.fromStringz().idup;
        else errorMessage = "Unexpected SDL Error";
        throw new Exception("SDL: " ~ errorMessage);
    }

    public void initializeVideo() {
        if (this.videoInitialized) return;
        static if (__traits(compiles, loadSDL())) {
            if (loadSDL() != LoadMsg.success) throw new Exception("Failed to load the SDL library");
        }
        if (!SDL_Init(SDL_INIT_VIDEO)) this.throwSDLError();
        this.videoInitialized = true;
    }

    public void createWindow() {
        this.initializeVideo();
        immutable const(char*) title = this.windowProperties.title.toStringz();

        SDL_WindowFlags flags = SDL_WINDOW_RESIZABLE;
        int width = this.windowProperties.width;
        int height = this.windowProperties.height;

        version (Android) {
            enum bool isMobile = true;
        } else version (iOS) {
            enum bool isMobile = true;
        } else {
            enum bool isMobile = false;
        }

        static if (isMobile) {
            flags |= SDL_WINDOW_FULLSCREEN;

            const SDL_DisplayID displayId = SDL_GetPrimaryDisplay();
            const SDL_DisplayMode* mode = displayId != 0 ? SDL_GetCurrentDisplayMode(displayId) : null;
            if (mode !is null) {
                width = mode.w;
                height = mode.h;
                this.windowProperties.width = width;
                this.windowProperties.height = height;
            }
        }

        this.window = SDL_CreateWindow(title, width, height, flags);
        if (this.window is null) this.throwSDLError();

        static if (!isMobile) {
            SDL_RaiseWindow(this.window);
        }
    }

    public void createRenderer() {
        this.renderer = SDL_CreateRenderer(this.window, null);
        if (this.renderer is null) this.throwSDLError();
        SDL_SetRenderVSync(this.renderer, 1);
        SDL_SetRenderDrawBlendMode(this.renderer, SDL_BLENDMODE_BLEND);
    }

    public void quitSDL() {
        this.windowProperties.isRunning = false;
        if (this.renderer !is null) {
            SDL_DestroyRenderer(this.renderer);
            this.renderer = null;
        }
        if (this.window !is null) {
            SDL_DestroyWindow(this.window);
            this.window = null;
        }
        if (this.videoInitialized) {
            SDL_Quit();
            this.videoInitialized = false;
        }
    }

    public void stopRenderingLoop() {
        this.windowProperties.isRunning = false;
    }

    public void startRenderingLoop(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
        scope(exit) this.quitSDL();
        this.windowProperties.isRunning = true;
        while (this.windowProperties.isRunning) callback(this.renderer, this.event);
    }
}

public class Viewport {
    protected SDLWindowManager sdlWindowManager;
    protected WindowProperties windowProperties;
    protected void delegate(SDL_Renderer* renderer, SDL_Event event) rendererLoopCallback;

    public void setWindowProperties(WindowProperties windowProperties) {
        this.windowProperties = windowProperties;
    }

    public void setRendererLoopCallback(void delegate(SDL_Renderer* renderer, SDL_Event event) callback) {
        this.rendererLoopCallback = callback;
    }

    public void initializeWindow() {
        this.sdlWindowManager = new SDLWindowManager(this.windowProperties);
        scope(failure) this.sdlWindowManager.quitSDL();
        this.sdlWindowManager.createWindow();
        this.sdlWindowManager.createRenderer();
        this.sdlWindowManager.startRenderingLoop(this.rendererLoopCallback);
    }

    public void closeWindow() {
        this.sdlWindowManager.stopRenderingLoop();
    }
}

public class SiliconRenderer {
    private CORNER_RADIUS_TYPE cachedCornerType = CORNER_RADIUS_TYPE.SQUIRCLE;
    private float cachedExponent = 2.0f / 2.6f;
    private float cachedAaWidth = 0.8f;
    private int cachedSegs = 24;

    private SDL_FColor solidColor;
    private SDL_FColor edgeOuterColor;
    private float baseAlpha = 0.0f;

    private UnitPoint[][4] unitPoints;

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
    private SDL_Texture* textTexture;
    private Color cachedTextColor = Color(255, 255, 255, 255);

    private static immutable float DEBUG_CHAR_W = 8.0f;
    private static immutable float DEBUG_CHAR_H = 8.0f;

    private struct Vec2 {
        float x;
        float y;
    }

    public this() {
        cornerStartAngles = [0.0f, cast(float)(PI * 0.5), cast(float)PI, cast(float)(PI * 1.5)];

        for (int c = 0; c < 4; ++c) {
            const float a0 = cornerStartAngles[c];
            const float a1 = a0 + cast(float)(PI * 0.5);
            const float mid = (a0 + a1) * 0.5f;
            cornerCosStart[c] = cos(a0);
            cornerSinStart[c] = sin(a0);
            cornerCosEnd[c] = cos(a1);
            cornerSinEnd[c] = sin(a1);
            cornerMidCos[c] = cos(mid);
            cornerMidSin[c] = sin(mid);
        }
    }

    private float[4] resolveCornerRadii(CornerRadius cr, float w, float h) const {
        float maxR = max(0.0f, min(w, h) * 0.5f);
        if (cr.cornerRadiusType == CORNER_RADIUS_TYPE.CIRCLE) {
            return [maxR, maxR, maxR, maxR];
        }

        float[4] raw = [
            max(0.0f, cr.bottomRight),
            max(0.0f, cr.bottomLeft),
            max(0.0f, cr.topLeft),
            max(0.0f, cr.topRight),
        ];

        float topSum = raw[2] + raw[3];
        float bottomSum = raw[1] + raw[0];
        float leftSum = raw[2] + raw[1];
        float rightSum = raw[3] + raw[0];

        float scale = 1.0f;
        if (w > 0.0f) {
            if (topSum > w) scale = min(scale, w / topSum);
            if (bottomSum > w) scale = min(scale, w / bottomSum);
        }
        if (h > 0.0f) {
            if (leftSum > h) scale = min(scale, h / leftSum);
            if (rightSum > h) scale = min(scale, h / rightSum);
        }

        for (int i = 0; i < 4; ++i) {
            raw[i] = min(raw[i] * scale, maxR);
        }
        return raw;
    }

    public float measureTextWidth(string text, float scale = 1.0f) const {
        if (text.length == 0) return 0.0f;
        return cast(float)utfCount(text) * DEBUG_CHAR_W * max(0.1f, scale);
    }

    public float measureTextHeight(string text, float scale = 1.0f) const {
        if (text.length == 0) return 0.0f;
        return DEBUG_CHAR_H * max(0.1f, scale);
    }

    public void calculateText(string text, float scale = 1.0f, Color textColor = Color(255, 255, 255, 255)) {
        if (text != cachedText && textTexture !is null) {
            SDL_DestroyTexture(textTexture);
            textTexture = null;
        }
        cachedText = text;
        cachedTextScale = max(0.1f, scale);
        cachedTextColor = textColor;
        cachedTextWidth = measureTextWidth(cachedText, cachedTextScale);
        cachedTextHeight = measureTextHeight(cachedText, cachedTextScale);
    }

    private bool applyClip(SDL_Renderer* renderer, BoxStyle style, Matrix matrix) {
        const crop = style.crop;
        if (crop.fromEndX <= 0.0f && crop.fromEndY <= 0.0f) return false;

        const frame = style.frame;
        const float right = frame.beginX + max(0.0f, frame.width - crop.fromEndX);
        const float bottom = frame.beginY + max(0.0f, frame.height - crop.fromEndY);

        SDL_FPoint[4] corners = [
            matrix.apply(frame.beginX, frame.beginY), matrix.apply(right, frame.beginY),
            matrix.apply(right, bottom), matrix.apply(frame.beginX, bottom),
        ];
        float minX = corners[0].x, maxX = corners[0].x;
        float minY = corners[0].y, maxY = corners[0].y;
        foreach (corner; corners) {
            minX = min(minX, corner.x);
            maxX = max(maxX, corner.x);
            minY = min(minY, corner.y);
            maxY = max(maxY, corner.y);
        }

        SDL_Rect clip = SDL_Rect(cast(int)floor(minX), cast(int)floor(minY),
            cast(int)(maxX - minX), cast(int)(maxY - minY));
        SDL_SetRenderClipRect(renderer, &clip);
        return true;
    }

    private void createTextTexture(SDL_Renderer* renderer) {
        int width = cast(int)(utfCount(cachedText) * DEBUG_CHAR_W);
        textTexture = SDL_CreateTexture(renderer, SDL_PIXELFORMAT_RGBA8888,
            SDL_TEXTUREACCESS_TARGET, width, cast(int)DEBUG_CHAR_H);
        if (textTexture is null) return;

        SDL_SetTextureBlendMode(textTexture, SDL_BLENDMODE_BLEND);
        SDL_SetTextureScaleMode(textTexture, SDL_SCALEMODE_NEAREST);

        auto previous = SDL_GetRenderTarget(renderer);
        SDL_SetRenderTarget(renderer, textTexture);
        SDL_SetRenderDrawColor(renderer, 0, 0, 0, 0);
        SDL_RenderClear(renderer);
        SDL_SetRenderDrawColor(renderer, 255, 255, 255, 255);
        SDL_RenderDebugText(renderer, 0.0f, 0.0f, cachedText.toStringz());
        SDL_SetRenderTarget(renderer, previous);
    }

    public void renderText(SDL_Renderer* renderer, BoxStyle style, Matrix matrix, float opacity = 1.0f) {
        if (renderer is null || cachedText.length == 0) return;

        const frame = style.frame;
        if (frame.width <= 0.0f || frame.height <= 0.0f) return;

        if (textTexture is null) createTextTexture(renderer);
        if (textTexture is null) return;

        const float padLeft = max(0.0f, style.padding.left);
        const float padRight = max(0.0f, style.padding.right);
        const float padTop = max(0.0f, style.padding.top);
        const float padBottom = max(0.0f, style.padding.bottom);

        const float freeW = max(0.0f, frame.width - padLeft - padRight - cachedTextWidth);
        const float innerH = max(0.0f, frame.height - padTop - padBottom);

        float offsetX = 0.0f;
        final switch (style.textAlign) {
            case TEXT_ALIGN.LEFT:
                break;
            case TEXT_ALIGN.CENTER:
                offsetX = freeW * 0.5f;
                break;
            case TEXT_ALIGN.RIGHT:
            case TEXT_ALIGN.JUSTIFY:
                offsetX = freeW;
                break;
        }

        const float x = round(frame.beginX + padLeft + offsetX);
        const float y = round(frame.beginY + padTop + max(0.0f, (innerH - cachedTextHeight) * 0.5f));
        const float right = x + cachedTextWidth;
        const float bottom = y + cachedTextHeight;

        const float op = clamp(opacity, 0.0f, 1.0f);
        SDL_FColor color = toFColor(cachedTextColor);
        color.a *= op;
        SDL_Vertex[4] quad = [
            SDL_Vertex(matrix.apply(x, y), color, SDL_FPoint(0.0f, 0.0f)),
            SDL_Vertex(matrix.apply(right, y), color, SDL_FPoint(1.0f, 0.0f)),
            SDL_Vertex(matrix.apply(right, bottom), color, SDL_FPoint(1.0f, 1.0f)),
            SDL_Vertex(matrix.apply(x, bottom), color, SDL_FPoint(0.0f, 1.0f)),
        ];
        int[6] order = [0, 1, 2, 0, 2, 3];

        const bool clipped = applyClip(renderer, style, matrix);
        scope(exit) if (clipped) SDL_SetRenderClipRect(renderer, null);

        SDL_RenderGeometry(renderer, textTexture, quad.ptr, 4, order.ptr, 6);
    }

    private static SDL_FColor toFColor(Color color) {
        return SDL_FColor(color.red / 255.0f, color.green / 255.0f, color.blue / 255.0f, color.alpha / 255.0f);
    }

    public void calculateRenderStyle(BoxStyle style) {
        const float rBase = style.backgroundColor.red / 255.0f;
        const float gBase = style.backgroundColor.green / 255.0f;
        const float bBase = style.backgroundColor.blue / 255.0f;
        baseAlpha = style.backgroundColor.alpha / 255.0f;

        solidColor = SDL_FColor(rBase, gBase, bBase, baseAlpha);
        edgeOuterColor = SDL_FColor(rBase, gBase, bBase, 0.0f);

        cachedCornerType = style.cornerRadius.cornerRadiusType;
        cachedExponent = cachedCornerType == CORNER_RADIUS_TYPE.SQUIRCLE ? 2.0f / 2.6f : 1.0f;

        const float maxCornerInput = max(
            max(style.cornerRadius.bottomRight, style.cornerRadius.bottomLeft),
            max(style.cornerRadius.topLeft, style.cornerRadius.topRight));
        const float refRadius = cachedCornerType == CORNER_RADIUS_TYPE.CIRCLE
            ? 32.0f
            : clamp(maxCornerInput, 0.0f, 64.0f);
        cachedSegs = cast(int)clamp(floor(refRadius * 2.0f), 16.0f, 64.0f);

        if (cachedCornerType == CORNER_RADIUS_TYPE.CUT) return;

        const float step = cast(float)(PI * 0.5) / cachedSegs;
        for (int c = 0; c < 4; ++c) {
            unitPoints[c].length = cachedSegs + 1;
            for (int i = 0; i <= cachedSegs; ++i) {
                const float ang = cornerStartAngles[c] + step * i;
                const float cs = cos(ang);
                const float sn = sin(ang);
                unitPoints[c][i] = UnitPoint(
                    sgnf(cs) * pow(abs(cs), cachedExponent),
                    sgnf(sn) * pow(abs(sn), cachedExponent));
            }
        }
    }

    private Vec2[] buildCornerPoints(int c, float cx, float cy, float rc, CORNER_RADIUS_TYPE cornerType) const {
        if (rc <= 0.0f) {
            return [Vec2(cx, cy)];
        }

        if (cornerType == CORNER_RADIUS_TYPE.CUT) {
            return [
                Vec2(cx + cornerCosStart[c] * rc, cy + cornerSinStart[c] * rc),
                Vec2(cx + cornerCosEnd[c] * rc, cy + cornerSinEnd[c] * rc),
            ];
        }

        if (cornerType == cachedCornerType && unitPoints[c].length == cachedSegs + 1 && cachedSegs > 0) {
            Vec2[] pts = new Vec2[cachedSegs + 1];
            for (int i = 0; i <= cachedSegs; ++i) {
                pts[i] = Vec2(cx + unitPoints[c][i].x * rc, cy + unitPoints[c][i].y * rc);
            }
            return pts;
        }

        const int segs = max(4, cachedSegs);
        const float expVal = cornerType == CORNER_RADIUS_TYPE.SQUIRCLE ? 2.0f / 2.6f : 1.0f;
        const float step = cast(float)(PI * 0.5) / segs;
        Vec2[] pts = new Vec2[segs + 1];
        for (int i = 0; i <= segs; ++i) {
            const float ang = cornerStartAngles[c] + step * i;
            const float cs = cos(ang);
            const float sn = sin(ang);
            pts[i] = Vec2(
                cx + sgnf(cs) * pow(abs(cs), expVal) * rc,
                cy + sgnf(sn) * pow(abs(sn), expVal) * rc);
        }
        return pts;
    }

    private void addBorderCornerBand(
        int c,
        float outerCx, float outerCy, float outerR,
        float innerCx, float innerCy, float innerR,
        CORNER_RADIUS_TYPE cornerType,
        SDL_FColor color
    ) {
        if (outerR <= 0.0f) return;

        Vec2[] outerPts = buildCornerPoints(c, outerCx, outerCy, outerR, cornerType);
        if (outerPts.length < 2) return;

        if (innerR <= 0.0f) {
            const int pivot = addVertex(innerCx, innerCy, color);
            const int ringStart = cast(int)verts.length;
            foreach (p; outerPts) addVertex(p.x, p.y, color);
            for (int i = 0; i + 1 < cast(int)outerPts.length; ++i) {
                indices ~= [pivot, ringStart + i, ringStart + i + 1];
            }
            return;
        }

        Vec2[] innerPts = buildCornerPoints(c, innerCx, innerCy, innerR, cornerType);
        const int nOuter = cast(int)outerPts.length - 1;
        const int nInner = cast(int)innerPts.length - 1;
        const int steps = max(nOuter, nInner);

        for (int s = 0; s < steps; ++s) {
            const int o0 = (s * nOuter) / steps;
            const int o1 = ((s + 1) * nOuter) / steps;
            const int i0 = (s * nInner) / steps;
            const int i1 = ((s + 1) * nInner) / steps;

            const int base = addVertex(outerPts[o0].x, outerPts[o0].y, color);
            addVertex(outerPts[o1].x, outerPts[o1].y, color);
            addVertex(innerPts[i1].x, innerPts[i1].y, color);
            addVertex(innerPts[i0].x, innerPts[i0].y, color);
            indices ~= [base, base + 1, base + 2, base, base + 2, base + 3];
        }
    }

    private void addBorder(BoxStyle style, float opacity = 1.0f) {
        const float x = style.frame.beginX;
        const float y = style.frame.beginY;
        const float w = style.frame.width;
        const float h = style.frame.height;
        if (w <= 0.0f || h <= 0.0f) return;

        const float topW = max(0.0f, style.border.top.width);
        const float rightW = max(0.0f, style.border.right.width);
        const float bottomW = max(0.0f, style.border.bottom.width);
        const float leftW = max(0.0f, style.border.left.width);

        const bool hasTop = topW > 0.0f && style.border.top.color.alpha > 0;
        const bool hasRight = rightW > 0.0f && style.border.right.color.alpha > 0;
        const bool hasBottom = bottomW > 0.0f && style.border.bottom.color.alpha > 0;
        const bool hasLeft = leftW > 0.0f && style.border.left.color.alpha > 0;

        if (!hasTop && !hasRight && !hasBottom && !hasLeft) return;

        const CORNER_RADIUS_TYPE cornerType = style.cornerRadius.cornerRadiusType;
        float[4] outerR = resolveCornerRadii(style.cornerRadius, w, h);
        const float rBR = outerR[0];
        const float rBL = outerR[1];
        const float rTL = outerR[2];
        const float rTR = outerR[3];

        const float innerX = x + leftW;
        const float innerY = y + topW;
        const float innerW = max(0.0f, w - leftW - rightW);
        const float innerH = max(0.0f, h - topW - bottomW);
        const float maxInnerR = min(innerW, innerH) * 0.5f;

        float[4] innerR = [
            clamp(rBR - max(rightW, bottomW), 0.0f, maxInnerR),
            clamp(rBL - max(leftW, bottomW), 0.0f, maxInnerR),
            clamp(rTL - max(leftW, topW), 0.0f, maxInnerR),
            clamp(rTR - max(rightW, topW), 0.0f, maxInnerR),
        ];

        const float op = clamp(opacity, 0.0f, 1.0f);
        SDL_FColor topCol = toFColor(style.border.top.color);       topCol.a *= op;
        SDL_FColor rightCol = toFColor(style.border.right.color);   rightCol.a *= op;
        SDL_FColor bottomCol = toFColor(style.border.bottom.color); bottomCol.a *= op;
        SDL_FColor leftCol = toFColor(style.border.left.color);     leftCol.a *= op;

        if (hasTop) {
            const float sx0 = x + rTL;
            const float sx1 = x + w - rTR;
            if (sx1 > sx0) addQuad(sx0, y, sx1, y + topW, topCol);
        }
        if (hasBottom) {
            const float sx0 = x + rBL;
            const float sx1 = x + w - rBR;
            if (sx1 > sx0) addQuad(sx0, y + h - bottomW, sx1, y + h, bottomCol);
        }
        if (hasLeft) {
            const float sy0 = y + rTL;
            const float sy1 = y + h - rBL;
            if (sy1 > sy0) addQuad(x, sy0, x + leftW, sy1, leftCol);
        }
        if (hasRight) {
            const float sy0 = y + rTR;
            const float sy1 = y + h - rBR;
            if (sy1 > sy0) addQuad(x + w - rightW, sy0, x + w, sy1, rightCol);
        }

        struct CornerSpec {
            int idx;
            float ox;
            float oy;
            float oR;
            float ix;
            float iy;
            float iR;
            bool active;
            SDL_FColor color;
        }

        CornerSpec[4] specs = [
            CornerSpec(0, x + w - rBR, y + h - rBR, rBR,
                innerX + innerW - innerR[0], innerY + innerH - innerR[0], innerR[0],
                (hasRight || hasBottom) && rBR > 0.0f, rightCol.a >= bottomCol.a ? rightCol : bottomCol),
            CornerSpec(1, x + rBL, y + h - rBL, rBL,
                innerX + innerR[1], innerY + innerH - innerR[1], innerR[1],
                (hasLeft || hasBottom) && rBL > 0.0f, leftCol.a >= bottomCol.a ? leftCol : bottomCol),
            CornerSpec(2, x + rTL, y + rTL, rTL,
                innerX + innerR[2], innerY + innerR[2], innerR[2],
                (hasLeft || hasTop) && rTL > 0.0f, leftCol.a >= topCol.a ? leftCol : topCol),
            CornerSpec(3, x + w - rTR, y + rTR, rTR,
                innerX + innerW - innerR[3], innerY + innerR[3], innerR[3],
                (hasRight || hasTop) && rTR > 0.0f, rightCol.a >= topCol.a ? rightCol : topCol),
        ];

        foreach (spec; specs) {
            if (!spec.active) continue;
            addBorderCornerBand(
                spec.idx,
                spec.ox, spec.oy, spec.oR,
                spec.ix, spec.iy, spec.iR,
                cornerType,
                spec.color
            );
        }
    }

    private int addVertex(float x, float y, SDL_FColor color) {
        int index = cast(int)verts.length;
        verts ~= SDL_Vertex(SDL_FPoint(x, y), color, SDL_FPoint(0.0f, 0.0f));
        return index;
    }

    private void addQuad(float x0, float y0, float x1, float y1, SDL_FColor color) {
        if (x1 <= x0 || y1 <= y0) return;
        const int b = addVertex(x0, y0, color);
        addVertex(x1, y0, color);
        addVertex(x1, y1, color);
        addVertex(x0, y1, color);
        indices ~= [b, b + 1, b + 2, b, b + 2, b + 3];
    }

    private void addEdgeAa(float x0, float y0, float x1, float y1, float nx, float ny) {
        if (x1 == x0 && y1 == y0) return;
        const int b = addVertex(x0, y0, solidColor);
        addVertex(x1, y1, solidColor);
        addVertex(x1 + nx * cachedAaWidth, y1 + ny * cachedAaWidth, edgeOuterColor);
        addVertex(x0 + nx * cachedAaWidth, y0 + ny * cachedAaWidth, edgeOuterColor);
        indices ~= [b, b + 1, b + 2, b, b + 2, b + 3];
    }

    private void addCutCorner(int c, float cx, float cy, float rc) {
        const float p0x = cx + cornerCosStart[c] * rc;
        const float p0y = cy + cornerSinStart[c] * rc;
        const float p1x = cx + cornerCosEnd[c] * rc;
        const float p1y = cy + cornerSinEnd[c] * rc;
        const float nx = cornerMidCos[c] * cachedAaWidth;
        const float ny = cornerMidSin[c] * cachedAaWidth;

        const int center = addVertex(cx, cy, solidColor);
        const int v0 = addVertex(p0x, p0y, solidColor);
        const int v1 = addVertex(p1x, p1y, solidColor);
        const int o0 = addVertex(p0x + nx, p0y + ny, edgeOuterColor);
        const int o1 = addVertex(p1x + nx, p1y + ny, edgeOuterColor);
        indices ~= [center, v0, v1, v0, o0, o1, v0, o1, v1];
    }

    private void addCurvedCorner(int c, float cx, float cy, float rc) {
        const float outerR = rc + cachedAaWidth;
        const int center = addVertex(cx, cy, solidColor);
        const int inner = cast(int)verts.length;
        const int outer = inner + cachedSegs + 1;

        foreach (up; unitPoints[c]) addVertex(cx + up.x * rc, cy + up.y * rc, solidColor);
        foreach (up; unitPoints[c]) addVertex(cx + up.x * outerR, cy + up.y * outerR, edgeOuterColor);

        for (int i = 0; i < cachedSegs; ++i) {
            indices ~= [center, inner + i, inner + i + 1];
            indices ~= [inner + i, outer + i, outer + i + 1, inner + i, outer + i + 1, inner + i + 1];
        }
    }

    private void addFill(Frame frame, CornerRadius cornerRadius) {
        const float x = frame.beginX;
        const float y = frame.beginY;
        const float w = frame.width;
        const float h = frame.height;
        if (w <= 0.0f || h <= 0.0f) return;

        float[4] r = resolveCornerRadii(cornerRadius, w, h);
        const float rBR = r[0];
        const float rBL = r[1];
        const float rTL = r[2];
        const float rTR = r[3];

        const float topEdgeY = y + max(rTL, rTR);
        const float bottomEdgeY = y + h - max(rBL, rBR);
        const float leftEdgeX = x + max(rTL, rBL);
        const float rightEdgeX = x + w - max(rTR, rBR);

        if (rBR <= 0.0f && rBL <= 0.0f && rTL <= 0.0f && rTR <= 0.0f) {
            addQuad(x, y, x + w, y + h, solidColor);
        } else {
            addQuad(leftEdgeX, topEdgeY, rightEdgeX, bottomEdgeY, solidColor);
            addQuad(x + rTL, y, x + w - rTR, topEdgeY, solidColor);
            addQuad(x + rBL, bottomEdgeY, x + w - rBR, y + h, solidColor);
            addQuad(x, y + rTL, leftEdgeX, y + h - rBL, solidColor);
            addQuad(rightEdgeX, y + rTR, x + w, y + h - rBR, solidColor);
        }

        if (x + w - rTR > x + rTL) addEdgeAa(x + rTL, y, x + w - rTR, y, 0.0f, -1.0f);
        if (x + w - rBR > x + rBL) addEdgeAa(x + w - rBR, y + h, x + rBL, y + h, 0.0f, 1.0f);
        if (y + h - rBR > y + rTR) addEdgeAa(x + w, y + rTR, x + w, y + h - rBR, 1.0f, 0.0f);
        if (y + h - rBL > y + rTL) addEdgeAa(x, y + h - rBL, x, y + rTL, -1.0f, 0.0f);

        float[4] cx = [x + w - rBR, x + rBL, x + rTL, x + w - rTR];
        float[4] cy = [y + h - rBR, y + h - rBL, y + rTL, y + rTR];

        for (int c = 0; c < 4; ++c) {
            if (r[c] <= 0.0f) continue;
            if (cachedCornerType == CORNER_RADIUS_TYPE.CUT) addCutCorner(c, cx[c], cy[c], r[c]);
            else addCurvedCorner(c, cx[c], cy[c], r[c]);
        }
    }

    private void addShadow(BoxStyle style, float opacity = 1.0f) {
        const Shadow shadow = style.shadow;
        if (shadow.color.alpha == 0) return;

        const SDL_FColor previousSolid = solidColor;
        const SDL_FColor previousEdge = edgeOuterColor;
        const float previousAa = cachedAaWidth;
        scope(exit) {
            solidColor = previousSolid;
            edgeOuterColor = previousEdge;
            cachedAaWidth = previousAa;
        }

        const float soft = cachedCornerType == CORNER_RADIUS_TYPE.CUT ? 0.0f : max(0.0f, shadow.blur);
        const float inset = min(soft * 0.5f, min(style.frame.width, style.frame.height) * 0.5f);

        Frame frame = style.frame;
        frame.beginX += shadow.offsetX + inset;
        frame.beginY += shadow.offsetY + inset;
        frame.width -= inset * 2.0f;
        frame.height -= inset * 2.0f;

        CornerRadius radius = style.cornerRadius;
        radius.topLeft = max(radius.topLeft, inset);
        radius.topRight = max(radius.topRight, inset);
        radius.bottomLeft = max(radius.bottomLeft, inset);
        radius.bottomRight = max(radius.bottomRight, inset);

        const float op = clamp(opacity, 0.0f, 1.0f);
        solidColor = toFColor(shadow.color);
        solidColor.a *= op;
        edgeOuterColor = SDL_FColor(solidColor.r, solidColor.g, solidColor.b, 0.0f);
        cachedAaWidth = max(previousAa, soft);

        addFill(frame, radius);
    }

    public void render(SDL_Renderer* renderer, BoxStyle style, Matrix matrix, float opacity = 1.0f) {
        if (renderer is null) return;
        if (style.frame.width <= 0.0f || style.frame.height <= 0.0f) return;

        const float op = clamp(opacity, 0.0f, 1.0f);
        if (op <= 0.0f) return;

        verts.length = 0;
        verts.assumeSafeAppend();
        indices.length = 0;
        indices.assumeSafeAppend();

        const SDL_FColor prevSolid = solidColor;
        const SDL_FColor prevEdge = edgeOuterColor;
        scope(exit) {
            solidColor = prevSolid;
            edgeOuterColor = prevEdge;
        }

        addShadow(style, op);
        if (baseAlpha > 0.0f) {
            solidColor.a *= op;
            edgeOuterColor.a *= op;
            addFill(style.frame, style.cornerRadius);
        }
        addBorder(style, op);

        if (verts.length == 0 || indices.length == 0) return;

        foreach (ref vertex; verts) vertex.position = matrix.apply(vertex.position.x, vertex.position.y);

        const bool clipped = applyClip(renderer, style, matrix);
        scope(exit) if (clipped) SDL_SetRenderClipRect(renderer, null);

        SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
        SDL_RenderGeometry(renderer, null,
            verts.ptr, cast(int)verts.length,
            indices.ptr, cast(int)indices.length);
    }
}

public class SiliconApplication : WrapperView {
    protected Viewport viewport;
    private PointerRouter pointerRouter;
    private View[] _overlays;
    private WindowProperties _windowProperties;

    public static int width = 0;
    public static int height = 0;

    public WindowProperties windowProperties() {
        return WindowProperties();
    }

    public this() {
        this._windowProperties = this.windowProperties();
        SiliconApplication.width = _windowProperties.width;
        SiliconApplication.height = _windowProperties.height;
        super(this.content());
        this._overlays = this.overlays();
        this.pointerRouter = new PointerRouter();
        this.setApplication(this);    
        foreach (overlay; this._overlays) {
            if (overlay !is null) overlay.setApplication(this);
        }
    }

    public This overlays(this This)(View[] overlays...) {
        this._overlays = overlays.dup;
        return cast(This) this;
    }

    public View[] overlays() {
        return [];
    }

    public int windowWidth() const @safe @nogc pure nothrow {
        return this._windowProperties.width;
    }

    public int windowHeight() const @safe @nogc pure nothrow {
        return this._windowProperties.height;
    }

    public void delegate(float deltaSeconds) onFrame;
    private ulong lastTicks = 0;

    private float lastFrameMs = 0.0f;
    private float lastLayoutMs = 0.0f;
    private float lastStyleMs = 0.0f;
    private float lastCalcMs = 0.0f;
    private float lastRenderMs = 0.0f;

    public float frameTimeMs() const @safe @nogc pure nothrow { return this.lastFrameMs; }
    public float layoutTimeMs() const @safe @nogc pure nothrow { return this.lastLayoutMs; }
    public float styleTimeMs() const @safe @nogc pure nothrow { return this.lastStyleMs; }
    public float calcTimeMs() const @safe @nogc pure nothrow { return this.lastCalcMs; }
    public float renderTimeMs() const @safe @nogc pure nothrow { return this.lastRenderMs; }

    public void addOverlay(View overlay) {
        if (overlay is null) return;
        overlay.setApplication(this);
        this._overlays ~= overlay;
    }

    public void removeOverlay(View overlay) {
        this._overlays = this._overlays.filter!(o => o !is overlay).array;
    }

    public void runApplication() {
        this.calculate();
        SiliconApplication.width = this._windowProperties.width;
        SiliconApplication.height = this._windowProperties.height;
        this.viewport = new Viewport();
        this.viewport.setWindowProperties(this._windowProperties);
        this.viewport.setRendererLoopCallback((SDL_Renderer* renderer, SDL_Event event) {
            this.rendererLoopCallback(renderer, event);
        });
        this.viewport.initializeWindow();
    }

    private void layoutRoot(View root, BoxConstraints constraints) {
        if (root.needsLayout(constraints)) {
            root.calculateOwnFrame(0, 0, constraints);
            root.updateCrop(float.infinity, float.infinity, 0.0f, 0.0f);
        }
    }

    private void styleRoot(View root) {
        if (root.needsStyleUpdate()) {
            root.updateStyles();
        }
    }

    private void calculate() {
        const ulong freq = SDL_GetPerformanceFrequency();
        const float invFreqMs = 1000.0f / cast(float)freq;

        auto constraints = BoxConstraints(0.0f, 0.0f, this._windowProperties.width, this._windowProperties.height);

        const ulong l0 = SDL_GetPerformanceCounter();
        this.layoutRoot(this, constraints);
        foreach (overlay; this._overlays) {
            this.layoutRoot(overlay, constraints);
        }
        const ulong l1 = SDL_GetPerformanceCounter();
        this.lastLayoutMs = cast(float)(l1 - l0) * invFreqMs;

        const ulong s0 = SDL_GetPerformanceCounter();
        this.styleRoot(this);
        foreach (overlay; this._overlays) {
            this.styleRoot(overlay);
        }
        const ulong s1 = SDL_GetPerformanceCounter();
        this.lastStyleMs = cast(float)(s1 - s0) * invFreqMs;

        this.lastCalcMs = this.lastLayoutMs + this.lastStyleMs;
    }

    public void rendererLoopCallback(SDL_Renderer* renderer, SDL_Event event) {
        while (SDL_PollEvent(&event)) {
            SDL_ConvertEventToRenderCoordinates(renderer, &event);

            if (event.type == SDL_EVENT_QUIT) {
                this.viewport.closeWindow();
                return;
            }

            if (event.type == SDL_EVENT_WINDOW_RESIZED) {
                this._windowProperties.width = event.window.data1;
                this._windowProperties.height = event.window.data2;
                SiliconApplication.width = event.window.data1;
                SiliconApplication.height = event.window.data2;
            }

            View[] roots = [cast(View) this] ~ this._overlays;
            this.pointerRouter.handle(event, roots);

            foreach_reverse (overlay; this._overlays) {
                overlay.runEachEventWithContent(event);
            }
            this.runEachEventWithContent(event);
        }

        const ulong ticks = SDL_GetTicks();
        const float delta = this.lastTicks == 0 ? 0.0f : (ticks - this.lastTicks) / 1000.0f;
        this.lastTicks = ticks;

        this.runEachFrameWithContent(renderer);
        foreach (overlay; this._overlays) {
            overlay.runEachFrameWithContent(renderer);
        }

        const ulong freq = SDL_GetPerformanceFrequency();
        const float invFreqMs = 1000.0f / cast(float)freq;

        const ulong f0 = SDL_GetPerformanceCounter();
        if (this.onFrame !is null) this.onFrame(delta);
        const ulong f1 = SDL_GetPerformanceCounter();
        this.lastFrameMs = cast(float)(f1 - f0) * invFreqMs;

        this.runEachAnimationForEachChild(SDL_GetTicks());
        foreach (overlay; this._overlays) {
            overlay.runEachAnimationForEachChild(SDL_GetTicks());
        }

        this.calculate();

        SDL_SetRenderDrawColor(renderer,
            this.boxStyle.backgroundColor.red,
            this.boxStyle.backgroundColor.green,
            this.boxStyle.backgroundColor.blue,
            this.boxStyle.backgroundColor.alpha);

        const ulong r0 = SDL_GetPerformanceCounter();
        SDL_RenderClear(renderer);
        this.renderTree(renderer, Matrix.init);
        foreach (overlay; this._overlays) {
            overlay.renderTree(renderer, Matrix.init);
        }
        SDL_RenderPresent(renderer);
        const ulong r1 = SDL_GetPerformanceCounter();
        this.lastRenderMs = cast(float)(r1 - r0) * invFreqMs;
    }
}

public enum CORNER_RADIUS_TYPE { SQUIRCLE, ROUND, CIRCLE, CUT }

public enum TEXT_ALIGN { LEFT, CENTER, RIGHT, JUSTIFY }

public enum POINTER_EVENTS { AUTO, BLOCK, PASS, NONE }

public enum POINTER_PHASE { DOWN, MOVE, UP, CANCEL }

public struct PointerId {
    public bool touch;
    public ulong id;
}

public struct PointerEvent {
    public PointerId pointer;
    public POINTER_PHASE phase;
    public float x = 0.0f;
    public float y = 0.0f;
    public float deltaX = 0.0f;
    public float deltaY = 0.0f;
    public ulong time;
    public bool inside;
}

public struct CornerRadius {
    public CORNER_RADIUS_TYPE cornerRadiusType = CORNER_RADIUS_TYPE.SQUIRCLE;
    public float topLeft = 0.0f;
    public float topRight = 0.0f;
    public float bottomLeft = 0.0f;
    public float bottomRight = 0.0f;

    static CornerRadius uniform(CORNER_RADIUS_TYPE type, float radius) {
        return CornerRadius(type, radius, radius, radius, radius);
    }
}

public struct BorderSide {
    public float width = 0.0f;
    public Color color;
}

public struct Border {
    public BorderSide top;
    public BorderSide right;
    public BorderSide bottom;
    public BorderSide left;
}

public struct Shadow {
    public Color color = Color(0, 0, 0, 0);
    public float offsetX = 0.0f;
    public float offsetY = 0.0f;
    public float blur = 0.0f;
}

private float sgnf(float v) {
    if (v > 0.0f) return 1.0f;
    if (v < 0.0f) return -1.0f;
    return 0.0f;
}

private struct UnitPoint {
    float x;
    float y;
}

public struct Transform {
    public float rotate = 0.0f;
    public float scaleX = 1.0f;
    public float scaleY = 1.0f;
    public float transformX = 0.0f;
    public float transformY = 0.0f;
    public float opacity = 1.0f;
}

public struct Matrix {
    public float a = 1.0f;
    public float b = 0.0f;
    public float c = 0.0f;
    public float d = 1.0f;
    public float tx = 0.0f;
    public float ty = 0.0f;

    public SDL_FPoint apply(float x, float y) const {
        return SDL_FPoint(a * x + c * y + tx, b * x + d * y + ty);
    }

    public bool unapply(float x, float y, out SDL_FPoint local) const {
        const float det = a * d - b * c;
        if (abs(det) < 0.000001f) return false;
        const float px = x - tx;
        const float py = y - ty;
        local = SDL_FPoint((d * px - c * py) / det, (a * py - b * px) / det);
        return true;
    }

    public Matrix multiply(Matrix o) const {
        return Matrix(
            a * o.a + c * o.b, b * o.a + d * o.b,
            a * o.c + c * o.d, b * o.c + d * o.d,
            a * o.tx + c * o.ty + tx, b * o.tx + d * o.ty + ty);
    }

    public static Matrix around(Transform t, float centerX, float centerY) {
        float radians = t.rotate * cast(float)(PI / 180.0);
        const float cs = cos(radians);
        const float sn = sin(radians);
        Matrix m = Matrix(cs * t.scaleX, sn * t.scaleX, -sn * t.scaleY, cs * t.scaleY);
        m.tx = centerX + t.transformX - (m.a * centerX + m.c * centerY);
        m.ty = centerY + t.transformY - (m.b * centerX + m.d * centerY);
        return m;
    }
}

public enum AXIS { HORIZONTAL, VERTICAL, STACK }

public enum MAIN_ALIGNMENT { START, CENTER, END, SPACE_BETWEEN, SPACE_AROUND, SPACE_EVENLY }

public enum CROSS_ALIGNMENT { START, CENTER, END, STRETCH }

public struct Color {
    public ubyte red = 0;
    public ubyte green = 0;
    public ubyte blue = 0;
    public ubyte alpha = 255;

    public static @safe pure Color fromHex(string hex) {
        string cleaned = hex;
        if (cleaned.length > 0 && cleaned[0] == '#') {
            cleaned = cleaned[1 .. $];
        }

        if (cleaned.length == 6) {
            const ubyte r = cleaned[0 .. 2].to!ubyte(16);
            const ubyte g = cleaned[2 .. 4].to!ubyte(16);
            const ubyte b = cleaned[4 .. 6].to!ubyte(16);
            return Color(r, g, b, 255);
        }

        if (cleaned.length == 8) {
            const ubyte r = cleaned[0 .. 2].to!ubyte(16);
            const ubyte g = cleaned[2 .. 4].to!ubyte(16);
            const ubyte b = cleaned[4 .. 6].to!ubyte(16);
            const ubyte a = cleaned[6 .. 8].to!ubyte(16);
            return Color(r, g, b, a);
        }

        return Color.transparent;
    }

    public @safe pure nothrow Color withAlpha(ubyte newAlpha) const {
        return Color(this.red, this.green, this.blue, newAlpha);
    }

    public static @safe pure nothrow Color lerp(Color a, Color b, float t) {
        if (t < 0.0f) t = 0.0f;
        if (t > 1.0f) t = 1.0f;

        static ubyte channelLerp(ubyte start, ubyte end, float factor) {
            const float value = cast(float) start + (cast(float) end - cast(float) start) * factor;
            return cast(ubyte)(value + 0.5f);
        }

        return Color(
            channelLerp(a.red, b.red, t),
            channelLerp(a.green, b.green, t),
            channelLerp(a.blue, b.blue, t),
            channelLerp(a.alpha, b.alpha, t)
        );
    }

    public static immutable Color transparent = Color(0, 0, 0, 0);
    public static immutable Color white = Color(255, 255, 255, 255);
    public static immutable Color black = Color(0, 0, 0, 255);

    public static immutable Color surfaceLight = Color(250, 250, 252, 255);
    public static immutable Color surfaceDark = Color(18, 18, 22, 255);
    public static immutable Color cardLight = Color(255, 255, 255, 255);
    public static immutable Color cardDark = Color(30, 30, 36, 255);
    public static immutable Color elevatedDark = Color(42, 42, 50, 255);

    public static immutable Color borderLight = Color(218, 222, 228, 255);
    public static immutable Color borderDark = Color(56, 58, 68, 255);
    public static immutable Color divider = Color(128, 128, 128, 64);

    public static immutable Color textPrimaryLight = Color(24, 24, 28, 255);
    public static immutable Color textSecondaryLight = Color(100, 106, 115, 255);
    public static immutable Color textPrimaryDark = Color(242, 244, 248, 255);
    public static immutable Color textSecondaryDark = Color(156, 163, 175, 255);
    public static immutable Color disabled = Color(156, 163, 175, 128);

    public static immutable Color gray50 = Color(249, 250, 251, 255);
    public static immutable Color gray100 = Color(243, 244, 246, 255);
    public static immutable Color gray200 = Color(229, 231, 235, 255);
    public static immutable Color gray300 = Color(209, 213, 219, 255);
    public static immutable Color gray400 = Color(156, 163, 175, 255);
    public static immutable Color gray500 = Color(107, 114, 128, 255);
    public static immutable Color gray600 = Color(75, 85, 99, 255);
    public static immutable Color gray700 = Color(55, 65, 81, 255);
    public static immutable Color gray800 = Color(31, 41, 55, 255);
    public static immutable Color gray900 = Color(17, 24, 39, 255);

    public static immutable Color primary = Color(59, 130, 246, 255);
    public static immutable Color primaryHover = Color(37, 99, 235, 255);
    public static immutable Color primaryActive = Color(29, 78, 216, 255);

    public static immutable Color secondary = Color(107, 114, 128, 255);
    public static immutable Color secondaryHover = Color(75, 85, 99, 255);

    public static immutable Color accent = Color(139, 92, 246, 255);
    public static immutable Color accentHover = Color(124, 58, 237, 255);

    public static immutable Color success = Color(34, 197, 94, 255);
    public static immutable Color successBg = Color(220, 252, 231, 255);

    public static immutable Color warning = Color(245, 158, 11, 255);
    public static immutable Color warningBg = Color(254, 243, 199, 255);

    public static immutable Color danger = Color(239, 68, 68, 255);
    public static immutable Color dangerBg = Color(254, 226, 226, 255);

    public static immutable Color info = Color(14, 165, 233, 255);
    public static immutable Color infoBg = Color(224, 242, 254, 255);

    public static immutable Color redColor = Color(239, 68, 68, 255);
    public static immutable Color greenColor = Color(34, 197, 94, 255);
    public static immutable Color blueColor = Color(59, 130, 246, 255);
    public static immutable Color yellow = Color(250, 204, 21, 255);
    public static immutable Color orange = Color(249, 115, 22, 255);
    public static immutable Color purple = Color(168, 85, 247, 255);
    public static immutable Color pink = Color(236, 72, 153, 255);
    public static immutable Color teal = Color(20, 184, 166, 255);
    public static immutable Color cyan = Color(6, 182, 212, 255);
    public static immutable Color indigo = Color(99, 102, 241, 255);
    public static immutable Color amber = Color(245, 158, 11, 255);
    public static immutable Color lime = Color(132, 204, 22, 255);
    public static immutable Color rose = Color(244, 63, 94, 255);
    public static immutable Color slate = Color(100, 116, 139, 255);
    public static immutable Color zinc = Color(113, 113, 122, 255);
    public static immutable Color neutral = Color(115, 115, 115, 255);
    public static immutable Color stone = Color(120, 113, 108, 255);
}

public struct BoxConstraints {
    public float minWidth = 0.0f;
    public float minHeight = 0.0f;
    public float maxWidth = float.infinity;
    public float maxHeight = float.infinity;

    public bool opEquals(const BoxConstraints rhs) const @safe @nogc pure nothrow {
        return minWidth == rhs.minWidth
            && minHeight == rhs.minHeight
            && maxWidth == rhs.maxWidth
            && maxHeight == rhs.maxHeight;
    }
}

public struct Spacing {
    public float top = 0.0f;
    public float right = 0.0f;
    public float bottom = 0.0f;
    public float left = 0.0f;

    public this(float all) @safe @nogc pure nothrow {
        top = right = bottom = left = all;
    }

    public this(float vertical, float horizontal) @safe @nogc pure nothrow {
        top = bottom = vertical;
        left = right = horizontal;
    }

    public this(float top, float right, float bottom, float left) @safe @nogc pure nothrow {
        this.top = top;
        this.right = right;
        this.bottom = bottom;
        this.left = left;
    }
}

public struct Frame {
    public float beginX = 0.0f;
    public float beginY = 0.0f;
    public float width = 0.0f;
    public float height = 0.0f;
}

public struct Crop {
    public float fromBeginX = 0.0f;
    public float fromBeginY = 0.0f;
    public float fromEndX = float.infinity;
    public float fromEndY = float.infinity;
}

public struct LayoutStyle {
    public float minWidth = 0.0f;
    public float minHeight = 0.0f;
    public float maxWidth = float.infinity;
    public float maxHeight = float.infinity;
    public float width = float.nan;
    public float height = float.nan;

    public float percentWidth = float.nan;
    public float percentHeight = float.nan;

    public float verticalGap = 0.0f;
    public float horizontalGap = 0.0f;

    public Spacing margin;
    public Spacing padding;

    public bool verticalStretch = false;
    public bool horizontalStretch = false;

    public AXIS direction = AXIS.VERTICAL;
    public MAIN_ALIGNMENT mainAlignment = MAIN_ALIGNMENT.START;
    public CROSS_ALIGNMENT crossAlignment = CROSS_ALIGNMENT.START;

    public bool wrap = false;
    public bool reverse = false;

    public float top = 0.0f;
    public float left = 0.0f;
}

public struct BoxStyle {
    public Frame frame;
    public Crop crop;
    public Color backgroundColor = Color.transparent;
    public CornerRadius cornerRadius;
    public Border border;
    public TEXT_ALIGN textAlign = TEXT_ALIGN.LEFT;
    public Spacing padding;
    public Transform transform;
    public Shadow shadow;
}

private mixin template BorderFluent(string target, string member) {
    mixin("public @property Border border() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ "; }");
    mixin("public @property This border(this This)(Border value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = value; return cast(This) this; }");
    mixin("public @property This border(this This)(BorderSide all) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = Border(all, all, all, all); return cast(This) this; }");
    mixin("public @property This border(this This)(float width, Color color) @safe @nogc pure nothrow { auto s = BorderSide(width, color); this." ~ target ~ "." ~ member ~ " = Border(s, s, s, s); return cast(This) this; }");
    mixin("public @property This borderTop(this This)(BorderSide side) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".top = side; return cast(This) this; }");
    mixin("public @property This borderRight(this This)(BorderSide side) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".right = side; return cast(This) this; }");
    mixin("public @property This borderBottom(this This)(BorderSide side) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".bottom = side; return cast(This) this; }");
    mixin("public @property This borderLeft(this This)(BorderSide side) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".left = side; return cast(This) this; }");
}

private mixin template FluentProp(string target, string member, string propName, T) {
    mixin("public @property T " ~ propName ~ "() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ "; }");
    mixin("public @property This " ~ propName ~ "(this This)(T value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = value; return cast(This) this; }");
}

private mixin template SpacingFluent(string target, string member, string prefix) {
    mixin("public @property Spacing " ~ prefix ~ "() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ "; }");
    mixin("public @property This " ~ prefix ~ "(this This)(Spacing value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = value; return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "(this This)(float all) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = Spacing(all); return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "(this This)(float vertical, float horizontal) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = Spacing(vertical, horizontal); return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "(this This)(float top, float right, float bottom, float left) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ " = Spacing(top, right, bottom, left); return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "Top(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".top = value; return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "Right(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".right = value; return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "Bottom(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".bottom = value; return cast(This) this; }");
    mixin("public @property This " ~ prefix ~ "Left(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".left = value; return cast(This) this; }");
    mixin("public @property float " ~ prefix ~ "Vertical() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ ".top; }");
    mixin("public @property This " ~ prefix ~ "Vertical(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".top = this." ~ target ~ "." ~ member ~ ".bottom = value; return cast(This) this; }");
    mixin("public @property float " ~ prefix ~ "Horizontal() const @safe @nogc pure nothrow { return this." ~ target ~ "." ~ member ~ ".left; }");
    mixin("public @property This " ~ prefix ~ "Horizontal(this This)(float value) @safe @nogc pure nothrow { this." ~ target ~ "." ~ member ~ ".left = this." ~ target ~ "." ~ member ~ ".right = value; return cast(This) this; }");
}

public abstract class StyleBuilder {
    public LayoutStyle layoutStyle;
    public BoxStyle boxStyle;

    public This build(this This)() @safe @nogc pure nothrow {
        return cast(This) this;
    }

    mixin FluentProp!("layoutStyle", "width", "width", float);
    mixin FluentProp!("layoutStyle", "height", "height", float);
    mixin FluentProp!("layoutStyle", "minWidth", "minWidth", float);
    mixin FluentProp!("layoutStyle", "minHeight", "minHeight", float);
    mixin FluentProp!("layoutStyle", "maxWidth", "maxWidth", float);
    mixin FluentProp!("layoutStyle", "maxHeight", "maxHeight", float);

    public This size(this This)(float w, float h) @safe @nogc pure nothrow {
        layoutStyle.width = w;
        layoutStyle.height = h;
        return cast(This) this;
    }

    mixin FluentProp!("layoutStyle", "percentWidth", "percentWidth", float);
    mixin FluentProp!("layoutStyle", "percentHeight", "percentHeight", float);

    public This percentSize(this This)(float w, float h) @safe @nogc pure nothrow {
        layoutStyle.percentWidth = w;
        layoutStyle.percentHeight = h;
        return cast(This) this;
    }

    public This minSize(this This)(float w, float h) @safe @nogc pure nothrow {
        layoutStyle.minWidth = w;
        layoutStyle.minHeight = h;
        return cast(This) this;
    }

    public This maxSize(this This)(float w, float h) @safe @nogc pure nothrow {
        layoutStyle.maxWidth = w;
        layoutStyle.maxHeight = h;
        return cast(This) this;
    }

    mixin SpacingFluent!("layoutStyle", "margin", "margin");
    mixin SpacingFluent!("layoutStyle", "padding", "padding");
    mixin SpacingFluent!("boxStyle", "padding", "boxPadding");

    mixin FluentProp!("layoutStyle", "verticalGap", "verticalGap", float);
    mixin FluentProp!("layoutStyle", "horizontalGap", "horizontalGap", float);
    mixin FluentProp!("layoutStyle", "direction", "direction", AXIS);

    public This vertical(this This)() @safe @nogc pure nothrow {
        layoutStyle.direction = AXIS.VERTICAL;
        return cast(This) this;
    }

    public This horizontal(this This)() @safe @nogc pure nothrow {
        layoutStyle.direction = AXIS.HORIZONTAL;
        return cast(This) this;
    }

    public This stack(this This)() @safe @nogc pure nothrow {
        layoutStyle.direction = AXIS.STACK;
        return cast(This) this;
    }

    public @property Shadow shadow() const @safe @nogc pure nothrow {
        return boxStyle.shadow;
    }

    public @property This shadow(this This)(Shadow value) @safe @nogc pure nothrow {
        boxStyle.shadow = value;
        return cast(This) this;
    }

    public This shadow(this This)(Color color, float offsetX, float offsetY, float blur = 0.0f) @safe @nogc pure nothrow {
        boxStyle.shadow = Shadow(color, offsetX, offsetY, blur);
        return cast(This) this;
    }

    mixin FluentProp!("boxStyle", "shadow.color", "shadowColor", Color);
    mixin FluentProp!("boxStyle", "shadow.blur", "shadowBlur", float);
    mixin FluentProp!("boxStyle", "shadow.offsetX", "shadowOffsetX", float);
    mixin FluentProp!("boxStyle", "shadow.offsetY", "shadowOffsetY", float);

    public @property SDL_FPoint shadowOffset() const @safe @nogc pure nothrow {
        return SDL_FPoint(boxStyle.shadow.offsetX, boxStyle.shadow.offsetY);
    }

    public This shadowOffset(this This)(float x, float y) @safe @nogc pure nothrow {
        boxStyle.shadow.offsetX = x;
        boxStyle.shadow.offsetY = y;
        return cast(This) this;
    }

    public @property float opacity() const @safe @nogc pure nothrow {
        return boxStyle.transform.opacity;
    }

    public @property This opacity(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.transform.opacity = value;
        return cast(This) this;
    }

    mixin FluentProp!("layoutStyle", "mainAlignment", "mainAlignment", MAIN_ALIGNMENT);
    mixin FluentProp!("layoutStyle", "crossAlignment", "crossAlignment", CROSS_ALIGNMENT);

    public This start(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.START; return cast(This) this; }
    public This end(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.END; return cast(This) this; }
    public This spaceBetween(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.SPACE_BETWEEN; return cast(This) this; }
    public This spaceAround(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.SPACE_AROUND; return cast(This) this; }
    public This spaceEvenly(this This)() @safe @nogc pure nothrow { layoutStyle.mainAlignment = MAIN_ALIGNMENT.SPACE_EVENLY; return cast(This) this; }

    public This mainCenter(this This)() @safe @nogc pure nothrow {
        layoutStyle.mainAlignment = MAIN_ALIGNMENT.CENTER;
        return cast(This) this;
    }

    public This centerBoth(this This)() @safe @nogc pure nothrow {
        layoutStyle.mainAlignment = MAIN_ALIGNMENT.CENTER;
        layoutStyle.crossAlignment = CROSS_ALIGNMENT.CENTER;
        return cast(This) this;
    }

    public This crossStart(this This)() @safe @nogc pure nothrow { layoutStyle.crossAlignment = CROSS_ALIGNMENT.START; return cast(This) this; }
    public This crossCenter(this This)() @safe @nogc pure nothrow { layoutStyle.crossAlignment = CROSS_ALIGNMENT.CENTER; return cast(This) this; }
    public This crossEnd(this This)() @safe @nogc pure nothrow { layoutStyle.crossAlignment = CROSS_ALIGNMENT.END; return cast(This) this; }
    public This crossStretch(this This)() @safe @nogc pure nothrow { layoutStyle.crossAlignment = CROSS_ALIGNMENT.STRETCH; return cast(This) this; }

    mixin FluentProp!("layoutStyle", "horizontalStretch", "horizontalStretch", bool);
    mixin FluentProp!("layoutStyle", "verticalStretch", "verticalStretch", bool);

    public This stretch(this This)() @safe @nogc pure nothrow {
        layoutStyle.horizontalStretch = true;
        layoutStyle.verticalStretch = true;
        layoutStyle.crossAlignment = CROSS_ALIGNMENT.STRETCH;
        return cast(This) this;
    }

    public This noStretch(this This)() @safe @nogc pure nothrow {
        layoutStyle.horizontalStretch = false;
        layoutStyle.verticalStretch = false;
        layoutStyle.crossAlignment = CROSS_ALIGNMENT.START;
        return cast(This) this;
    }

    mixin FluentProp!("layoutStyle", "wrap", "wrap", bool);
    mixin FluentProp!("layoutStyle", "reverse", "reverse", bool);

    mixin FluentProp!("layoutStyle", "top", "top", float);
    mixin FluentProp!("layoutStyle", "left", "left", float);

    mixin FluentProp!("boxStyle", "frame", "boxFrame", Frame);
    mixin FluentProp!("boxStyle", "crop", "crop", Crop);
    mixin FluentProp!("boxStyle", "backgroundColor", "backgroundColor", Color);
    mixin BorderFluent!("boxStyle", "border");
    mixin FluentProp!("boxStyle", "textAlign", "textAlign", TEXT_ALIGN);

    public @property CornerRadius cornerRadius() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius;
    }

    public @property This cornerRadius(this This)(CornerRadius value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius = value;
        return cast(This) this;
    }

    public @property This cornerRadius(this This)(float radius) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topLeft = radius;
        boxStyle.cornerRadius.topRight = radius;
        boxStyle.cornerRadius.bottomLeft = radius;
        boxStyle.cornerRadius.bottomRight = radius;
        return cast(This) this;
    }

    public This cornerRadius(this This)(float topLeft, float topRight, float bottomLeft, float bottomRight) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topLeft = topLeft;
        boxStyle.cornerRadius.topRight = topRight;
        boxStyle.cornerRadius.bottomLeft = bottomLeft;
        boxStyle.cornerRadius.bottomRight = bottomRight;
        return cast(This) this;
    }

    mixin FluentProp!("boxStyle", "cornerRadius.cornerRadiusType", "cornerRadiusType", CORNER_RADIUS_TYPE);
    mixin FluentProp!("boxStyle", "cornerRadius.topLeft", "cornerRadiusTopLeft", float);
    mixin FluentProp!("boxStyle", "cornerRadius.topRight", "cornerRadiusTopRight", float);
    mixin FluentProp!("boxStyle", "cornerRadius.bottomLeft", "cornerRadiusBottomLeft", float);
    mixin FluentProp!("boxStyle", "cornerRadius.bottomRight", "cornerRadiusBottomRight", float);

    public @property float cornerRadiusTop() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius.topLeft;
    }

    public @property This cornerRadiusTop(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topLeft = boxStyle.cornerRadius.topRight = value;
        return cast(This) this;
    }

    public @property float cornerRadiusBottom() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius.bottomLeft;
    }

    public @property This cornerRadiusBottom(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.bottomLeft = boxStyle.cornerRadius.bottomRight = value;
        return cast(This) this;
    }

    public @property float cornerRadiusLeft() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius.topLeft;
    }

    public @property This cornerRadiusLeft(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topLeft = boxStyle.cornerRadius.bottomLeft = value;
        return cast(This) this;
    }

    public @property float cornerRadiusRight() const @safe @nogc pure nothrow {
        return boxStyle.cornerRadius.topRight;
    }

    public @property This cornerRadiusRight(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.cornerRadius.topRight = boxStyle.cornerRadius.bottomRight = value;
        return cast(This) this;
    }

    public @property float borderWidth() const @safe @nogc pure nothrow {
        return boxStyle.border.top.width;
    }

    public @property This borderWidth(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.border.top.width = value;
        boxStyle.border.right.width = value;
        boxStyle.border.bottom.width = value;
        boxStyle.border.left.width = value;
        return cast(This) this;
    }

    public @property Color borderColor() const @safe @nogc pure nothrow {
        return boxStyle.border.top.color;
    }

    public @property This borderColor(this This)(Color value) @safe @nogc pure nothrow {
        boxStyle.border.top.color = value;
        boxStyle.border.right.color = value;
        boxStyle.border.bottom.color = value;
        boxStyle.border.left.color = value;
        return cast(This) this;
    }

    public @property float scale() const @safe @nogc pure nothrow {
        return boxStyle.transform.scaleX;
    }

    public @property This scale(this This)(float value) @safe @nogc pure nothrow {
        boxStyle.transform.scaleX = boxStyle.transform.scaleY = value;
        return cast(This) this;
    }

    public This scale(this This)(float x, float y) @safe @nogc pure nothrow {
        boxStyle.transform.scaleX = x;
        boxStyle.transform.scaleY = y;
        return cast(This) this;
    }

    mixin FluentProp!("boxStyle", "transform.scaleX", "scaleX", float);
    mixin FluentProp!("boxStyle", "transform.scaleY", "scaleY", float);
    mixin FluentProp!("boxStyle", "transform.transformX", "transformX", float);
    mixin FluentProp!("boxStyle", "transform.transformY", "transformY", float);
    mixin FluentProp!("boxStyle", "transform.rotate", "rotate", float);

    public @property Transform transform() const @safe @nogc pure nothrow {
        return boxStyle.transform;
    }

    public @property This transform(this This)(Transform value) @safe @nogc pure nothrow {
        boxStyle.transform = value;
        return cast(This) this;
    }

    public This transform(this This)(float x, float y) @safe @nogc pure nothrow {
        boxStyle.transform.transformX = x;
        boxStyle.transform.transformY = y;
        return cast(This) this;
    }

    mixin FluentProp!("boxStyle", "frame.beginX", "boxBeginX", float);
    mixin FluentProp!("boxStyle", "frame.beginY", "boxBeginY", float);
    mixin FluentProp!("boxStyle", "frame.width", "boxWidth", float);
    mixin FluentProp!("boxStyle", "frame.height", "boxHeight", float);

    public This boxPosition(this This)(float beginX, float beginY) @safe @nogc pure nothrow {
        boxStyle.frame.beginX = beginX;
        boxStyle.frame.beginY = beginY;
        return cast(This) this;
    }

    public This boxSize(this This)(float w, float h) @safe @nogc pure nothrow {
        boxStyle.frame.width = w;
        boxStyle.frame.height = h;
        return cast(This) this;
    }
}

double springOvershoot(double t) pure nothrow @nogc {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;

    immutable double dampFactor = 6.0;
    immutable double oscillations = 2.5;
    immutable double omega = oscillations * 2.0 * PI;

    immutable double envelope = exp(-dampFactor * t);
    immutable double raw = 1.0 - envelope * cos(omega * t);

    immutable double endAtOne = 1.0 - envelope;
    return raw + t * (1.0 - raw) * (1.0 - (1.0 - t));
}

double easeLinear(double t) pure nothrow @nogc {
    return t;
}

double easeInCubic(double t) pure nothrow @nogc {
    return t * t * t;
}

double easeOutCubic(double t) pure nothrow @nogc {
    immutable inv = 1.0 - t;
    return 1.0 - (inv * inv * inv);
}

double easeInOutCubic(double t) pure nothrow @nogc {
    if (t < 0.5) {
        return 4.0 * t * t * t;
    }
    immutable inv = -2.0 * t + 2.0;
    return 1.0 - (inv * inv * inv) / 2.0;
}

double easeOutBounce(double t) pure nothrow @nogc {
    immutable double n1 = 7.5625;
    immutable double d1 = 2.75;

    if (t < 1.0 / d1) {
        return n1 * t * t;
    } else if (t < 2.0 / d1) {
        immutable double x = t - 1.5 / d1;
        return n1 * x * x + 0.75;
    } else if (t < 2.5 / d1) {
        immutable double x = t - 2.25 / d1;
        return n1 * x * x + 0.9375;
    } else {
        immutable double x = t - 2.625 / d1;
        return n1 * x * x + 0.984375;
    }
}

struct Animation {
    double duration = 168.0;
    double repeatDelay = 0.0;
    double startDelay = 0.0;
    ulong beginMS = 0;
    double fromValue = 0;
    double toValue = 100;
    void delegate(float) setter;
    double delegate(double) easingFunction;
    void delegate() onComplete;

    private bool _finished = false;
    private bool _started = false;
    private bool _completedCallbackFired = false;
    private bool _inStartDelay = false;

    private bool _infinite = false;
    private bool _reverseOnCycle = false;
    private bool _reversedDirection = false;
    private bool _inRepeatDelay = false;
    private int _repeatInterval = 1;
    private int _completedCycles = 0;

    this(double fromValue, double toValue, double duration = 168.0,
         void delegate(float) setter = null,
         double delegate(double) easingFunction = toDelegate(&easeInOutCubic)) {
        this.fromValue = fromValue;
        this.toValue = toValue;
        this.duration = duration;
        this.setter = setter;
        this.easingFunction = easingFunction;
    }

    this(double fromValue, double toValue, double duration,
         double startDelay, double repeatDelay,
         void delegate(float) setter,
         double delegate(double) easingFunction = toDelegate(&easeInOutCubic),
         void delegate() onComplete = null) {
        this.fromValue = fromValue;
        this.toValue = toValue;
        this.duration = duration;
        this.startDelay = startDelay > 0.0 ? startDelay : 0.0;
        this.repeatDelay = repeatDelay > 0.0 ? repeatDelay : 0.0;
        this._inStartDelay = this.startDelay > 0.0;
        this.setter = setter;
        this.easingFunction = easingFunction;
        this.onComplete = onComplete;
    }

    @property bool isFinished() const pure nothrow @nogc {
        return _finished;
    }

    @property bool isStarted() const pure nothrow @nogc {
        return _started;
    }

    @property bool isInfinite() const pure nothrow @nogc {
        return _infinite;
    }
    
    ref Animation whenFinished(void delegate() fn) return {
        this.onComplete = fn;
        this._completedCallbackFired = false;
        return this;
    }

    ref Animation withDuration(double milliseconds) return {
        this.duration = milliseconds;
        return this;
    }

    ref Animation delay(double milliseconds) return {
        this.startDelay = milliseconds > 0.0 ? milliseconds : 0.0;
        this._inStartDelay = this.startDelay > 0.0;
        return this;
    }

    ref Animation from(double value) return {
        this.fromValue = value;
        return this;
    }

    ref Animation to(double value) return {
        this.toValue = value;
        return this;
    }

    ref Animation withSetter(void delegate(float) fn) return {
        this.setter = fn;
        return this;
    }

    ref Animation withEasing(double delegate(double) fn) return {
        this.easingFunction = fn;
        return this;
    }

    ref Animation infinity(double repeatDelayMS = 0.0, int repeatInterval = 1) return {
        this._infinite = true;
        this._reverseOnCycle = false;
        this._reversedDirection = false;
        this._inRepeatDelay = false;
        this._finished = false;
        this._completedCycles = 0;
        this.repeatDelay = repeatDelayMS > 0.0 ? repeatDelayMS : 0.0;
        this._repeatInterval = repeatInterval > 0 ? repeatInterval : 1;
        return this;
    }

    ref Animation reverseInfinity(double repeatDelayMS = 0.0, int repeatInterval = 1) return {
        this._infinite = true;
        this._reverseOnCycle = true;
        this._reversedDirection = false;
        this._inRepeatDelay = false;
        this._finished = false;
        this._completedCycles = 0;
        this.repeatDelay = repeatDelayMS > 0.0 ? repeatDelayMS : 0.0;
        this._repeatInterval = repeatInterval > 0 ? repeatInterval : 1;
        return this;
    }

    ref Animation start(void delegate() onFinish = null) return {
        this.beginMS = SDL_GetTicks();
        this._started = true;
        this._finished = false;
        this._completedCallbackFired = false;
        this._reversedDirection = false;
        this._inRepeatDelay = false;
        this._completedCycles = 0;
        this._inStartDelay = this.startDelay > 0.0;
        if (onFinish !is null) {
            this.onComplete = onFinish;
        }
        return this;
    }

    private void onCycleCompleted(ulong nowMS) {
        this._completedCycles++;
        this.beginMS = nowMS;

        immutable bool shouldDelay = (repeatDelay > 0.0) &&
            ((_completedCycles % _repeatInterval) == 0);

        if (shouldDelay) {
            this._inRepeatDelay = true;
        } else if (_reverseOnCycle) {
            this._reversedDirection = !_reversedDirection;
        }
    }

    float getValue(ulong nowMS) {
        if (!_started) {
            this.beginMS = nowMS;
            this._started = true;
            this._inStartDelay = this.startDelay > 0.0;
        }

        immutable double startVal = _reversedDirection ? toValue : fromValue;
        immutable double endVal   = _reversedDirection ? fromValue : toValue;
        double value;

        if (_inStartDelay) {
            value = startVal;
            _finished = false;

            if (nowMS > beginMS) {
                immutable double waitedMS = cast(double)(nowMS - beginMS);
                if (waitedMS >= startDelay) {
                    _inStartDelay = false;
                    this.beginMS = nowMS;
                }
            }

            immutable float delayedResult = cast(float) value;
            if (this.setter !is null) {
                this.setter(delayedResult);
            }
            return delayedResult;
        }

        if (_infinite) {
            _finished = false;

            if (duration <= 0.0) {
                value = endVal;
                if (_inRepeatDelay) {
                    if (nowMS > beginMS && cast(double)(nowMS - beginMS) >= repeatDelay) {
                        _inRepeatDelay = false;
                        this.beginMS = nowMS;
                        if (_reverseOnCycle) {
                            _reversedDirection = !_reversedDirection;
                        }
                    }
                } else {
                    onCycleCompleted(nowMS);
                }
            } else {
                immutable double elapsedMS = cast(double)(nowMS - beginMS);

                if (_inRepeatDelay) {
                    value = endVal;
                    if (elapsedMS >= repeatDelay) {
                        _inRepeatDelay = false;
                        this.beginMS = nowMS;
                        if (_reverseOnCycle) {
                            _reversedDirection = !_reversedDirection;
                        }
                    }
                } else if (elapsedMS >= duration) {
                    value = endVal;
                    onCycleCompleted(nowMS);
                } else {
                    immutable double t = clamp(elapsedMS / duration, 0.0, 1.0);
                    immutable double easedT = (easingFunction !is null) ? easingFunction(t) : t;
                    value = startVal + (endVal - startVal) * easedT;
                }
            }
        } else {
            if (duration <= 0.0) {
                value = endVal;
                _finished = true;
            } else if (nowMS <= beginMS) {
                value = startVal;
                _finished = false;
            } else {
                immutable double elapsedMS = cast(double)(nowMS - beginMS);
                if (elapsedMS >= duration) {
                    value = endVal;
                    _finished = true;
                } else {
                    immutable double t = clamp(elapsedMS / duration, 0.0, 1.0);
                    immutable double easedT = (easingFunction !is null) ? easingFunction(t) : t;
                    value = startVal + (endVal - startVal) * easedT;
                    _finished = false;
                }
            }
        }

        immutable float result = cast(float) value;
        if (this.setter !is null) {
            this.setter(result);
        }

        if (!_infinite && _finished && !_completedCallbackFired) {
            _completedCallbackFired = true;
            if (this.onComplete !is null) {
                this.onComplete();
            }
        }

        return result;
    }
}

public interface IView {
    public Frame calculateOwnFrame(float beginX, float beginY, BoxConstraints boxConstraints);
    public Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints);
}

public class View : StyleBuilder, IView {
    protected SiliconRenderer siliconRenderer;
    public View parentReference;
    public SiliconApplication appReference;

    private bool arranged = false;
    private bool measured = false;
    private bool childDirty = false;
    private bool styleDirty = true;
    private bool styleChildDirty = false;
    private float originX = 0.0f;
    private float originY = 0.0f;
    private Frame arrangedSize;
    private Frame measuredSize;
    private BoxConstraints arrangedConstraints;
    private BoxConstraints measuredConstraints;
    public LayoutStyle arrangedStyle;
    private POINTER_EVENTS pointerMode = POINTER_EVENTS.AUTO;
    private Matrix worldMatrix;
    private void delegate(SDL_Renderer* renderer) eachFrameHandler;
    private void delegate(SDL_Event event) eachEventHandler;
    protected Animation[] animations = [];

    public This setReference(this This, T)(ref T target) if (is(This : T)) {
        target = cast(This) this;
        return cast(This) this;
    }

    public SiliconApplication application() {
        return this.appReference;
    }

    public void setApplication(SiliconApplication app) {
        if (this.appReference is app) return;
        this.appReference = app;
        this.eachChild((View child) {
            if (child !is null) child.setApplication(app);
        });
    }

    public T parentAs(T)() {
        return cast(T) this.parentReference;
    }

    public void eachFrame(SDL_Renderer* renderer) {
        return;
    }

    public void eachEvent(SDL_Event event) {
        return;
    }

    public This eachFrame(this This)(void delegate(SDL_Renderer* renderer, This view) callback) {
        auto self = cast(This) this;
        this.eachFrameHandler = (SDL_Renderer* renderer) {
            callback(renderer, self);
        };
        return self;
    }

    public This eachEvent(this This)(void delegate(SDL_Event event, This view) callback) {
        auto self = cast(This) this;
        this.eachEventHandler = (SDL_Event event) {
            callback(event, self);
        };
        return self;
    }

    public POINTER_EVENTS pointerEvents() const {
        return this.pointerMode;
    }

    public This pointerEvents(this This)(POINTER_EVENTS value) {
        this.pointerMode = value;
        return cast(This) this;
    }

    public bool blocksPointer() const {
        if (this.pointerMode == POINTER_EVENTS.BLOCK) return true;
        return this.pointerMode == POINTER_EVENTS.AUTO && this.boxStyle.backgroundColor.alpha > 0;
    }

    public bool containsPoint(float x, float y) const {
        SDL_FPoint local;
        if (!this.worldMatrix.unapply(x, y, local)) return false;
        const frame = this.boxStyle.frame;
        const float width = max(0.0f, frame.width - max(0.0f, this.boxStyle.crop.fromEndX));
        const float height = max(0.0f, frame.height - max(0.0f, this.boxStyle.crop.fromEndY));
        return local.x >= frame.beginX && local.x < frame.beginX + width
            && local.y >= frame.beginY && local.y < frame.beginY + height;
    }

    public void handlePointer(PointerEvent event) {}

    public void handleHover(bool inside, PointerEvent event) {}

    public void runEachFrameWithContent(SDL_Renderer* renderer) {
        this.eachFrame(renderer);
        if (this.eachFrameHandler !is null) this.eachFrameHandler(renderer);
    }

    public void runEachEventWithContent(SDL_Event event) {
        this.eachEvent(event);
        if (this.eachEventHandler !is null) this.eachEventHandler(event);
    }

    public void markStyleDirty() {
        this.styleDirty = true;
        if (this.parentReference !is null) {
            this.parentReference.markStyleChildDirty();
        }
    }

    private void markStyleChildDirty() {
        if (this.styleChildDirty) return;
        this.styleChildDirty = true;
        if (this.parentReference !is null) {
            this.parentReference.markStyleChildDirty();
        }
    }

    public bool needsStyleUpdate() const {
        return this.styleDirty || this.styleChildDirty;
    }

    public bool needsLayout(BoxConstraints constraints) const {
        return !this.arranged || this.childDirty || !(constraints == this.arrangedConstraints);
    }

    public void calculateRendererBoxStyle() {
        this.siliconRenderer.calculateRenderStyle(this.boxStyle);
    }
    
    public void updateStyles() {
        if (this.styleDirty) {
            this.calculateRendererBoxStyle();
            this.styleDirty = false;
        }
        this.eachChild((View child) { child.updateStyles(); });
        this.styleChildDirty = false;
    }

    public this() {
        this.siliconRenderer = new SiliconRenderer();
    }

    public void eachChild(scope void delegate(View child) visit) {}

    private bool hasFixedSize() const {
        return !isNaN(this.layoutStyle.width) && !isNaN(this.layoutStyle.height)
            && !this.layoutStyle.horizontalStretch && !this.layoutStyle.verticalStretch;
    }

    public void updateState() {
        this.markLayoutDirty();
        this.markStyleDirty();
    }

    public void markLayoutDirty() {
        const bool contained = this.arranged && this.hasFixedSize() && this.layoutStyle is this.arrangedStyle;
        this.arranged = false;
        this.measured = false;
        if (this.parentReference is null) return;
        if (contained) this.parentReference.markChildDirty();
        else this.parentReference.markLayoutDirty();
    }

    private void markChildDirty() {
        this.childDirty = true;
        if (this.parentReference !is null) this.parentReference.markChildDirty();
    }

    public void render(SDL_Renderer* renderer, Matrix matrix, float opacity = 1.0f) {
        this.siliconRenderer.render(renderer, this.boxStyle, matrix, opacity);
    }

    public void renderTree(SDL_Renderer* renderer, Matrix parent, float parentOpacity = 1.0f) {
        const frame = this.boxStyle.frame;
        Matrix matrix = parent.multiply(Matrix.around(this.boxStyle.transform,
            frame.beginX + frame.width * 0.5f, frame.beginY + frame.height * 0.5f));
        const float worldOpacity = parentOpacity * clamp(this.boxStyle.transform.opacity, 0.0f, 1.0f);
        this.worldMatrix = matrix;
        this.render(renderer, matrix, worldOpacity);
        this.eachChild((View child) { child.renderTree(renderer, matrix, worldOpacity); });
    }

    public void move(float dx, float dy) {
        if (dx == 0.0f && dy == 0.0f) return;
        this.originX += dx;
        this.originY += dy;
        this.boxStyle.frame.beginX += dx;
        this.boxStyle.frame.beginY += dy;
        this.eachChild((View child) { child.move(dx, dy); });
    }

    private void refresh() {
        if (!this.arranged) {
            this.calculateOwnFrame(this.originX, this.originY, this.arrangedConstraints);
        } else if (this.childDirty) {
            this.eachChild((View child) { child.refresh(); });
            this.childDirty = false;
        }
    }

    public Frame measure(BoxConstraints constraints) {
        if (!this.measured || constraints !is this.measuredConstraints) {
            this.measuredSize = this.calculateOwnFrame(0.0f, 0.0f, constraints);
            this.measuredConstraints = constraints;
            this.measured = true;
        }
        return this.measuredSize;
    }

    public void updateCrop(float endX, float endY, float offsetX, float offsetY) {
        const float limitX = min(endX, this.originX - offsetX + this.arrangedConstraints.maxWidth);
        const float limitY = min(endY, this.originY - offsetY + this.arrangedConstraints.maxHeight);
        const float totalX = offsetX + this.layoutStyle.left;
        const float totalY = offsetY + this.layoutStyle.top;
        const frame = this.boxStyle.frame;

        this.boxStyle.crop.fromEndX = max(0.0f, frame.beginX - totalX + frame.width - limitX);
        this.boxStyle.crop.fromEndY = max(0.0f, frame.beginY - totalY + frame.height - limitY);

        this.eachChild((View child) { child.updateCrop(limitX, limitY, totalX, totalY); });
    }

    public Frame calculateOwnFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        if (this.arranged && boxConstraints is this.arrangedConstraints) {
            this.move(beginX - this.originX, beginY - this.originY);
            this.refresh();
        } else {
            this.originX = beginX;
            this.originY = beginY;
            this.arrangedSize = this.layoutBox(beginX, beginY, boxConstraints);
            this.arrangedConstraints = boxConstraints;
            this.arrangedStyle = this.layoutStyle;
            this.arranged = true;
            this.childDirty = false;
        }
        return Frame(beginX, beginY, this.arrangedSize.width, this.arrangedSize.height);
    }

    public Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        return Frame(beginX, beginY, 0.0f, 0.0f);
    }

    protected Frame layoutBox(float beginX, float beginY, BoxConstraints boxConstraints) {
        immutable float margin_left = this.layoutStyle.margin.left;
        immutable float margin_top = this.layoutStyle.margin.top;
        immutable float margin_horizontal = margin_left + this.layoutStyle.margin.right;
        immutable float margin_vertical = margin_top + this.layoutStyle.margin.bottom;

        immutable float padding_left = this.layoutStyle.padding.left;
        immutable float padding_top = this.layoutStyle.padding.top;
        immutable float padding_horizontal = padding_left + this.layoutStyle.padding.right;
        immutable float padding_vertical = padding_top + this.layoutStyle.padding.bottom;

        immutable float box_begin_x = beginX + margin_left;
        immutable float box_begin_y = beginY + margin_top;

        immutable bool percent_width = !isNaN(this.layoutStyle.percentWidth) && boxConstraints.maxWidth.isFinite;
        immutable bool percent_height = !isNaN(this.layoutStyle.percentHeight) && boxConstraints.maxHeight.isFinite;

        immutable float style_width = percent_width
            ? max(boxConstraints.maxWidth * max(this.layoutStyle.percentWidth, 0.0f) / 100.0f - margin_horizontal, 0.0f)
            : this.layoutStyle.width;
        immutable float style_height = percent_height
            ? max(boxConstraints.maxHeight * max(this.layoutStyle.percentHeight, 0.0f) / 100.0f - margin_vertical, 0.0f)
            : this.layoutStyle.height;

        immutable bool stretch_width = !percent_width && this.layoutStyle.horizontalStretch && boxConstraints.maxWidth.isFinite;
        immutable bool stretch_height = !percent_height && this.layoutStyle.verticalStretch && boxConstraints.maxHeight.isFinite;

        immutable float style_max_box_w = this.layoutStyle.maxWidth.isFinite ? max(this.layoutStyle.maxWidth - margin_horizontal, 0.0f) : float.infinity;
        immutable float style_max_box_h = this.layoutStyle.maxHeight.isFinite ? max(this.layoutStyle.maxHeight - margin_vertical, 0.0f) : float.infinity;
        immutable float style_min_box_w = max(this.layoutStyle.minWidth - margin_horizontal, 0.0f);
        immutable float style_min_box_h = max(this.layoutStyle.minHeight - margin_vertical, 0.0f);

        immutable float constraint_max_width = max(boxConstraints.maxWidth - margin_horizontal, 0.0f);
        immutable float style_max_width = isNaN(style_width) ? style_max_box_w : min(style_width, style_max_box_w);
        immutable float effective_max_width = min(constraint_max_width, style_max_width);

        immutable float constraint_max_height = max(boxConstraints.maxHeight - margin_vertical, 0.0f);
        immutable float style_max_height = isNaN(style_height) ? style_max_box_h : min(style_height, style_max_box_h);
        immutable float effective_max_height = min(constraint_max_height, style_max_height);

        immutable float min_box_w = max(style_min_box_w, min(boxConstraints.minWidth - margin_horizontal, style_max_box_w));
        immutable float min_box_h = max(style_min_box_h, min(boxConstraints.minHeight - margin_vertical, style_max_box_h));

        float effective_min_width = min_box_w;
        float effective_min_height = min_box_h;
        if (stretch_width || !isNaN(style_width)) effective_min_width = max(min_box_w, effective_max_width);
        if (stretch_height || !isNaN(style_height)) effective_min_height = max(min_box_h, effective_max_height);

        immutable float max_content_width = max(effective_max_width - padding_horizontal, 0.0f);
        immutable float min_content_width = max(min(effective_min_width, effective_max_width) - padding_horizontal, 0.0f);
        immutable float max_content_height = max(effective_max_height - padding_vertical, 0.0f);
        immutable float min_content_height = max(min(effective_min_height, effective_max_height) - padding_vertical, 0.0f);

        immutable Frame content_frame = this.calculateContentFrame(
            box_begin_x + this.layoutStyle.left + padding_left,
            box_begin_y + this.layoutStyle.top + padding_top,
            BoxConstraints(min_content_width, min_content_height, max_content_width, max_content_height));

        immutable float raw_box_width = stretch_width ? constraint_max_width
            : (isNaN(style_width) ? content_frame.width + padding_horizontal : style_width);
        immutable float raw_box_height = stretch_height ? constraint_max_height
            : (isNaN(style_height) ? content_frame.height + padding_vertical : style_height);
        immutable float box_width = clamp(raw_box_width, min_box_w, max(min_box_w, style_max_box_w));
        immutable float box_height = clamp(raw_box_height, min_box_h, max(min_box_h, style_max_box_h));

        this.boxStyle.frame = Frame(box_begin_x + this.layoutStyle.left, box_begin_y + this.layoutStyle.top,
            box_width, box_height);
        this.boxStyle.padding = this.layoutStyle.padding;

        immutable float raw_outer_width = stretch_width ? boxConstraints.maxWidth : (box_width + margin_horizontal);
        immutable float raw_outer_height = stretch_height ? boxConstraints.maxHeight : (box_height + margin_vertical);
        immutable float outer_min_w = max(this.layoutStyle.minWidth, boxConstraints.minWidth);
        immutable float outer_max_w = max(outer_min_w, min(this.layoutStyle.maxWidth, boxConstraints.maxWidth));
        immutable float outer_min_h = max(this.layoutStyle.minHeight, boxConstraints.minHeight);
        immutable float outer_max_h = max(outer_min_h, min(this.layoutStyle.maxHeight, boxConstraints.maxHeight));
        immutable float outer_width = clamp(raw_outer_width, outer_min_w, outer_max_w);
        immutable float outer_height = clamp(raw_outer_height, outer_min_h, outer_max_h);

        return Frame(beginX, beginY, outer_width, outer_height);
    }

    public This createAnimation(this This, V)(Animation delegate(V self) animation) if (is(This : V)) {
        assert(this !is null, "createAnimation: 'this' is null");

        V target = cast(V) this;
        assert(target !is null, "createAnimation: cast(V) failed");

        this.animations ~= animation(target);
        return cast(This) this;
    }

    public This createAnimation(this This)(Animation anim) {
        assert(this !is null, "createAnimation: 'this' is null");
        this.animations ~= anim;
        return cast(This) this;
    }

    public void runEachAnimationForEachChild(ulong ticks) {
        return;
    }
}

public class LeafView : View {
    public override Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        return Frame(beginX, beginY, 0.0f, 0.0f);
    }

    public override void runEachAnimationForEachChild(ulong ticks) {
        if (this.animations.length == 0) return;

        for (size_t i = 0; i < this.animations.length; ) {
            auto anim = &this.animations[i];
            anim.getValue(ticks);

            if (anim.isFinished) {
                this.animations = this.animations[0 .. i] ~ this.animations[i + 1 .. $];
            } else {
                i++;
            }
        }
    }
}

public class WrapperView : View {
    public View child;

    public this(View child = null) {
        super();
        this.child = child;
        View content = this.content();
        if (content !is null) this.child = content;
        if (this.child !is null) this.child.parentReference = this;
    }

    public View content() {
        return null;
    }

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        this.eachFrame(renderer);
        if (this.eachFrameHandler !is null) this.eachFrameHandler(renderer);
        if (this.child !is null) this.child.runEachFrameWithContent(renderer);
    }

    public override void runEachEventWithContent(SDL_Event event) {
        this.eachEvent(event);
        if (this.eachEventHandler !is null) this.eachEventHandler(event);
        if (this.child !is null) this.child.runEachEventWithContent(event);
    }

    public override void eachChild(scope void delegate(View child) visit) {
        if (this.child !is null) visit(this.child);
    }

    public override void runEachAnimationForEachChild(ulong ticks) {
        if (this.child !is null) {
            this.child.runEachAnimationForEachChild(ticks);
        }
    
        if (this.animations.length == 0) return;

        for (size_t i = 0; i < this.animations.length; ) {
            auto anim = &this.animations[i];
            anim.getValue(ticks);

            if (anim.isFinished) {
                this.animations = this.animations[0 .. i] ~ this.animations[i + 1 .. $];
            } else {
                i++;
            }
        }
    }

    public override Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        if (this.child is null) return Frame(beginX, beginY, 0.0f, 0.0f);

        immutable bool isHorizontal = this.layoutStyle.direction == AXIS.HORIZONTAL;

        float childMinW = 0.0f;
        float childMinH = 0.0f;

        immutable bool isStack = this.layoutStyle.direction == AXIS.STACK;
        immutable bool stretched = this.layoutStyle.crossAlignment == CROSS_ALIGNMENT.STRETCH;

        if (stretched && !isHorizontal && boxConstraints.maxWidth.isFinite
            && isNaN(this.child.layoutStyle.width) && isNaN(this.child.layoutStyle.percentWidth)) {
            childMinW = boxConstraints.maxWidth;
        }
        if (stretched && (isHorizontal || isStack) && boxConstraints.maxHeight.isFinite
            && isNaN(this.child.layoutStyle.height) && isNaN(this.child.layoutStyle.percentHeight)) {
            childMinH = boxConstraints.maxHeight;
        }

        immutable Frame childFrame = this.child.calculateOwnFrame(beginX, beginY,
            BoxConstraints(childMinW, childMinH, boxConstraints.maxWidth, boxConstraints.maxHeight));

        immutable float finalW = max(childFrame.width, boxConstraints.minWidth);
        immutable float finalH = max(childFrame.height, boxConstraints.minHeight);
        immutable float freeW = finalW - childFrame.width;
        immutable float freeH = finalH - childFrame.height;

        this.child.move(
            isHorizontal ? this.mainOffset(freeW) : this.crossOffset(freeW),
            isHorizontal ? this.crossOffset(freeH) : this.mainOffset(freeH));

        return Frame(beginX, beginY, finalW, finalH);
    }

    private float mainOffset(float free) const {
        final switch (this.layoutStyle.mainAlignment) {
            case MAIN_ALIGNMENT.START:
                return 0.0f;
            case MAIN_ALIGNMENT.CENTER:
            case MAIN_ALIGNMENT.SPACE_BETWEEN:
            case MAIN_ALIGNMENT.SPACE_AROUND:
            case MAIN_ALIGNMENT.SPACE_EVENLY:
                return free * 0.5f;
            case MAIN_ALIGNMENT.END:
                return free;
        }
    }

    private float crossOffset(float free) const {
        final switch (this.layoutStyle.crossAlignment) {
            case CROSS_ALIGNMENT.START:
            case CROSS_ALIGNMENT.STRETCH:
                return 0.0f;
            case CROSS_ALIGNMENT.CENTER:
                return free * 0.5f;
            case CROSS_ALIGNMENT.END:
                return free;
        }
    }
}

public class GroupView : View {
    public View[] children;

    private struct ChildPlacement {
        View view;
        Frame outerFrame;
        size_t lineIndex;
    }

    private struct LineInfo {
        size_t startIdx;
        size_t endIdx;
        float mainUsed;
        float crossMax;
        float lineBeginMain;
        float lineBeginCross;
    }

    private static bool usesPercent(View child, bool isHorizontal) {
        return !isNaN(isHorizontal ? child.layoutStyle.percentWidth : child.layoutStyle.percentHeight);
    }

    private static bool usesStretch(View child, bool isHorizontal) {
        if (usesPercent(child, isHorizontal)) return false;
        return isHorizontal ? child.layoutStyle.horizontalStretch : child.layoutStyle.verticalStretch;
    }

    public this(View[] children...) {
        super();
        this.children = children.dup;
        foreach (child; this.children) {
            if (child !is null) child.parentReference = this;
        }
    }

    public this(View[] children = null) {
        super();
        this.children = children;
        View[] content = this.content();
        if (content !is null) this.children ~= this.content();
        foreach (child; this.children) {
            if (child !is null) child.parentReference = this;
        }
    }

    public View[] content() {
        return null;
    }

    public override void runEachAnimationForEachChild(ulong ticks) {
        foreach (child; this.children) {
            child.runEachAnimationForEachChild(ticks);
        }

        if (this.animations.length == 0) return;

        for (size_t i = 0; i < this.animations.length; ) {
            auto anim = &this.animations[i];
            anim.getValue(ticks);

            if (anim.isFinished) {
                this.animations = this.animations[0 .. i] ~ this.animations[i + 1 .. $];
            } else {
                i++;
            }
        }
    }

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        this.eachFrame(renderer);
        if (this.eachFrameHandler !is null) this.eachFrameHandler(renderer);
        foreach (child; this.children) {
            if (child !is null) child.runEachFrameWithContent(renderer);
        }
    }

    public override void runEachEventWithContent(SDL_Event event) {
        this.eachEvent(event);
        if (this.eachEventHandler !is null) this.eachEventHandler(event);
        foreach (child; this.children) {
            if (child !is null) child.runEachEventWithContent(event);
        }
    }

    public void addChild(View child) {
        if (child is null) return;
        child.parentReference = this;
        if (this.appReference !is null) {
            child.setApplication(this.appReference);
        }
        this.children ~= child;
        this.markLayoutDirty();
    }

    public void removeChild(View child) {
        foreach (i, existing; this.children) {
            if (existing is child) {
                this.children = this.children[0 .. i] ~ this.children[i + 1 .. $];
                child.parentReference = null;
                this.markLayoutDirty();
                return;
            }
        }
    }

    public override void eachChild(scope void delegate(View child) visit) {
        foreach (child; this.children) {
            if (child !is null) visit(child);
        }
    }

    public override Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        View[] ordered;
        foreach (child; this.children) {
            if (child !is null) ordered ~= child;
        }
        if (ordered.length == 0) {
            return Frame(beginX, beginY, 0.0f, 0.0f);
        }

        if (this.layoutStyle.direction == AXIS.STACK) {
            return this.calculateStackFrame(ordered, beginX, beginY, boxConstraints);
        }

        immutable bool isHorizontal = (this.layoutStyle.direction == AXIS.HORIZONTAL);
        immutable float mainGap = isHorizontal ? this.layoutStyle.horizontalGap : this.layoutStyle.verticalGap;
        immutable float crossGap = isHorizontal ? this.layoutStyle.verticalGap : this.layoutStyle.horizontalGap;

        if (this.layoutStyle.reverse) {
            for (size_t i = 0; i < ordered.length / 2; i++) {
                immutable size_t j = ordered.length - 1 - i;
                auto tmp = ordered[i];
                ordered[i] = ordered[j];
                ordered[j] = tmp;
            }
        }

        immutable float mainBudget = isHorizontal ? boxConstraints.maxWidth : boxConstraints.maxHeight;

        float flexShare = float.infinity;
        if (!this.layoutStyle.wrap && mainBudget.isFinite) {
            float fixedMain = mainGap * cast(float)(ordered.length - 1);
            size_t flexCount = 0;
            foreach (child; ordered) {
                if (usesStretch(child, isHorizontal)) {
                    flexCount++;
                    continue;
                }
                immutable Frame probe = child.measure(
                    BoxConstraints(0.0f, 0.0f, boxConstraints.maxWidth, boxConstraints.maxHeight));
                fixedMain += isHorizontal ? probe.width : probe.height;
            }
            if (flexCount > 0) flexShare = max(0.0f, mainBudget - fixedMain) / flexCount;
        }

        ChildPlacement[] placements;
        placements.reserve(ordered.length);

        LineInfo[] lines;

        float cursorMain = isHorizontal ? beginX : beginY;
        float cursorCross = isHorizontal ? beginY : beginX;
        float remainingMain = mainBudget;

        size_t currentLineStart = 0;
        float currentLineMainUsed = 0.0f;
        float currentLineCrossMax = 0.0f;
        float currentLineBeginMain = cursorMain;
        float currentLineBeginCross = cursorCross;

        foreach (i, child; ordered) {
            float gapBefore = (i > currentLineStart) ? mainGap : 0.0f;

            if (this.layoutStyle.wrap && i > currentLineStart && mainBudget.isFinite) {
                immutable Frame probe = child.measure(
                    BoxConstraints(0.0f, 0.0f, boxConstraints.maxWidth, boxConstraints.maxHeight));
                immutable float probeMain = isHorizontal ? probe.width : probe.height;

                if (currentLineMainUsed + gapBefore + probeMain > mainBudget + 0.001f) {
                    lines ~= LineInfo(currentLineStart, i, currentLineMainUsed, currentLineCrossMax,
                        currentLineBeginMain, currentLineBeginCross);

                    cursorCross += currentLineCrossMax + crossGap;
                    cursorMain = isHorizontal ? beginX : beginY;
                    remainingMain = mainBudget;

                    currentLineStart = i;
                    currentLineMainUsed = 0.0f;
                    currentLineCrossMax = 0.0f;
                    currentLineBeginMain = cursorMain;
                    currentLineBeginCross = cursorCross;
                    gapBefore = 0.0f;
                }
            }

            float childMinW = 0.0f;
            float childMinH = 0.0f;

            immutable bool isFlex = flexShare.isFinite && usesStretch(child, isHorizontal);
            immutable bool isPercent = mainBudget.isFinite && usesPercent(child, isHorizontal);
            immutable float available = isPercent ? mainBudget
                : isFlex ? flexShare
                : (remainingMain.isFinite ? max(0.0f, remainingMain - gapBefore) : float.infinity);
            immutable float childMaxW = isHorizontal ? available : boxConstraints.maxWidth;
            immutable float childMaxH = isHorizontal ? boxConstraints.maxHeight : available;

            if (!this.layoutStyle.wrap && this.layoutStyle.crossAlignment == CROSS_ALIGNMENT.STRETCH) {
                if (isHorizontal && boxConstraints.maxHeight.isFinite
                    && isNaN(child.layoutStyle.height) && isNaN(child.layoutStyle.percentHeight)) {
                    childMinH = boxConstraints.maxHeight;
                } else if (!isHorizontal && boxConstraints.maxWidth.isFinite
                    && isNaN(child.layoutStyle.width) && isNaN(child.layoutStyle.percentWidth)) {
                    childMinW = boxConstraints.maxWidth;
                }
            }

            immutable float childBeginX = isHorizontal ? (cursorMain + gapBefore) : cursorCross;
            immutable float childBeginY = isHorizontal ? cursorCross : (cursorMain + gapBefore);

            immutable Frame childFrame = child.calculateOwnFrame(
                childBeginX,
                childBeginY,
                BoxConstraints(childMinW, childMinH, childMaxW, childMaxH));

            immutable float childMainSize = isHorizontal ? childFrame.width : childFrame.height;
            immutable float childCrossSize = isHorizontal ? childFrame.height : childFrame.width;

            placements ~= ChildPlacement(child, childFrame, lines.length);

            cursorMain = (isHorizontal ? childBeginX : childBeginY) + childMainSize;
            currentLineMainUsed = cursorMain - currentLineBeginMain;
            currentLineCrossMax = max(currentLineCrossMax, childCrossSize);

            if (remainingMain.isFinite) {
                remainingMain = max(0.0f, remainingMain - (gapBefore + childMainSize));
            }
        }

        lines ~= LineInfo(currentLineStart, ordered.length, currentLineMainUsed, currentLineCrossMax,
            currentLineBeginMain, currentLineBeginCross);

        float maxGroupMain = 0.0f;
        foreach (ref line; lines) {
            maxGroupMain = max(maxGroupMain, line.mainUsed);
        }

        immutable float maxGroupCross =
            (lines[$ - 1].lineBeginCross - (isHorizontal ? beginY : beginX)) + lines[$ - 1].crossMax;

        float finalW = isHorizontal ? maxGroupMain : maxGroupCross;
        float finalH = isHorizontal ? maxGroupCross : maxGroupMain;

        finalW = max(finalW, boxConstraints.minWidth);
        finalH = max(finalH, boxConstraints.minHeight);

        applyLineAlignments(
            placements,
            lines,
            isHorizontal,
            crossGap,
            isHorizontal ? finalW : finalH,
            isHorizontal ? finalH : finalW,
            isHorizontal ? beginX : beginY,
            isHorizontal ? beginY : beginX);

        return Frame(beginX, beginY, finalW, finalH);
    }

    private void applyLineAlignments(
        ChildPlacement[] placements,
        LineInfo[] lines,
        bool isHorizontal,
        float crossGap,
        float groupMainSize,
        float groupCrossSize,
        float groupBeginMain,
        float groupBeginCross
    ) {
        if (lines.length == 0) return;

        float totalLinesCross = 0.0f;
        foreach (i, line; lines) {
            totalLinesCross += line.crossMax;
            if (i + 1 < lines.length) totalLinesCross += crossGap;
        }
        immutable float crossFreeTotal = max(0.0f, groupCrossSize - totalLinesCross);

        float lineCrossShift = 0.0f;
        if (lines.length > 1) {
            final switch (this.layoutStyle.crossAlignment) {
                case CROSS_ALIGNMENT.START:
                case CROSS_ALIGNMENT.STRETCH:
                    break;
                case CROSS_ALIGNMENT.CENTER:
                    lineCrossShift = crossFreeTotal * 0.5f;
                    break;
                case CROSS_ALIGNMENT.END:
                    lineCrossShift = crossFreeTotal;
                    break;
            }
        }

        foreach (line; lines) {
            immutable size_t n = line.endIdx - line.startIdx;
            if (n == 0) continue;

            immutable float freeMain = max(0.0f, groupMainSize - line.mainUsed);

            float mainOffset = 0.0f;
            float extraBetween = 0.0f;

            final switch (this.layoutStyle.mainAlignment) {
                case MAIN_ALIGNMENT.START:
                    break;
                case MAIN_ALIGNMENT.CENTER:
                    mainOffset = freeMain * 0.5f;
                    break;
                case MAIN_ALIGNMENT.END:
                    mainOffset = freeMain;
                    break;
                case MAIN_ALIGNMENT.SPACE_BETWEEN:
                    if (n > 1) extraBetween = freeMain / cast(float)(n - 1);
                    else mainOffset = freeMain * 0.5f;
                    break;
                case MAIN_ALIGNMENT.SPACE_AROUND:
                    extraBetween = freeMain / cast(float)n;
                    mainOffset = extraBetween * 0.5f;
                    break;
                case MAIN_ALIGNMENT.SPACE_EVENLY:
                    extraBetween = freeMain / cast(float)(n + 1);
                    mainOffset = extraBetween;
                    break;
            }

            float accumMain = mainOffset;
            for (size_t i = line.startIdx; i < line.endIdx; i++) {
                auto p = placements[i];
                immutable float childCross = isHorizontal ? p.outerFrame.height : p.outerFrame.width;
                immutable float crossOffset = lineCrossShift + computeSingleLineCrossOffset(
                    lines.length == 1 ? groupCrossSize : line.crossMax, childCross);

                p.view.move(
                    isHorizontal ? accumMain : crossOffset,
                    isHorizontal ? crossOffset : accumMain);
                accumMain += extraBetween;
            }
        }
    }

    private Frame calculateStackFrame(View[] ordered, float beginX, float beginY, BoxConstraints boxConstraints) {
        immutable bool stretched = this.layoutStyle.crossAlignment == CROSS_ALIGNMENT.STRETCH;
        Frame[] frames;
        frames.reserve(ordered.length);

        float finalW = boxConstraints.minWidth;
        float finalH = boxConstraints.minHeight;

        foreach (child; ordered) {
            float childMinW = 0.0f;
            float childMinH = 0.0f;

            if (stretched && boxConstraints.maxWidth.isFinite
                && isNaN(child.layoutStyle.width) && isNaN(child.layoutStyle.percentWidth)) {
                childMinW = boxConstraints.maxWidth;
            }
            if (stretched && boxConstraints.maxHeight.isFinite
                && isNaN(child.layoutStyle.height) && isNaN(child.layoutStyle.percentHeight)) {
                childMinH = boxConstraints.maxHeight;
            }

            immutable Frame childFrame = child.calculateOwnFrame(beginX, beginY,
                BoxConstraints(childMinW, childMinH, boxConstraints.maxWidth, boxConstraints.maxHeight));

            frames ~= childFrame;
            finalW = max(finalW, childFrame.width);
            finalH = max(finalH, childFrame.height);
        }

        foreach (i, child; ordered) {
            child.move(
                this.computeSingleLineCrossOffset(finalW, frames[i].width),
                this.computeStackMainOffset(finalH, frames[i].height));
        }

        return Frame(beginX, beginY, finalW, finalH);
    }

    private float computeStackMainOffset(float groupSize, float childSize) const {
        immutable float free = max(0.0f, groupSize - childSize);
        final switch (this.layoutStyle.mainAlignment) {
            case MAIN_ALIGNMENT.START:
                return 0.0f;
            case MAIN_ALIGNMENT.CENTER:
            case MAIN_ALIGNMENT.SPACE_BETWEEN:
            case MAIN_ALIGNMENT.SPACE_AROUND:
            case MAIN_ALIGNMENT.SPACE_EVENLY:
                return free * 0.5f;
            case MAIN_ALIGNMENT.END:
                return free;
        }
    }

    private float computeSingleLineCrossOffset(float groupCrossSize, float childCrossSize) {
        immutable float freeCross = max(0.0f, groupCrossSize - childCrossSize);
        final switch (this.layoutStyle.crossAlignment) {
            case CROSS_ALIGNMENT.START:
            case CROSS_ALIGNMENT.STRETCH:
                return 0.0f;
            case CROSS_ALIGNMENT.CENTER:
                return freeCross * 0.5f;
            case CROSS_ALIGNMENT.END:
                return freeCross;
        }
    }
}

public class Label : LeafView {
    private string text;
    private Color textColor;
    private float scale;

    public this(string text = "", float scale = 1.0f, Color textColor = Color(255, 255, 255, 255)) {
        super();
        this.text = text;
        this.scale = scale;
        this.textColor = textColor;
    }

    public override Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        return Frame(beginX, beginY,
            this.siliconRenderer.measureTextWidth(this.text, this.scale),
            this.siliconRenderer.measureTextHeight(this.text, this.scale));
    }

    public override void calculateRendererBoxStyle() {
        super.calculateRendererBoxStyle();
        this.siliconRenderer.calculateText(this.text, this.scale, this.textColor);
    }

    public This setText(this This)(string value) {
        This self = cast(This) this;
        if (value == this.text) return self;
        self.text = value;
        self.markStyleDirty();
        self.markLayoutDirty();
        return self;
    }

    public string getText() {
        return this.text;
    }

    public override void render(SDL_Renderer* renderer, Matrix matrix, float opacity = 1.0f) {
        super.render(renderer, matrix, opacity);
        this.siliconRenderer.renderText(renderer, this.boxStyle, matrix, opacity);
    }
}

public class PointerRouter {
    private View[][PointerId] captures;
    private View[] hovered;

    public void handle(const ref SDL_Event event, View[] roots) {
        switch (event.type) {
            case SDL_EVENT_MOUSE_BUTTON_DOWN:
            case SDL_EVENT_MOUSE_BUTTON_UP: {
                if (event.button.which == SDL_TOUCH_MOUSEID || event.button.button != SDL_BUTTON_LEFT) break;
                const buttonPhase = event.type == SDL_EVENT_MOUSE_BUTTON_DOWN ? POINTER_PHASE.DOWN : POINTER_PHASE.UP;
                this.route(PointerId(false, 0), buttonPhase, event.button.x, event.button.y, roots);
                break;
            }
            case SDL_EVENT_MOUSE_MOTION: {
                if (event.motion.which == SDL_TOUCH_MOUSEID) break;
                this.route(PointerId(false, 0), POINTER_PHASE.MOVE, event.motion.x, event.motion.y, roots);
                break;
            }
            case SDL_EVENT_FINGER_DOWN:
            case SDL_EVENT_FINGER_MOTION:
            case SDL_EVENT_FINGER_UP:
            case SDL_EVENT_FINGER_CANCELED: {
                POINTER_PHASE fingerPhase = POINTER_PHASE.MOVE;
                if (event.type == SDL_EVENT_FINGER_DOWN) fingerPhase = POINTER_PHASE.DOWN;
                else if (event.type == SDL_EVENT_FINGER_UP) fingerPhase = POINTER_PHASE.UP;
                else if (event.type == SDL_EVENT_FINGER_CANCELED) fingerPhase = POINTER_PHASE.CANCEL;
                this.route(PointerId(true, event.tfinger.fingerID), fingerPhase,
                    event.tfinger.x, event.tfinger.y, roots);
                break;
            }
            case SDL_EVENT_WINDOW_MOUSE_LEAVE: {
                if (PointerId(false, 0) !in this.captures) this.clearHover();
                break;
            }
            case SDL_EVENT_WINDOW_FOCUS_LOST: {
                this.cancelAll();
                break;
            }
            default:
                break;
        }
    }

    private PointerEvent makeEvent(PointerId id, POINTER_PHASE phase, float x, float y) {
        PointerEvent result;
        result.pointer = id;
        result.phase = phase;
        result.x = x;
        result.y = y;
        result.time = SDL_GetTicks();
        return result;
    }

    private void route(PointerId id, POINTER_PHASE phase, float x, float y, View[] roots) {
        auto event = this.makeEvent(id, phase, x, y);
        if (phase == POINTER_PHASE.DOWN) this.captures[id] = this.hitTest(x, y, roots);

        View[] targets = this.captures.get(id, null);
        foreach (view; targets) {
            if (!this.isAttached(view, roots)) continue;
            event.inside = view.containsPoint(x, y);
            view.handlePointer(event);
        }

        if (phase == POINTER_PHASE.UP || phase == POINTER_PHASE.CANCEL) this.captures.remove(id);
        if (id.touch) return;

        View[] under;
        if (id in this.captures) {
            foreach (view; this.captures[id]) {
                if (view.containsPoint(x, y)) under ~= view;
            }
        } else {
            under = this.hitTest(x, y, roots);
        }
        this.updateHover(under, event);
    }

    private View[] hitTest(float x, float y, View[] roots) {
        View[] hits;
        foreach_reverse (root; roots) {
            if (this.collect(root, x, y, hits)) break;
        }
        return hits;
    }

    private bool collect(View view, float x, float y, ref View[] hits) {
        if (view.pointerEvents() == POINTER_EVENTS.NONE) return false;

        View[] children;
        view.eachChild((View child) { children ~= child; });

        bool occluded = false;
        foreach_reverse (child; children) {
            if (this.collect(child, x, y, hits)) {
                occluded = true;
                break;
            }
        }

        const bool claimed = hits.any!(hit => hit.pointerEvents() == POINTER_EVENTS.BLOCK);
        if (claimed || !view.containsPoint(x, y)) return occluded || claimed;

        hits ~= view;
        return occluded || view.blocksPointer();
    }

    private void updateHover(View[] next, PointerEvent event) {
        auto previous = this.hovered;
        this.hovered = next;
        foreach (view; previous) {
            if (!next.canFind!((a, b) => a is b)(view)) view.handleHover(false, event);
        }
        foreach (view; next) view.handleHover(true, event);
    }

    private void clearHover() {
        this.updateHover(null, this.makeEvent(PointerId(false, 0), POINTER_PHASE.CANCEL, -1.0f, -1.0f));
    }

    private bool isAttached(View view, View[] roots) {
        for (View node = view; node !is null; node = node.parentReference) {
            foreach (root; roots) {
                if (node is root) return true;
            }
        }
        return false;
    }

    private void cancelAll() {
        foreach (id; this.captures.keys) {
            auto event = this.makeEvent(id, POINTER_PHASE.CANCEL, -1.0f, -1.0f);
            foreach (view; this.captures.get(id, null)) view.handlePointer(event);
            this.captures.remove(id);
        }
        this.clearHover();
    }
}

public class GestureDetector : WrapperView {
    public float touchSlop = 10.0f;
    public ulong longPressMillis = 500;
    public bool holdDuringDrag = true;

    private bool delegate() canInteractHandler;
    private bool hovered;
    private bool pressed;
    private bool tracking;
    private bool dragging;
    private bool dragOccurred;
    private bool longPressFired;
    private bool hasStartEvent;
    private PointerEvent startEvent;
    private PointerEvent lastEvent;

    private void delegate(PointerEvent) onPressInHandler;
    private void delegate(PointerEvent) onPressOutHandler;
    private void delegate(PointerEvent) onTapHandler;
    private void delegate(PointerEvent) onLongPressHandler;
    private void delegate(PointerEvent) onDragHandler;
    private void delegate(PointerEvent) onHoldHandler;
    private void delegate(PointerEvent) onCancelHandler;
    private void delegate(PointerEvent) onHoverInHandler;
    private void delegate(PointerEvent) onHoverHandler;
    private void delegate(PointerEvent) onHoverOutHandler;

    private bool onDragHasHandler = false;
    private bool onTapHasHandler = false;

    public auto ref onPressIn(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onPressInHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onPressOut(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onPressOutHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onTap(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onTapHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        this.onTapHasHandler = (cb !is null);
        return cast(This) this;
    }
    public auto ref onLongPress(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onLongPressHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onDrag(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onDragHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        this.onDragHasHandler = (cb !is null);
        return cast(This) this;
    }
    public auto ref onHold(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onHoldHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onCancel(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onCancelHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onHoverIn(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onHoverInHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onHover(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onHoverHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }
    public auto ref onHoverOut(this This)(void delegate(PointerEvent event, This self) cb) {
        this.onHoverOutHandler = cb is null ? null : (PointerEvent e) { cb(e, cast(This) this); };
        return cast(This) this;
    }

    public this(View child = null) {
        super(child);
        this.pointerEvents(POINTER_EVENTS.BLOCK);
    }

    public This canInteract(this This)(bool delegate() callback) {
        auto self = cast(This) this;
        GestureDetector base = self;
        if (base !is null) base.canInteractHandler = callback;
        return self;
    }

    public bool isPressed() const { return this.pressed; }
    public bool isHovered() const { return this.hovered; }
    public bool isDragging() const { return this.dragging; }
    public bool isTracking() const { return this.tracking; }

    protected bool canInteractOverride() { return true; }
    protected bool hasDragOverride() const { return false; }
    protected bool hasTapOverride() const { return false; }
    protected void onPressIn(PointerEvent event) {}
    protected void onPressOut(PointerEvent event) {}
    protected void onTap(PointerEvent event) {}
    protected void onLongPress(PointerEvent event) {}
    protected void onDrag(PointerEvent event) {}
    protected void onHold(PointerEvent event) {}
    protected void onCancel(PointerEvent event) {}
    protected void onHoverIn(PointerEvent event) {}
    protected void onHover(PointerEvent event) {}
    protected void onHoverOut(PointerEvent event) {}

    public override void handlePointer(PointerEvent event) {
        if (!this.interactionAllowed()) {
            this.cancel(event);
            return;
        }

        if (event.phase == POINTER_PHASE.DOWN) {
            if (this.tracking || !event.inside) return;
            this.tracking = true;
            this.dragging = false;
            this.dragOccurred = false;
            this.longPressFired = false;
            this.hasStartEvent = true;
            this.startEvent = event;
            this.lastEvent = event;
            this.setPressed(true, event);
            return;
        }

        if (!this.tracking || !this.hasStartEvent || event.pointer != this.startEvent.pointer) return;

        final switch (event.phase) {
            case POINTER_PHASE.DOWN:
                break;
            case POINTER_PHASE.MOVE: {
                const float totalX = event.x - this.startEvent.x;
                const float totalY = event.y - this.startEvent.y;
                if (!this.dragging
                    && totalX * totalX + totalY * totalY > this.touchSlop * this.touchSlop) {
                    this.dragging = true;
                    this.dragOccurred = true;
                }

                PointerEvent moveEvent = event;
                moveEvent.deltaX = event.x - this.lastEvent.x;
                moveEvent.deltaY = event.y - this.lastEvent.y;
                this.lastEvent = moveEvent;

                if (this.dragging) {
                    this.onDrag(moveEvent);
                    this.emit(this.onDragHandler, moveEvent);
                }
                break;
            }
            case POINTER_PHASE.UP: {
                PointerEvent upEvent = event;
                upEvent.deltaX = event.x - this.lastEvent.x;
                upEvent.deltaY = event.y - this.lastEvent.y;

                const bool hadDrag = this.dragOccurred
                    && (this.onDragHasHandler || this.hasDragOverride());
                const bool hasTap = this.onTapHasHandler || this.hasTapOverride();
                const bool tapped = this.pressed && event.inside
                    && !hadDrag && (!this.longPressFired || hasTap);

                this.tracking = false;
                this.dragging = false;
                this.hasStartEvent = false;
                this.setPressed(false, upEvent);
                if (tapped) {
                    this.onTap(upEvent);
                    this.emit(this.onTapHandler, upEvent);
                }
                this.dragOccurred = false;
                break;
            }
            case POINTER_PHASE.CANCEL:
                this.cancel(event);
                break;
        }
    }

    public override void handleHover(bool inside, PointerEvent event) {
        const bool next = inside && this.interactionAllowed();
        if (next != this.hovered) {
            this.hovered = next;
            if (next) {
                this.onHoverIn(event);
                this.emit(this.onHoverInHandler, event);
            } else {
                this.onHoverOut(event);
                this.emit(this.onHoverOutHandler, event);
            }
        } else if (next) {
            this.onHover(event);
            this.emit(this.onHoverHandler, event);
        }
    }

    public override void runEachFrameWithContent(SDL_Renderer* renderer) {
        if (this.tracking && !this.interactionAllowed()) {
            this.cancel(this.hasStartEvent ? this.lastEvent : PointerEvent.init);
        } else if (this.tracking && this.pressed && this.hasStartEvent) {
            if (this.holdDuringDrag || !this.dragging) {
                this.onHold(this.lastEvent);
                this.emit(this.onHoldHandler, this.lastEvent);
            }
            if (!this.dragging && !this.longPressFired
                && SDL_GetTicks() - this.startEvent.time >= this.longPressMillis) {
                this.longPressFired = true;
                if (!this.onTapHasHandler && !this.hasTapOverride()) {
                    this.onLongPress(this.lastEvent);
                    this.emit(this.onLongPressHandler, this.lastEvent);
                }
            }
        }
        super.runEachFrameWithContent(renderer);
    }

    private bool interactionAllowed() {
        if (!this.canInteractOverride()) return false;
        return this.canInteractHandler is null || this.canInteractHandler();
    }

    private void setPressed(bool value, PointerEvent event) {
        if (value == this.pressed) return;
        this.pressed = value;
        if (value) {
            this.onPressIn(event);
            this.emit(this.onPressInHandler, event);
        } else {
            this.onPressOut(event);
            this.emit(this.onPressOutHandler, event);
        }
    }

    private void cancel(PointerEvent event) {
        if (!this.tracking) return;
        this.tracking = false;
        this.dragging = false;
        this.dragOccurred = false;
        this.hasStartEvent = false;
        this.setPressed(false, event);
        this.onCancel(event);
        this.emit(this.onCancelHandler, event);
    }

    private void emit(void delegate(PointerEvent) handler, PointerEvent event) {
        if (handler !is null) handler(event);
    }
}

public class VStack : GroupView {
    public this(View[] children...) {
        this.vertical();
        super(children);
    }
}

public class HStack : GroupView {
    public this(View[] children...) {
        this.horizontal();
        super(children);
    }
}

public class ZStack : GroupView {
    public this(View[] children...) {
        this.stack();
        super(children);
    }
}
