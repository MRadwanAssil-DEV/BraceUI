import braceui;
import std.stdio : writeln;

bool isPointInside(const View view, float x, float y) {
    return x >= view.beginX && x <= view.endX
        && y >= view.beginY && y <= view.endY;
}

Color brighten(Color c, int delta) {
    static ubyte clampByte(int v) {
        if (v < 0) return 0;
        if (v > 255) return 255;
        return cast(ubyte) v;
    }

    return Color(
        clampByte(c.red + delta),
        clampByte(c.green + delta),
        clampByte(c.blue + delta),
        c.alpha
    );
}

class InteractiveBox : View {
    protected float boxWidth;
    protected float boxHeight;
    protected Color baseColor;
    protected Color selectedColor;
    protected bool hovered = false;
    protected bool pressed = false;
    protected bool selected = false;
    protected void delegate() onClick;
    protected View boxView;

    public this(
        float width,
        float height,
        Color color,
        void delegate() onClick = null,
        Color selectedColor = Color(99, 102, 241, 255)
    ) {
        this.boxWidth = width;
        this.boxHeight = height;
        this.baseColor = color;
        this.selectedColor = selectedColor;
        this.onClick = onClick;
        this.backgroundColor(Color(15, 23, 42, 255));
        super();
    }

    public @property Color color() const {
        return this.baseColor;
    }

    public InteractiveBox setColor(Color color) {
        this.baseColor = color;
        this.refreshVisual();
        return this;
    }

    public InteractiveBox setSelected(bool value) {
        this.selected = value;
        this.refreshVisual();
        return this;
    }

    public InteractiveBox toggleSelected() {
        return this.setSelected(!this.selected);
    }

    protected void refreshVisual() {
        if (this.boxView is null) return;

        Color activeBase = this.selected ? this.selectedColor : this.baseColor;

        if (this.pressed) {
            this.boxView
                .backgroundColor(brighten(activeBase, -25))
                .transform(0, 0);
        } else if (this.hovered) {
            this.boxView
                .backgroundColor(brighten(activeBase, 30))
                .transform(0, -2);
        } else {
            this.boxView
                .backgroundColor(activeBase)
                .transform(0, 0);
        }
    }

    override View content() {
        return new View()
            .size(this.boxWidth, this.boxHeight)
            .backgroundColor(this.baseColor)
            .setReference(this.boxView)
            .eachEvent!View((event, view) {
                switch (event.type) {
                    case SDL_EVENT_MOUSE_MOTION:
                        bool nowHovered = isPointInside(view, event.motion.x, event.motion.y);
                        if (nowHovered != this.hovered) {
                            this.hovered = nowHovered;
                            if (!this.hovered) {
                                this.pressed = false;
                            }
                            this.refreshVisual();
                        }
                        break;

                    case SDL_EVENT_MOUSE_BUTTON_DOWN:
                        if (event.button.button == SDL_BUTTON_LEFT
                            && isPointInside(view, event.button.x, event.button.y)) {
                            this.pressed = true;
                            this.refreshVisual();
                        }
                        break;

                    case SDL_EVENT_MOUSE_BUTTON_UP:
                        if (event.button.button == SDL_BUTTON_LEFT && this.pressed) {
                            bool clickedInside = isPointInside(view, event.button.x, event.button.y);
                            this.pressed = false;
                            this.hovered = clickedInside;
                            this.refreshVisual();
                            if (clickedInside && this.onClick !is null) {
                                this.onClick();
                            }
                        }
                        break;

                    default:
                        break;
                }
            });
    }
}

class ContentView : View {
    protected View logoBadge;
    protected InteractiveBox mainCard;
    protected InteractiveBox cardLeft;
    protected InteractiveBox cardRight;
    protected InteractiveBox[] sidebarItems;
    protected size_t paletteIndex = 0;

    protected static immutable Color bgRoot = Color(15, 23, 42, 255);
    protected static immutable Color bgPanel = Color(30, 41, 59, 255);
    protected static immutable Color[] tabColors = [
        Color(51, 65, 85, 255),
        Color(30, 64, 175, 255),
        Color(6, 95, 70, 255),
        Color(134, 25, 143, 255),
    ];

    protected void selectTab(size_t index) {
        foreach (i, item; this.sidebarItems) {
            item.setSelected(i == index);
        }
        this.paletteIndex = index;
        if (this.mainCard !is null) {
            this.mainCard.setColor(tabColors[index]);
        }
        writeln("Selected sidebar tab: ", index + 1);
    }

    protected void swapCards() {
        auto leftColor = this.cardLeft.color;
        this.cardLeft.setColor(this.cardRight.color);
        this.cardRight.setColor(leftColor);
        writeln("Swapped card colors");
    }

    protected void cycleMainCard() {
        this.selectTab((this.paletteIndex + 1) % tabColors.length);
    }

