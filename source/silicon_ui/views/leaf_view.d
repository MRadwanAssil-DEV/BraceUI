module silicon_ui.views.leaf_view;

import std.math : PI, abs, cos, floor, isFinite, isNaN, pow, round, sin, exp, sqrt;
import std.algorithm.comparison : max, min, clamp;

import silicon_ui.views.view;

import silicon_ui.style.style;

import silicon_ui.sdl.sdl3_c;

public class LeafView : View {
    public override Frame calculateContentFrame(float beginX, float beginY, BoxConstraints boxConstraints) {
        return Frame(beginX, beginY, 0.0f, 0.0f);
    }

    public override void runEachAnimationForEachChild(ulong ticks) {
        if (this.animations.length == 0) return;

        for (size_t i = 0; i < this.animations.length; ) {
            auto anim = &this.animations[i];
            anim.getValue(ticks);

            if (anim.isFinished) {
                this.animations = this.animations[0 .. i] ~ this.animations[i + 1 .. $];
            } else {
                i++;
            }
        }
    }
}
