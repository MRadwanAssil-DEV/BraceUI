module braceui.view.views.leaf_view;

import braceui.view.view;
import braceui.style.style;

public class LeafView : View {
    public override Frame calculateContentFrame(BoxConstraints boxConstraints, float beginX, float beginY) {
        this.style.frame.beginX = beginX;
        this.style.frame.beginY = beginY;
        return Frame();
    }
}