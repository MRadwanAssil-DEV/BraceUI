module silicon_ui.views.view;

import std.algorithm.comparison : max, min, clamp;
import std.math : PI, abs, cos, floor, isFinite, isNaN, pow, round, sin, exp, sqrt;

import silicon_ui.style.style_builder;
import silicon_ui.style.style;

import silicon_ui.renderer.silicon_renderer;
import silicon_ui.window.silicon_application;

import silicon_ui.animation.animation;

import silicon_ui.sdl.sdl3_c;

public class View : StyleBuilder {
    protected SiliconRenderer siliconRenderer;
    protected SiliconRenderer.ClipShape[] activeClipShapes;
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
    protected void delegate(SDL_Renderer* renderer) eachFrameHandler;
    protected void delegate(SDL_Event event) eachEventHandler;
    protected Animation[] animations = [];
    
    public this() {
        this.siliconRenderer = new SiliconRenderer();
    }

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
        this.siliconRenderer.render(renderer, this.boxStyle, matrix, opacity, this.activeClipShapes);
    }

    public void renderTree(SDL_Renderer* renderer, Matrix parent, float parentOpacity = 1.0f, SiliconRenderer.ClipShape[] clipShapes = null) {
        const frame = this.boxStyle.frame;
        Matrix matrix = parent.multiply(Matrix.around(this.boxStyle.transform,
            frame.beginX + frame.width * 0.5f, frame.beginY + frame.height * 0.5f));
        const float worldOpacity = parentOpacity * clamp(this.boxStyle.transform.opacity, 0.0f, 1.0f);
        this.worldMatrix = matrix;
        this.activeClipShapes = clipShapes;
        scope(exit) this.activeClipShapes = null;
        this.render(renderer, matrix, worldOpacity);
        SiliconRenderer.ClipShape[] childClipShapes = clipShapes;
        const CornerRadius radius = this.boxStyle.cornerRadius;
        if (radius.cornerRadiusType == CORNER_RADIUS_TYPE.CIRCLE
            || radius.topLeft > 0.0f || radius.topRight > 0.0f
            || radius.bottomLeft > 0.0f || radius.bottomRight > 0.0f) {
            childClipShapes = clipShapes.dup;
            childClipShapes ~= this.siliconRenderer.roundedClip(this.boxStyle, matrix);
        }
        this.eachChild((View child) { child.renderTree(renderer, matrix, worldOpacity, childClipShapes); });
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
