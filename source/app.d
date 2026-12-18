import braceui;
import std.algorithm.comparison : max, min;
import std.math : fabs, isNaN;
import std.format : sformat;

private float clampF(float v, float lo, float hi) {
    if (v < lo) return lo;
    if (v > hi) return hi;
    return v;
}

private void drawText(
    SDL_Renderer* renderer,
    const(char)[] text,
    float x,
    float y,
    Color color,
    float scale = 1.0f
) {
    if (renderer is null || text.length == 0 || color.alpha == 0) return;

    char[256] buf = void;
    size_t len = min(text.length, buf.length - 1);
    buf[0 .. len] = text[0 .. len];
    buf[len] = '\0';

    SDL_SetRenderScale(renderer, scale, scale);
    SDL_SetRenderDrawBlendMode(renderer, SDL_BLENDMODE_BLEND);
    SDL_SetRenderDrawColor(renderer, color.red, color.green, color.blue, color.alpha);
    SDL_RenderDebugText(renderer, x / scale, y / scale, buf.ptr);
    SDL_SetRenderScale(renderer, 1.0f, 1.0f);
}

private void drawCenteredText(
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
    drawText(renderer, text, tx, ty, color, scale);
}

/// Overlay container: stacks all children on top of each other at the same origin.
class ZStack : View {
    public this(View[] children...) {
        super(children);
    }

    override protected void measureLayout() {
        float contentWidth = 0;
        float contentHeight = 0;

        foreach (child; this.children) {
            if (child is null) continue;
            child.measureLayout();

            immutable float outerW = child.layoutFrame.width + child.marginLeft + child.marginRight;
            immutable float outerH = child.layoutFrame.height + child.marginTop + child.marginBottom;
            contentWidth = max(contentWidth, outerW);
            contentHeight = max(contentHeight, outerH);
        }

        immutable float paddingX = this.paddingLeft + this.paddingRight;
        immutable float paddingY = this.paddingTop + this.paddingBottom;

        float computedWidth = this.style.frame.width.isNaN
            ? contentWidth + paddingX
            : this.style.frame.width;
        if (this.minimumWidth >= 0) {
            computedWidth = max(computedWidth, this.minimumWidth);
        }
        this.layoutFrame.width = computedWidth;

        float computedHeight = this.style.frame.height.isNaN
            ? contentHeight + paddingY
            : this.style.frame.height;
        if (this.minimumHeight >= 0) {
            computedHeight = max(computedHeight, this.minimumHeight);
        }
        this.layoutFrame.height = computedHeight;
    }

    override protected void layoutChildren() {
        immutable float originX = this.layoutFrame.beginX + this.paddingLeft + this.transformX;
        immutable float originY = this.layoutFrame.beginY + this.paddingTop + this.transformY;

        foreach (child; this.children) {
            if (child is null) continue;
            child.begin(originX + child.marginLeft, originY + child.marginTop);
            child.layoutChildren();
        }
    }
}

/// Simple text view rendered with SDL3 debug text.
class Label : View {
    public string text;
    public Color textColor;
    public float scale;
    public bool centered;

    public this(
        string text,
        Color textColor = Color(15, 23, 42, 255),
        float scale = 1.25f,
        bool centered = false
    ) {
        this.text = text;
        this.textColor = textColor;
        this.scale = scale;
        this.centered = centered;
        super();
        this.backgroundColor(Color(0, 0, 0, 0));
    }

    override public void eachFrame(SDL_Renderer* renderer) {
        immutable float x = this.beginX + this.transformX;
        immutable float y = this.beginY + this.transformY;
        if (this.centered) {
            drawCenteredText(renderer, this.text, x, y, this.computedWidth, this.computedHeight, this.textColor, this.scale);
        } else {
            drawText(renderer, this.text, x, y, this.textColor, this.scale);
        }
    }
}

/// Interactive rounded button with hover/press feedback.
class Button : View {
    public string label;
    public Color baseColor;
    public Color hoverColor;
    public Color pressColor;
    public Color textColor;
    public float textScale;
    public void delegate() onClick;
    public bool delegate() canInteract;

    private bool hovered = false;
    private bool pressed = false;

    public this(
        string label,
        Color baseColor,
        Color hoverColor,
        Color pressColor,
        Color textColor,
        float textScale = 1.4f,
        void delegate() onClick = null,
        bool delegate() canInteract = null
    ) {
        this.label = label;
        this.baseColor = baseColor;
        this.hoverColor = hoverColor;
        this.pressColor = pressColor;
        this.textColor = textColor;
        this.textScale = textScale;
        this.onClick = onClick;
        this.canInteract = canInteract;
        super();
        this.backgroundColor(baseColor);
    }

