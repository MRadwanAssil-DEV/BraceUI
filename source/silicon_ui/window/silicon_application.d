module silicon_ui.window.silicon_application;

import std.algorithm : filter;
import std.array : array;

import silicon_ui.style.style;
import silicon_ui.window.window_properties;
import silicon_ui.window.sdl_window_manager;
import silicon_ui.window.viewport;
import silicon_ui.views.view;
import silicon_ui.views.wrapper_view;
import silicon_ui.pointer_router.pointer_router;

import silicon_ui.sdl.sdl3_c;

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
        this.backgroundColor(Color.surfaceLight);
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
        SiliconApplication.width = this._windowProperties.width;
        SiliconApplication.height = this._windowProperties.height;
        this.viewport = new Viewport();
        this.viewport.setWindowProperties(this._windowProperties);
        this.viewport.setRendererLoopCallback((SDL_Renderer* renderer, SDL_Event event) {
            this.rendererLoopCallback(renderer, event);
        });
        this.viewport.initializeVideo();
        scope(failure) this.viewport.shutdown();
        this.calculate();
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
