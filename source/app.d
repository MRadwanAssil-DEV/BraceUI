import braceui;

class MyLittleBox : View {
    protected /* my child */ View myLittleTinnyReference;

    public this() {
        this.size(100, 100);
    }

    public MyLittleBox setSizeToHugeBig() {
        this.size(200, 200);
        return this;
    }

    public MyLittleBox mySonIsBigNow() {
        this.myLittleTinnyReference.size(100, 100);
        return this;
    }

    public override View content() {
        return new View()
            .setReference(this.myLittleTinnyReference)
            .size(60, 60)
            .backgroundColor(Color(255, 0, 0, 255));
    }
}

void main() {
    new BraceApplication(
        new MyLittleBox()
            .setSizeToHugeBig()
            .mySonIsBigNow()
            .backgroundColor(Color(255, 255, 0, 255))
    )
    .size(width: 600, height: 800)
    .backgroundColor(Color(200, 100, 100, 255))
    .runApplication();
}