    private bool hitTest(float x, float y) const {
        immutable float bx = this.beginX + this.transformX;
        immutable float by = this.beginY + this.transformY;
        return x >= bx && x <= bx + this.computedWidth
            && y >= by && y <= by + this.computedHeight;
    }

    private bool interactionAllowed() const {
        return this.canInteract is null || this.canInteract();
    }

    override public void eachMotionEvent(SDL_Event event) {
        if (!interactionAllowed()) {
            hovered = false;
            pressed = false;
            this.backgroundColor(baseColor).transformY(0);
            return;
        }
        hovered = hitTest(event.motion.x, event.motion.y);
        updateVisual();
    }

    override public void eachEvent(SDL_Event event) {
        if (!interactionAllowed()) {
            hovered = false;
            pressed = false;
            this.backgroundColor(baseColor).transformY(0);
            return;
        }

        if (event.type == SDL_EVENT_MOUSE_BUTTON_DOWN && event.button.button == SDL_BUTTON_LEFT) {
            if (hitTest(event.button.x, event.button.y)) {
                pressed = true;
                updateVisual();
            }
        } else if (event.type == SDL_EVENT_MOUSE_BUTTON_UP && event.button.button == SDL_BUTTON_LEFT) {
            bool wasPressed = pressed;
            pressed = false;
            hovered = hitTest(event.button.x, event.button.y);
            updateVisual();
            if (wasPressed && hovered && onClick !is null) {
                onClick();
            }
        }
    }

    private void updateVisual() {
        if (pressed) {
            this.backgroundColor(pressColor).transformY(1.5f);
        } else if (hovered) {
            this.backgroundColor(hoverColor).transformY(0.0f);
        } else {
            this.backgroundColor(baseColor).transformY(0.0f);
        }
    }

    override public void eachFrame(SDL_Renderer* renderer) {
        immutable float x = this.beginX + this.transformX;
        immutable float y = this.beginY + this.transformY;
        drawCenteredText(renderer, this.label, x, y, this.computedWidth, this.computedHeight, this.textColor, this.textScale);
    }
}

/// React Native-style interactive Bottom Sheet Modal with spring animation,
/// upper-limit rubber-band overstretch, and drag-down to dismiss.
class BottomSheetModal : ZStack {
    private float screenW;
    private float screenH;

    // Snap & physics limits
    private float halfHeight = 360.0f;
    private float maxHeight = 620.0f;
    private float maxOverstretch = 95.0f;
    private float closeThreshold = 200.0f;
    private enum int sheetRadius = 24;

    // Live animation state
    private float currentHeight = 0.0f;
    private float targetHeight = 0.0f;
    private float velocity = 0.0f;
    private bool isOpen = false;
    private bool isClosing = false;

    // Drag gesture state
    private bool isDragging = false;
    private bool dragMoved = false;
    private float dragStartMouseY = 0.0f;
    private float dragStartHeight = 0.0f;
    private float lastMouseY = 0.0f;
    private ulong lastMouseTick = 0;
    private float dragVelocity = 0.0f; // px/sec, positive = upward
    private ulong lastFrameTick = 0;

    // Child view references
    private View backdrop;
    private View sheet;
    private View handlePill;
    private Label statusBadge;
    private char[64] statusBuf;

