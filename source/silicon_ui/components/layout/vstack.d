module silicon_ui.components.layout.vstack;

import silicon_ui.views.group_view;
import silicon_ui.views.view;
import silicon_ui.style.style;

public class VStack : GroupView {
    public this(View[] children...) {
        super(children, AXIS.VERTICAL);
    }
}
