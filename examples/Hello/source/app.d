import silicon_ui;

@EntryPoint
class MainApplicatio11n : SiliconApplication {
    override View content() {
        return new Text("Hello, SiliconUI").stretch.textAlign(TEXT_ALIGN.CENTER);
    }
}