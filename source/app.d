module app;

import braceui.window.brace_application;
import braceui.style.style;
import braceui.view.views.group_view;
import braceui.view.views.wrapper_view;
import braceui.view.view;
import braceui.view.views.leaf_view;
import braceui.base_components.label;

class ContentView : WrapperView {
    public override View content() {
        return new WrapperView(
            new Label(
                text: "!",
                scale: 10.0f,
                textColor: Color.white
            )
            .size(200, 200)
        )
        .margin(120.0f)
        .cornerRadius(80.0f)
        .backgroundColor(color: Color.warning)
        .size(200, 200);
    }
}

void main() {
    new BraceApplication(new ContentView())
        .backgroundColor(Color.surfaceLight)
        .runApplication();
}