    public this(float screenW, float screenH) {
        this.screenW = screenW;
        this.screenH = screenH;
        super();
        this.size(screenW, screenH).backgroundColor(Color(0, 0, 0, 0));

        this.backdrop = new View()
            .size(screenW, screenH)
            .backgroundColor(Color(15, 23, 42, 0));

        this.handlePill = new View()
            .size(54, 5)
            .borderRadius(3)
            .backgroundColor(Color(203, 213, 225, 255));

        auto handleRow = new View(this.handlePill)
            .size(screenW, 28)
            .paddingTop(12)
            .paddingLeft((screenW - 54.0f) * 0.5f)
            .backgroundColor(Color(0, 0, 0, 0));

        auto titleLabel = new Label("Bottom Sheet Modal", Color(15, 23, 42, 255), 1.8f, false)
            .size(screenW - 48, 22);

        auto subtitleLabel = new Label("Drag up to expand, pull down to close", Color(100, 116, 139, 255), 1.15f, false)
            .size(screenW - 48, 16)
            .marginTop(6);

        this.statusBadge = new Label("CLOSED", Color(37, 99, 235, 255), 1.1f, false)
            .size(screenW - 48, 16)
            .marginTop(8);

        auto headerBlock = new View(titleLabel, subtitleLabel, this.statusBadge)
            .flexDirection(FLEX_DIRECTION.COLUMN)
            .paddingHorizontal(24)
            .paddingTop(4)
            .paddingBottom(14)
            .backgroundColor(Color(0, 0, 0, 0));

        // Quick snap / close buttons inside the sheet
        auto allowSheetBtn = () => this.isActive() && !this.dragMoved;

        auto halfBtn = new Button(
            "Half (360)",
            Color(241, 245, 249, 255),
            Color(226, 232, 240, 255),
            Color(203, 213, 225, 255),
            Color(30, 41, 59, 255),
            1.15f,
            () { this.snapTo(this.halfHeight); },
            allowSheetBtn
        ).size(134, 38).borderRadius(10);

        auto fullBtn = new Button(
            "Full (620)",
            Color(219, 234, 254, 255),
            Color(191, 219, 254, 255),
            Color(147, 197, 253, 255),
            Color(29, 78, 216, 255),
            1.15f,
            () { this.snapTo(this.maxHeight); },
            allowSheetBtn
        ).size(134, 38).borderRadius(10).marginLeft(12);

        auto closeBtn = new Button(
            "Close",
            Color(254, 226, 226, 255),
            Color(254, 202, 202, 255),
            Color(252, 165, 165, 255),
            Color(185, 28, 28, 255),
            1.15f,
            () { this.close(); },
            allowSheetBtn
        ).size(140, 38).borderRadius(10).marginLeft(12);

        auto controlsRow = new View(halfBtn, fullBtn, closeBtn)
            .flexDirection(FLEX_DIRECTION.ROW)
            .paddingHorizontal(24)
            .paddingBottom(16)
            .backgroundColor(Color(0, 0, 0, 0));

        auto divider = new View()
            .size(screenW - 48, 1)
            .marginLeft(24)
            .marginBottom(14)
            .backgroundColor(Color(226, 232, 240, 255));

        // Sheet body cards (more cards reveal as you pull upward)
        View[] cardViews;
        string[5] cardTitles = [
            "1. Spring Open & Snap Animation",
            "2. Rubber-Band Overstretch Limit",
            "3. Drag Down or Flick to Dismiss",
            "4. Dynamic Dimmed Backdrop",
            "5. Extra Content Revealed on Expand"
        ];
        string[5] cardDescs = [
            "Smooth spring physics like RN Reanimated",
            "Pull past 620px to feel elastic resistance",
            "Release below threshold or swipe downward",
            "Click outside the sheet to close anytime",
            "Stretch all the way up to see every item"
        ];
        Color[5] dotColors = [
            Color(59, 130, 246, 255),
            Color(168, 85, 247, 255),
            Color(239, 68, 68, 255),
            Color(16, 185, 129, 255),
            Color(245, 158, 11, 255)
        ];

        foreach (i; 0 .. 5) {
            auto dot = new View()
                .size(12, 12)
                .borderRadius(6)
                .marginTop(12)
                .backgroundColor(dotColors[i]);

            auto cTitle = new Label(cardTitles[i], Color(15, 23, 42, 255), 1.2f, false)
                .size(screenW - 108, 16);
            auto cDesc = new Label(cardDescs[i], Color(100, 116, 139, 255), 1.05f, false)
                .size(screenW - 108, 14)
                .marginTop(6);

            auto cTextCol = new View(cTitle, cDesc)
                .flexDirection(FLEX_DIRECTION.COLUMN)
                .marginLeft(14)
                .backgroundColor(Color(0, 0, 0, 0));

            auto card = new View(dot, cTextCol)
                .flexDirection(FLEX_DIRECTION.ROW)
                .size(screenW - 48, 66)
                .padding(14, 16)
                .marginBottom(10)
                .borderRadius(14)
                .backgroundColor(Color(248, 250, 252, 255));

            cardViews ~= card;
        }

        auto cardsColumn = new View(cardViews)
            .flexDirection(FLEX_DIRECTION.COLUMN)
            .paddingHorizontal(24)
            .backgroundColor(Color(0, 0, 0, 0));

        this.sheet = new View(handleRow, headerBlock, controlsRow, divider, cardsColumn)
            .flexDirection(FLEX_DIRECTION.COLUMN)
            .size(screenW, 0)
            .borderRadius(sheetRadius)
            .backgroundColor(Color(255, 255, 255, 255));

        this.children = [this.backdrop, this.sheet];
    }

