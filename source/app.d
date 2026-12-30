import braceui;

import std.conv : to;
import std.range : front;

View topAppBar(string title) {
    return new WrapperView(
        new Label(title, 1.7f, Color.textPrimaryLight)
    )
    .horizontal
    .mainAlignment(MAIN_ALIGNMENT.SPACE_BETWEEN)
    .crossAlignment(CROSS_ALIGNMENT.CENTER)
    .backgroundColor(Color.cardLight)
    .height(64)
    .shadow(Shadow(Color.black.withAlpha(8), 0, -2, 40))
    .horizontalStretch(true);
}

class TrackedBox : WrapperView {
    Frame trackedFrame;

    this(View child) {
        super(child);
    }

    public override Frame calculateOwnFrame(float x, float y, BoxConstraints constraints) {
        trackedFrame = super.calculateOwnFrame(x, y, constraints);
        return trackedFrame;
    }
}

class MenuItem : GestureDetector {
    protected string label;
    protected Color iconColor;
    protected TrackedBox iconBox;

    this(string label, Color iconColor) {
        this.label = label;
        this.iconColor = iconColor;
        super();
    }

    override void onPressIn(PointerEvent event) {
        float transformValue;

        this.createAnimation(Animation(this.boxStyle.transform.transformX, -12, 40.0, (float value) {
            transformValue = value;
        }));
        this.createAnimation(Animation(this.boxStyle.transform.scaleX, 0.9, 40.0, (float value) {
            this.transform(Transform(transformX: transformValue, scaleX: value, scaleY: value));
        }));
    }

    override void onTap(PointerEvent event) {
        float originX = event.x;
        float originY = event.y;

        if (this.iconBox !is null) {
            auto boxFrame = this.iconBox.boxStyle.frame;
            if (boxFrame.width > 0.0f && boxFrame.height > 0.0f) {
                originX = boxFrame.beginX + boxFrame.width * 0.5f;
                originY = boxFrame.beginY + boxFrame.height * 0.5f;
            } else {
                auto frame = this.iconBox.trackedFrame;
                if (frame.width > 0.0f && frame.height > 0.0f) {
                    originX = frame.beginX + frame.width * 0.5f;
                    originY = frame.beginY + frame.height * 0.5f;
                }
            }
        }

        MenuItemPageManager.open(this.label, this.iconColor, originX, originY);
    }

    override void onHoverIn(PointerEvent event) {
        float transformValue;

        this.createAnimation(Animation(this.boxStyle.transform.transformX, 12, 40.0, (float value) {
            transformValue = value;
        }));
        this.createAnimation(Animation(1, 1.1, 40.0, (float value) {
            this.transform(Transform(transformX: transformValue, scaleX: value, scaleY: value));
        }));
    }

    override void onHoverOut(PointerEvent event) {
        float transformValue;

        this.createAnimation(Animation(10, 0, 200.0, (float value) {
            transformValue = value;
        }));
        this.createAnimation(Animation(1.1, 1, 200.0, (float value) {
            this.transform(Transform(transformX: transformValue, scaleX: value, scaleY: value));
        }));
    }

    override View content() {
        this
            .backgroundColor(Color.cardLight)
            .horizontalStretch(true)
            .height(48)
            .paddingLeft(16)
            .mainAlignment(MAIN_ALIGNMENT.CENTER)
            .shadow(Shadow(Color.black.withAlpha(8), 0, -2, 40));

        this.iconBox = new TrackedBox(
            new Label(this.label.front.to!string, 1.4f)
                .transform(Transform(transformX: 2, transformY: 1))
        );
        this.iconBox
            .centerBoth
            .size(28, 28)
            .backgroundColor(this.iconColor)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 12));

        return new GroupView(
            this.iconBox,
            new Label(this.label, 1.2f, Color.textPrimaryLight),
        )
        .horizontal
        .horizontalGap(8)
        .crossAlignment(CROSS_ALIGNMENT.CENTER)
        .mainAlignment(MAIN_ALIGNMENT.CENTER);
    }
}

