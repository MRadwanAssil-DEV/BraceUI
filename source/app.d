import braceui_v1;
import std.stdio;

private class NavigationButton : View {
    private View middleCircle;

    public void setActive(bool value) {
        if (value) {
            this.middleCircle.setBackgroundColor(Color(255, 0, 0, 255));
            return;
        }
        this.middleCircle.setBackgroundColor(Color(255, 0, 0, 0));
    }

    public this() {
        this.setJustifyContent(JUSTIFY_CONTENT.CENTER);
        this.setAlignItems(ALIGN_ITEMS.CENTER);
    }

    public override View content() {
        this
            .setSize(40, 40)
            .setBorderRadius(20)
            .setBorderColor(Color(255, 0, 0, 255))
            .setBorderWidth(5)
            .setAlignItems(ALIGN_ITEMS.CENTER)
            .setJustifyContent(JUSTIFY_CONTENT.CENTER)
            .setChildren(
                new View()
                    .setReference(this.middleCircle)
                    .setBackgroundColor(Color(255, 0, 0, 255))
                    .setBorderRadius(10)
                    .setSize(20, 20)
            );
        
        this.middleCircle.setBackgroundColor(Color(255, 0, 0, 0));
        return null;
    }
}

private class BottomNavigationBar : View {
    private void delegate(int pageIndex) onNavigate;
    private View navButton1View;
    private View navButton2View;
    private View navButton3View;

    public this(void delegate(int pageIndex) onNavigate) {
        this.onNavigate = onNavigate;
    }

    private void setButtonActive(View btnView, bool active) {
        if (auto btn = cast(NavigationButton) btnView) {
            btn.setActive(active);
        }
    }

    public override void eachEvent(SDL_Event event) {
        switch (event.key.key) {
            case SDLK_1:
                this.onNavigate(0);
                setButtonActive(this.navButton1View, true);
                setButtonActive(this.navButton2View, false);
                setButtonActive(this.navButton3View, false);
                break;
            case SDLK_2:
                this.onNavigate(1);
                setButtonActive(this.navButton1View, false);
                setButtonActive(this.navButton2View, true);
                setButtonActive(this.navButton3View, false);
                break;
            case SDLK_3:
                this.onNavigate(2);
                setButtonActive(this.navButton1View, false);
                setButtonActive(this.navButton2View, false);
                setButtonActive(this.navButton3View, true);
                break;
            default:
                break;
        }
    }

    public override View content() {
        return new View()
            .setSize(300, 70)
            .setBackgroundColor(Color(200, 200, 200, 255))
            .setMarginTop(10)
            .setBorderRadius(20)
            .setFlexDirection(FLEX_DIRECTION.ROW)
            .setJustifyContent(JUSTIFY_CONTENT.SPACE_EVENLY)
            .setAlignItems(ALIGN_ITEMS.CENTER)
            .setChildren(
                new NavigationButton().setReference(this.navButton1View),
                new NavigationButton().setReference(this.navButton2View),
                new NavigationButton().setReference(this.navButton3View),
            );
    }
}

public class SettingsPage : View {
    public override View content() {
        return new View()
            .setSize(300, 300)
            .setBackgroundColor(Color(255, 0, 0, 255))
            .setBorderRadius(20);
    }
}

public class HomePage : View {
    public override View content() {
        return new View()
            .setSize(300, 300)
            .setBackgroundColor(Color(0, 255, 0, 255))
            .setBorderRadius(20);
    }
}

public class AboutPage : View {
    public override View content() {
        return new View()
            .setSize(300, 300)
            .setBackgroundColor(Color(0, 0, 255, 255))
            .setBorderRadius(20);
    }
}

public class ContentView : View {
    private View homePage;
    private View settingsPage;
    private View aboutPage;

    private void onNavigate(int pageIndex) {
        if (pageIndex == 0) {
            this.homePage.mount();
            this.settingsPage.unMount();
            this.aboutPage.unMount();
        } else if (pageIndex == 1) {
            this.homePage.unMount();
            this.settingsPage.mount();
            this.aboutPage.unMount();
        } else if (pageIndex == 2) {
            this.homePage.unMount();
            this.settingsPage.unMount();
            this.aboutPage.mount();
        }
    }

    public override View content() {
        this
            .setFlexDirection(FLEX_DIRECTION.COLUMN)
            .setChildren(
                new HomePage().setReference(this.homePage),
                new SettingsPage().setReference(this.settingsPage),
                new AboutPage().setReference(this.aboutPage),
                new View(),
                new View(),
                new BottomNavigationBar((int pageIndex) { this.onNavigate(pageIndex); })
            );
        this.settingsPage.unMount();
        this.aboutPage.unMount();
        return null;
    }
}

void main() {
    Viewport()
        .setTitle("BraceUI")
        .setWindowSize(800, 600)
        .setContent(new ContentView()
            .setBackgroundColor(Color(255, 255, 255, 255))
            .setMargin(10)
            .setBorderRadius(30)
            .setPadding(10)
        )
        .openWindow();
}