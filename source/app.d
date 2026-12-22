import BraceUI;

void main() {
    auto boxOne = new LeafView();
    boxOne.style = Style(
        frame: Frame(width: 150, height: 150),
        backgroundColor: Color(red: 58, green: 123, blue: 213),
    );

    auto boxTwo = new LeafView();
    boxTwo.style = Style(
        frame: Frame(width: 150, height: 150),
        backgroundColor: Color(red: 214, green: 123, blue: 62),
    );

    auto container = new GroupView(boxOne, boxTwo);
    container.style = Style(
        flexDirection: FLEX_DIRECTION.COLUMN,
        padding: Spacing(all: 16),
        margin: Spacing(all: 100),
        gap: 16,
        backgroundColor: Color(red: 36, green: 43, blue: 56),
        cornerRadius: CornerRadius(all: 240.0f + container.style.padding.all),
    );

    auto app = new BraceApplication(container);
    app.setWindowProperties(WindowProperties(
        title: "BraceUI",
        width: 400,
        height: 300
    ));
    app.runApplication();
}