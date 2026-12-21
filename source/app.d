import BraceUI;

void main() {
    auto braceApplication = new BraceApplication();
    braceApplication.setWindowProperties(WindowProperties(
        title: "BraceUI",
        width: 600,
        height: 800,
    ));
    braceApplication.runApplication();
}