    public bool isActive() const {
        return this.isOpen || this.currentHeight > 0.5f;
    }

    public void open() {
        this.isOpen = true;
        this.isClosing = false;
        this.isDragging = false;
        this.dragMoved = false;
        this.targetHeight = this.halfHeight;
    }

    public void snapTo(float height) {
        this.isOpen = true;
        this.isDragging = false;
        this.dragMoved = false;
        this.targetHeight = clampF(height, 0.0f, this.maxHeight);
        this.isClosing = (this.targetHeight <= 0.0f);
    }

    public void close() {
        this.isClosing = true;
        this.isDragging = false;
        this.dragMoved = false;
        this.targetHeight = 0.0f;
    }

    private float applyRubberBand(float rawHeight) const {
        if (rawHeight <= this.maxHeight) {
            return rawHeight < 0.0f ? 0.0f : rawHeight;
        }
        // Smooth asymptotic resistance past upper limit
        immutable float excess = rawHeight - this.maxHeight;
        immutable float resisted = (excess * this.maxOverstretch)
            / (excess + this.maxOverstretch * 2.1f);
        return this.maxHeight + resisted;
    }

    private bool isInsideSheet(float x, float y) const {
        if (!isActive()) return false;
        immutable float sheetTop = this.screenH - this.currentHeight;
        return x >= 0 && x <= this.screenW && y >= sheetTop && y <= this.screenH;
    }

    override public void eachEvent(SDL_Event event) {
        if (!isActive()) return;

        // ESC key closes the bottom sheet
        if (event.type == SDL_EVENT_KEY_DOWN && event.key.key == SDLK_ESCAPE) {
            this.close();
            return;
        }

        if (event.type == SDL_EVENT_MOUSE_BUTTON_DOWN && event.button.button == SDL_BUTTON_LEFT) {
            immutable float mx = event.button.x;
            immutable float my = event.button.y;

            if (isInsideSheet(mx, my)) {
                this.isDragging = true;
                this.dragMoved = false;
                this.isClosing = false;
                this.dragStartMouseY = my;
                this.dragStartHeight = this.currentHeight;
                this.lastMouseY = my;
                this.lastMouseTick = SDL_GetTicks();
                this.dragVelocity = 0.0f;
                this.velocity = 0.0f;
                SDL_CaptureMouse(true);
            } else {
                // Clicked dimmed backdrop outside the sheet -> animated close
                this.close();
            }
        } else if (event.type == SDL_EVENT_MOUSE_BUTTON_UP && event.button.button == SDL_BUTTON_LEFT) {
            if (this.isDragging) {
                finishDrag();
            }
        }
    }

    override public void eachMotionEvent(SDL_Event event) {
        if (!this.isDragging) return;

        immutable float my = event.motion.y;
        immutable ulong now = SDL_GetTicks();

        if (fabs(my - this.dragStartMouseY) > 4.0f) {
            this.dragMoved = true;
        }

        // Track smoothed drag velocity (positive = dragging upward)
        if (now > this.lastMouseTick) {
            immutable float dt = cast(float)(now - this.lastMouseTick) / 1000.0f;
            if (dt > 0.0005f) {
                immutable float instantVel = (this.lastMouseY - my) / dt;
                this.dragVelocity = this.dragVelocity * 0.65f + instantVel * 0.35f;
            }
        }
        this.lastMouseY = my;
        this.lastMouseTick = now;

        // Apply 1:1 tracking up to limit, then rubber-band overstretch beyond limit
        immutable float rawHeight = this.dragStartHeight + (this.dragStartMouseY - my);
        this.currentHeight = applyRubberBand(rawHeight);
    }