    protected void resetDemo() {
        this.cardLeft.setColor(Color(16, 185, 129, 255)).setSelected(false);
        this.cardRight.setColor(Color(236, 72, 153, 255)).setSelected(false);
        this.logoBadge.backgroundColor(Color(245, 158, 11, 255));
        this.selectTab(0);
        writeln("Demo reset");
    }

    override View content() {
        auto sidebar0 = new InteractiveBox(126, 44, Color(71, 85, 105, 255), () => this.selectTab(0))
            .setSelected(true)
            .marginBottom(10);
        auto sidebar1 = new InteractiveBox(126, 44, Color(71, 85, 105, 255), () => this.selectTab(1))
            .marginBottom(10);
        auto sidebar2 = new InteractiveBox(126, 44, Color(71, 85, 105, 255), () => this.selectTab(2))
            .marginBottom(10);
        auto sidebar3 = new InteractiveBox(126, 44, Color(71, 85, 105, 255), () => this.selectTab(3));

        this.sidebarItems = [sidebar0, sidebar1, sidebar2, sidebar3];

        this.cardLeft = new InteractiveBox(
            173, 180,
            Color(16, 185, 129, 255),
            () {
                this.cardLeft.toggleSelected();
                writeln("Left card clicked");
            },
            Color(14, 165, 233, 255)
        ).marginRight(16);

        this.cardRight = new InteractiveBox(
            173, 180,
            Color(236, 72, 153, 255),
            () {
                this.cardRight.toggleSelected();
                writeln("Right card clicked");
            },
            Color(168, 85, 247, 255)
        );

        this.mainCard = new InteractiveBox(
            362, 252,
            tabColors[0],
            () => this.cycleMainCard()
        );

        return new View(
            // Header (ROW)
            new View(
                new View()
                    .size(40, 40)
                    .marginRight(16)
                    .backgroundColor(Color(245, 158, 11, 255))
                    .setReference(this.logoBadge),
                new InteractiveBox(90, 40, Color(59, 130, 246, 255), () => this.swapCards())
                    .marginRight(10),
                new InteractiveBox(90, 40, Color(59, 130, 246, 255), () => this.cycleMainCard())
                    .marginRight(10),
                new InteractiveBox(90, 40, Color(59, 130, 246, 255), () => this.resetDemo())
            )
            .size(560, 60)
            .flexDirection(FLEX_DIRECTION.ROW)
            .padding(10, 16)
            .marginBottom(16)
            .backgroundColor(bgPanel),

            // Body (ROW: Sidebar + Content)
            new View(
                // Sidebar (COLUMN)
                new View(sidebar0, sidebar1, sidebar2, sidebar3)
                    .size(150, 480)
                    .flexDirection(FLEX_DIRECTION.COLUMN)
                    .paddingAll(12)
                    .marginRight(16)
                    .backgroundColor(bgPanel),

                // Content (COLUMN: Top Cards + Main Card)
                new View(
                    new View(this.cardLeft, this.cardRight)
                        .flexDirection(FLEX_DIRECTION.ROW)
                        .marginBottom(16)
                        .backgroundColor(bgPanel),
                    this.mainCard
                )
                .size(394, 480)
                .flexDirection(FLEX_DIRECTION.COLUMN)
                .paddingAll(16)
                .backgroundColor(bgPanel)
            )
            .flexDirection(FLEX_DIRECTION.ROW)
            .marginBottom(16)
            .backgroundColor(bgRoot),

            // Footer (ROW: Status Pills)
            new View(
                new InteractiveBox(110, 36, Color(34, 197, 94, 255), () {
                    this.logoBadge.backgroundColor(Color(34, 197, 94, 255));
                    writeln("Status: Green");
                }).marginRight(12),
                new InteractiveBox(110, 36, Color(234, 179, 8, 255), () {
                    this.logoBadge.backgroundColor(Color(234, 179, 8, 255));
                    writeln("Status: Yellow");
                }).marginRight(12),
                new InteractiveBox(110, 36, Color(239, 68, 68, 255), () {
                    this.logoBadge.backgroundColor(Color(239, 68, 68, 255));
                    writeln("Status: Red");
                })
            )
            .size(560, 60)
            .flexDirection(FLEX_DIRECTION.ROW)
            .paddingVertical(12)
            .paddingHorizontal(16)
            .backgroundColor(bgPanel)
        )
        .flexDirection(FLEX_DIRECTION.COLUMN)
        .backgroundColor(bgRoot);
    }
}

void main() {
    new BraceApplication(
        new ContentView()
    )
    .title("BraceUI Interactive Demo")
    .size(width: 600, height: 700)
    .flexDirection(FLEX_DIRECTION.COLUMN)
    .paddingAll(20)
    .backgroundColor(Color(15, 23, 42, 255))
    .runApplication();
}
