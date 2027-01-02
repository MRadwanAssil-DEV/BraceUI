module silicon_ui.components.layout.zstack;

import silicon_ui.views.group_view;
import silicon_ui.views.view;
import silicon_ui.style.style;

public class ZStack : GroupView {
    public this(View[] children...) {
        super(children, AXIS.STACK);
    }
}