class HeroLaunchSurface : WrapperView {
    protected string title;
    protected Color iconColor;
    protected WrapperView badge;

    private float startX;
    private float startY;
    private float endX;
    private float endY;
    private float startW = 28.0f;
    private float startH = 28.0f;
    private float endW = 640.0f;
    private float endH = 540.0f;

    this(string title, Color iconColor) {
        this.title = title;
        this.iconColor = iconColor;
        super();
    }

    private void syncLayout() {
        this.updateState();
    }

    void playAppOpen(float originX, float originY, Frame targetHost, void delegate() onDone) {
        this.endW = targetHost.width > 0.0f ? targetHost.width : 640.0f;
        this.endH = targetHost.height > 0.0f ? targetHost.height : 540.0f;
        this.endX = targetHost.beginX;
        this.endY = targetHost.beginY;

        this.startX = originX - this.startW * 0.5f;
        this.startY = originY - this.startH * 0.5f;

        this
            .left(this.startX)
            .top(this.startY)
            .size(this.startW, this.startH)
            .backgroundColor(this.iconColor)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 12));

        if (this.badge !is null) {
            this.badge.transform(Transform(scaleX: 0.65f, scaleY: 0.65f));
        }
        this.syncLayout();

        this.createAnimation(
            Animation(0.0, 1.0, 420.0, (float t) {
                float curX = this.startX + (this.endX - this.startX) * t;
                float curY = this.startY + (this.endY - this.startY) * t;
                this.left(curX).top(curY);
                this.syncLayout();
            }, toDelegate(&easeOutCubic))
                .start()
        );

        this.createAnimation(
            Animation(0.0, 1.0, 600.0, (float t) {
                float curW = this.startW + (this.endW - this.startW) * t;
                float curH = this.startH + (this.endH - this.startH) * t;
                float radius = (12.0f * (1.0f - t)) + (16.0f * t * (1.0f - t));
                Color bg = Color.lerp(this.iconColor, Color.cardLight, t).withAlpha(255);

                this
                    .size(curW, curH)
                    .backgroundColor(bg)
                    .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, radius));

                float badgeScale = 0.65f + 0.35f * t;
                if (this.badge !is null) {
                    this.badge.transform(Transform(scaleX: badgeScale, scaleY: badgeScale));
                }
                this.syncLayout();
            }, toDelegate(&easeInCubic))
                .whenFinished(onDone)
                .start()
        );
    }

    override View content() {
        this
            .backgroundColor(this.iconColor)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 12));

        this.badge = new WrapperView(
            new Label(this.title.front.to!string, 2.0f, Color.white)
        );
        this.badge
            .centerBoth
            .size(48, 48)
            .backgroundColor(this.iconColor)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 14));

        return new GroupView(
            this.badge,
            new Label(this.title, 2.0f, Color.textPrimaryLight)
        )
        .horizontal
        .horizontalGap(12)
        .crossAlignment(CROSS_ALIGNMENT.CENTER)
        .padding(Spacing(24));
    }
}

class HeroOverlayManager : GroupView {
    static HeroOverlayManager current;
    private HeroLaunchSurface activeSurface;

    this() {
        super();
        current = this;
    }

    static void launch(string title, Color iconColor, float originX, float originY, Frame targetHost) {
        if (current !is null) {
            current.launchSurface(title, iconColor, originX, originY, targetHost);
        }
    }

    void launchSurface(string title, Color iconColor, float originX, float originY, Frame targetHost) {
        if (this.activeSurface !is null) {
            this.removeChild(this.activeSurface);
            this.activeSurface = null;
        }

        auto surface = new HeroLaunchSurface(title, iconColor);
        this.activeSurface = surface;
        this.addChild(surface);
        this.updateState();

        surface.playAppOpen(originX, originY, targetHost, () {
            if (this.activeSurface is surface) {
                this.removeChild(surface);
                this.activeSurface = null;
                this.updateState();
            }
        });
    }

    override View[] content() {
        this.stretch();
        return [];
    }
}

class MenuItemPage : WrapperView {
    protected string title;
    protected Color iconColor;
    protected float originX;
    protected float originY;
    protected WrapperView badge;

