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
            .cornerRadius(24)
            .createAnimation(
                (LeafView leafiew) => Animation(
                    0, 180, 1000, (value) {
                        immutable float dist = abs(value - 90.0f);
                        immutable float radius = 90.0f - dist;
                        leafiew.rotate(value).cornerRadius(radius).updateState();
                    }
                ).reverseInfinity()
            );
    }
}