    private void finishDrag() {
        this.isDragging = false;
        SDL_CaptureMouse(false);

        // If user just clicked (e.g. a button inside the sheet) without dragging, don't override snap
        if (!this.dragMoved) {
            return;
        }

        // Decay stale velocity if user paused before releasing
        immutable ulong idleMs = SDL_GetTicks() - this.lastMouseTick;
        if (idleMs > 90) {
            this.dragVelocity = 0.0f;
        }

        // 1. Pulled past upper limit -> spring back cleanly to maxHeight
        if (this.currentHeight > this.maxHeight) {
            this.isClosing = false;
            this.targetHeight = this.maxHeight;
            this.velocity = 0.0f;
            return;
        }

        immutable float midPoint = (this.halfHeight + this.maxHeight) * 0.5f;

        // 2. Fast downward flick -> dismiss immediately
        if (this.dragVelocity < -1300.0f) {
            this.isClosing = true;
            this.targetHeight = 0.0f;
            this.velocity = this.dragVelocity;
            return;
        }

        // 3. Moderate downward flick
        if (this.dragVelocity < -520.0f) {
            if (this.dragStartHeight > midPoint && this.currentHeight > this.halfHeight * 0.78f) {
                this.isClosing = false;
                this.targetHeight = this.halfHeight;
                this.velocity = this.dragVelocity * 0.45f;
            } else {
                this.isClosing = true;
                this.targetHeight = 0.0f;
                this.velocity = this.dragVelocity;
            }
            return;
        }

        // 4. Upward flick -> snap open to full limit
        if (this.dragVelocity > 520.0f) {
            this.isClosing = false;
            this.targetHeight = this.maxHeight;
            this.velocity = this.dragVelocity * 0.4f;
            return;
        }

        // 5. Position-based snap
        if (this.currentHeight < this.closeThreshold) {
            this.isClosing = true;
            this.targetHeight = 0.0f;
            this.velocity = this.dragVelocity * 0.4f;
        } else if (this.currentHeight >= midPoint) {
            this.isClosing = false;
            this.targetHeight = this.maxHeight;
            this.velocity = this.dragVelocity * 0.25f;
        } else {
            this.isClosing = false;
            this.targetHeight = this.halfHeight;
            this.velocity = this.dragVelocity * 0.25f;
        }
    }

    override public void eachFrame(SDL_Renderer* renderer) {
        immutable ulong now = SDL_GetTicks();
        float dt = (this.lastFrameTick == 0)
            ? (1.0f / 120.0f)
            : cast(float)(now - this.lastFrameTick) / 1000.0f;
        this.lastFrameTick = now;
        dt = clampF(dt, 0.0005f, 0.033f);

        if (!this.isDragging) {
            this.dragMoved = false;
        }

        if (!this.isDragging && (this.isOpen || this.currentHeight > 0.0f)) {
            // Reanimated-style damped spring physics
            immutable bool overstretched = (this.currentHeight > this.maxHeight);
            immutable float stiffness = this.isClosing ? 310.0f : (overstretched ? 360.0f : 260.0f);
            immutable float damping   = this.isClosing ? 36.0f  : (overstretched ? 28.0f  : 24.5f);

            enum int substeps = 2;
            immutable float h = dt / substeps;
            foreach (_; 0 .. substeps) {
                immutable float displacement = this.targetHeight - this.currentHeight;
                immutable float accel = stiffness * displacement - damping * this.velocity;
                this.velocity += accel * h;
                this.currentHeight += this.velocity * h;
            }

            if (this.currentHeight < 0.0f) {
                this.currentHeight = 0.0f;
                this.velocity = 0.0f;
            }

            if (fabs(this.targetHeight - this.currentHeight) < 0.35f && fabs(this.velocity) < 3.0f) {
                this.currentHeight = this.targetHeight;
                this.velocity = 0.0f;
                if (this.targetHeight <= 0.0f) {
                    this.isOpen = false;
                    this.isClosing = false;
                }
            }
        }

        // Update dimmed backdrop opacity based on open progress
        immutable float progress = clampF(this.currentHeight / this.halfHeight, 0.0f, 1.0f);
        immutable ubyte backdropAlpha = cast(ubyte)(progress * 145.0f);
        this.backdrop.backgroundColor(Color(15, 23, 42, backdropAlpha));

        // Update drag handle feedback & status text
        immutable bool isOverstretched = this.currentHeight > this.maxHeight + 1.0f;
        if (isOverstretched) {
            this.handlePill.backgroundColor(Color(59, 130, 246, 255));
            auto s = sformat(statusBuf[], "OVERSTRETCH (+%dpx) - Release to bounce back",
                cast(int)(this.currentHeight - this.maxHeight));
            this.statusBadge.text = cast(string) s;
            this.statusBadge.textColor = Color(147, 51, 234, 255);
        } else if (this.isDragging) {
            this.handlePill.backgroundColor(Color(100, 116, 139, 255));
            if (this.currentHeight < this.closeThreshold) {
                auto s = sformat(statusBuf[], "RELEASE TO CLOSE (%dpx)", cast(int) this.currentHeight);
                this.statusBadge.text = cast(string) s;
                this.statusBadge.textColor = Color(220, 38, 38, 255);
            } else {
                auto s = sformat(statusBuf[], "DRAGGING (%dpx / %dpx)", cast(int) this.currentHeight, cast(int) this.maxHeight);
                this.statusBadge.text = cast(string) s;
                this.statusBadge.textColor = Color(37, 99, 235, 255);
            }
        } else {
            this.handlePill.backgroundColor(Color(203, 213, 225, 255));
            auto s = sformat(statusBuf[], "HEIGHT: %dpx  |  LIMIT: %dpx", cast(int) this.currentHeight, cast(int) this.maxHeight);
            this.statusBadge.text = cast(string) s;
            this.statusBadge.textColor = Color(37, 99, 235, 255);
        }

        // Sync sheet position & height (bottom extends by sheetRadius to keep bottom flush)
        if (this.currentHeight <= 0.1f && !this.isOpen) {
            this.sheet.height(0);
            this.sheet.begin(0, this.screenH + 10.0f);
            this.sheet.calculateLayout();
        } else {
            immutable float sheetTopY = this.screenH - this.currentHeight;
            this.sheet.height(this.currentHeight + sheetRadius + 4.0f);
            this.sheet.begin(0, sheetTopY);
            this.sheet.calculateLayout();
        }
    }
}

