import style;

public abstract class StyleBuilder(T) {
    protected Style style;

    //--backgroundColor--//
    public @property Color backgroundColor() const {
        return this.style.backgroundColor;
    }

    public @property T backgroundColor(Color value) {
        this.style.backgroundColor = value;
        return cast(T) this;
    }
    //--backgroundColor--//

    //--frame--//
    public @property Frame frame() const {
        return this.style.frame;
    }

    public @property float height() const {
        return this.style.frame.height;
    }

    public @property float width() const {
        return this.style.frame.width;
    }

    public @property float minimumWidth() const {
        return this.style.frame.minimumWidth;
    }

    public @property float minimumHeight() const {
        return this.style.frame.minimumHeight;
    }

    public @property float beginX() const {
        return this.style.frame.beginX;
    }

    public @property float beginY() const {
        return this.style.frame.beginY;
    }

    public @property float endX() const {
        return this.style.frame.endX;
    }

    public @property float endY() const {
        return this.style.frame.endY;
    }

    public @property T frame(Frame frame) {
        this.style.frame = frame;
        return cast(T) this;
    }

    public @property T height(float value) {
        this.style.frame.height = value;
        return cast(T) this;
    }

    public @property T width(float value) {
        this.style.frame.width = value;
        return cast(T) this;
    }

    public @property T minimumWidth(float value) {
        this.style.frame.minimumWidth = value;
        return cast(T) this;
    }

    public @property T minimumHeight(float value) {
        this.style.frame.minimumHeight = value;
        return cast(T) this;
    }

    public @property T minimumSize(float minimumWidth, float minimumHeight) {
        this.style.frame.minimumWidth = minimumWidth;
        this.style.frame.minimumHeight = minimumHeight;
        return cast(T) this;
    }

    public @property T size(float width, float height) {
        this.style.frame.width = width;
        this.style.frame.height = height;
        return cast(T) this;
    }

    public @property T beginX(float value) {
        this.style.frame.beginX = value;
        return cast(T) this;
    }

    public @property T beginY(float value) {
        this.style.frame.beginY = value;
        return cast(T) this;
    }

    public @property T begin(float beginX, float beginY) {
        this.style.frame.beginX = beginX;
        this.style.frame.beginY = beginY;
        return cast(T) this;
    }
    //--frame--//
}