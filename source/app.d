import BraceUI;
import std.algorithm.iteration;

void main() {
    auto braceApplication = new BraceApplication(
        new Group()
    );
    
    braceApplication.setWindowProperties(windowProperties("BraceUI", 600, 800));
    braceApplication.runApplication();
}