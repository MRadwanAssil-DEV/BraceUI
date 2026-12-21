module braceui.view.views.wrapper_view;

import braceui.view.view;
import braceui.style.style;

public class WrapperView : View {
    protected View child;

    public override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        this.style.frame.beginX = beginX;
        this.style.frame.beginY = beginY;
        if (this.child is null) return Frame(0.0f, 0.0f, 0.0f, 0.0f);
        return this.child.calculateOwnFrame(boxConstraints);
    }
}
