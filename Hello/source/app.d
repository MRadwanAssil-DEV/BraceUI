module app;

import glintui;

@EntryPoint
class BasicText : GlintApplication {
    override View content() {
        return new Label("Welcome, GlintUI")
            .textAlign(TEXT_ALIGN.CENTER)
            .stretch();
    }
}
