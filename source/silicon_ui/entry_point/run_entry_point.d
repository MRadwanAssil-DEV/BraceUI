module silicon_ui.entry_point.run_entry_point;

import silicon_ui.entry_point.find_main_activity;

void runEntryPoint(alias Mod)() {
    alias Activity = FindMainActivity!Mod;
    new Activity().runApplication();
}
