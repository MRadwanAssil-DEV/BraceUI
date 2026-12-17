import brace_application;
import style;

void main() {
    auto braceApplication = new BraceApplication();

    braceApplication.size(width: 600, height: 800);
    braceApplication.backgroundColor(Color(200, 100, 100, 255));
    braceApplication.runApplication();
}
