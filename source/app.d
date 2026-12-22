module app;

import braceui.window.brace_application;
import braceui.style.style;
import braceui.view.views.group_view;
import braceui.view.views.wrapper_view;
import braceui.view.view;
import braceui.view.views.leaf_view;
import braceui.base_components.label;

struct LetterBadgeSpec {
    string ch;
    Color bgColor;
    float radius;
    CORNER_RADIUS_TYPE radiusType;
}

class ContentView : WrapperView {
    private static immutable LetterBadgeSpec[] specs = [
        LetterBadgeSpec("B", Color.warning,   40.0f, CORNER_RADIUS_TYPE.SQUIRCLE),
        LetterBadgeSpec("r", Color.primary,   16.0f, CORNER_RADIUS_TYPE.ROUND),
        LetterBadgeSpec("a", Color.success,   50.0f, CORNER_RADIUS_TYPE.CIRCLE),
        LetterBadgeSpec("c", Color.accent,    30.0f,  CORNER_RADIUS_TYPE.CUT),
        LetterBadgeSpec("e", Color.danger,    28.0f, CORNER_RADIUS_TYPE.SQUIRCLE),
        LetterBadgeSpec("U", Color.info,      20.0f, CORNER_RADIUS_TYPE.ROUND),
        LetterBadgeSpec("I", Color.purple,    50.0f, CORNER_RADIUS_TYPE.CIRCLE),
    ];

    protected View[] buildLetters() {
        View[] items;
        items.reserve(specs.length);

        foreach (spec; specs) {
            auto label = new Label(
                text: spec.ch,
                scale: 5.0f,
                textColor: Color.white
            ).size(100, 100);

            auto badge = new GroupView(label)
                .cornerRadius(spec.radius)
                .cornerRadius(spec.radiusType)
                .backgroundColor(color: spec.bgColor)
                .size(100, 100);

            items ~= badge;
        }

        return items;
    }

    public override View content() {
        auto row = new GroupView(buildLetters())
            .flexDirection(FLEX_DIRECTION.ROW)
            .gap(16.0f)
            .margin(40.0f);

        return row;
    }
}

void main() {
    new BraceApplication(new ContentView())
        .backgroundColor(Color.surfaceLight)
        .runApplication();
}