import glintui;

import std.math : abs;

@EntryPoint
class MyCoolApplication: GlintApplication {
    override View content() {
        return new ContentView();
    }
}

class ContentView: WrapperView {
    override View content() {
        this.stretch.centerBoth;
        return new LeafView()
            .size(300, 300)
            .backgroundColor(Color.redColor)
            .cornerRadius(24);
    }
}