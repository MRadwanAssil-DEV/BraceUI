module silicon_ui.components.layout.hstack;

import silicon_ui.views.group_view;
import silicon_ui.views.view;
import silicon_ui.style.style;

public class HStack : GroupView {
    public this(View[] children...) {
        super(children, AXIS.HORIZONTAL);
    }
}