    this(string title, Color iconColor, float originX, float originY) {
        this.title = title;
        this.iconColor = iconColor;
        this.originX = originX;
        this.originY = originY;
        super();
    }

    string pageTitle() const {
        return this.title;
    }

    public override Frame calculateOwnFrame(float x, float y, BoxConstraints constraints) {
        auto host = MenuItemPageManager.current.hostFrame;
        return super.calculateOwnFrame(host.beginX, host.beginY, constraints);
    }

    override View content() {
        this
            .backgroundColor(Color.cardLight)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 12));

        this.badge = new WrapperView(
            new Label(this.title.front.to!string, 2.0f, Color.white)
        );
        this.badge
            .centerBoth
            .size(48, 48)
            .backgroundColor(this.iconColor)
            .cornerRadius(CornerRadius.uniform(CORNER_RADIUS_TYPE.SQUIRCLE, 14));

        return new GroupView(
            this.badge,
            new Label(this.title, 2.0f, Color.textPrimaryLight)
        )
        .horizontal
        .horizontalGap(12)
        .crossAlignment(CROSS_ALIGNMENT.CENTER)
        .padding(Spacing(24));
    }
}

class MenuItemPageManager : GroupView {
    static MenuItemPageManager current;
    Frame hostFrame;
    private MenuItemPage activePage;

    this() {
        super();
        current = this;
    }

    public override Frame calculateOwnFrame(float x, float y, BoxConstraints constraints) {
        hostFrame = super.calculateOwnFrame(x, y, constraints);
        return hostFrame;
    }

    static void open(string title, Color iconColor, float originX, float originY) {
        if (current !is null) {
            current.openPage(title, iconColor, originX, originY);
        }
    }

    void openPage(string title, Color iconColor, float originX, float originY) {
        if (this.activePage !is null && this.activePage.pageTitle() == title) {
            return;
        }

        if (this.activePage !is null) {
            this.removeChild(this.activePage);
        }

        float targetW = this.hostFrame.width > 0.0f ? this.hostFrame.width : 640.0f;
        float targetH = this.hostFrame.height > 0.0f ? this.hostFrame.height : 540.0f;

        this.activePage = new MenuItemPage(title, iconColor, originX, originY);
        this.activePage.size(targetW, targetH);
        this.addChild(this.activePage);
        this.updateState();

        Frame targetHost = this.hostFrame;
        if (targetHost.width <= 0.0f || targetHost.height <= 0.0f) {
            targetHost = Frame(240.0f, 0.0f, targetW, targetH);
        }

        HeroOverlayManager.launch(title, iconColor, originX, originY, targetHost);
    }

    override View[] content() {
        this.stretch();
        return [];
    }
}

class MenuList : GroupView {
    protected float menuListWidth = 240;

    override View[] content() {
        this
            .verticalStretch(true)
            .width(this.menuListWidth)
            .backgroundColor(Color.cardLight)
            .shadow(Shadow(Color.black.withAlpha(8), 2, 0, 40))
            .reverse(true);
        return [
            new MenuItem("Inbox", Color.primary),
            new MenuItem("Starred", Color.yellow),
            new MenuItem("Snoozed", Color.indigo),
            new MenuItem("Sent", Color.teal),
            new MenuItem("Drafts", Color.orange),
            new MenuItem("Archive", Color.slate),
            new MenuItem("Spam", Color.rose),
            new MenuItem("Trash", Color.danger),
            new MenuItem("Settings", Color.purple),
        ];
    }
}

class ContentView : GroupView {
    override View[] content() {
        this.stretch.backgroundColor(Color.surfaceLight).reverse(true);
        return [
            new GroupView(
                new MenuList(),
                new MenuItemPageManager()
            )
            .horizontal
            .stretch(),
            topAppBar("BraceUI"),
        ];
    }
}

@entryPoint
class MyCoolApplcation : BraceApplication {
    override View content() {
        return new ContentView();
    }

    override View[] overlays() {
        return [
            new HeroOverlayManager()
        ];
    }
}