class AppScreen : View {
    private enum float WIN_W = 480.0f;
    version (Android) {
        private enum float WIN_H = 1040.0f;
    } else {
        private enum float WIN_H = 800.0f;
    }

    override public View content() {
        auto modal = new BottomSheetModal(WIN_W, WIN_H);

        auto appTitle = new Label("BraceUI", Color(15, 23, 42, 255), 2.5f, true)
            .size(WIN_W - 64, 30);

        auto appSubtitle = new Label("React Native Bottom Sheet Demo", Color(100, 116, 139, 255), 1.3f, true)
            .size(WIN_W - 64, 20)
            .marginTop(10);

        auto hintCardLine1 = new Label("- Click the button to open with spring", Color(51, 65, 85, 255), 1.15f, false)
            .size(WIN_W - 104, 16);
        auto hintCardLine2 = new Label("- Drag up to stretch past the limit", Color(51, 65, 85, 255), 1.15f, false)
            .size(WIN_W - 104, 16)
            .marginTop(10);
        auto hintCardLine3 = new Label("- Pull down with mouse to dismiss", Color(51, 65, 85, 255), 1.15f, false)
            .size(WIN_W - 104, 16)
            .marginTop(10);

        auto hintCard = new View(hintCardLine1, hintCardLine2, hintCardLine3)
            .flexDirection(FLEX_DIRECTION.COLUMN)
            .size(WIN_W - 64, 108)
            .padding(20)
            .marginTop(36)
            .borderRadius(16)
            .backgroundColor(Color(255, 255, 255, 255));

        auto openButton = new Button(
            "Open Bottom Sheet",
            Color(37, 99, 235, 255),
            Color(29, 78, 216, 255),
            Color(30, 64, 175, 255),
            Color(255, 255, 255, 255),
            1.5f,
            () { modal.open(); },
            () => !modal.isActive()
        )
            .size(WIN_W - 64, 56)
            .marginTop(28)
            .borderRadius(14);

        auto mainPage = new View(appTitle, appSubtitle, hintCard, openButton)
            .flexDirection(FLEX_DIRECTION.COLUMN)
            .size(WIN_W, WIN_H)
            .paddingTop(180)
            .paddingHorizontal(32)
            .backgroundColor(Color(241, 245, 249, 255));

        return new ZStack(mainPage, modal)
            .size(WIN_W, WIN_H)
            .backgroundColor(Color(241, 245, 249, 255));
    }
}

void runBraceApp() {
    version (Android) {
        enum int appH = 1040;
    } else {
        enum int appH = 800;
    }
    new BraceApplication(new AppScreen())
        .title("BraceUI - Bottom Sheet Modal")
        .size(480, appH)
        .runApplication();
}

version (Android) {
    import core.runtime : rt_init, rt_term;

    export extern(C) int SDL_main(int argc, char** argv) {
        rt_init();
        scope(exit) rt_term();
        runBraceApp();
        return 0;
    }
} else {
    void main() {
        runBraceApp();
    }
}
