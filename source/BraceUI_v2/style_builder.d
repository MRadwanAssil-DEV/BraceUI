import style;

public abstract class StyleBuilder {
    protected Style style;

    //--backgroundColor--//
    public @property Color backgroundColor() const {
        return this.style.backgroundColor;
    }

    public @property This backgroundColor(this This)(Color value) {
        this.style.backgroundColor = value;
        return cast(This) this;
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

    public @property This frame(this This)(Frame frame) {
        this.style.frame = frame;
        return cast(This) this;
    }

    public @property This height(this This)(float value) {
        this.style.frame.height = value;
        return cast(This) this;
    }

    public @property This width(this This)(float value) {
        this.style.frame.width = value;
        return cast(This) this;
    }

    public @property This minimumWidth(this This)(float value) {
        this.style.frame.minimumWidth = value;
        return cast(This) this;
    }

    public @property This minimumHeight(this This)(float value) {
        this.style.frame.minimumHeight = value;
        return cast(This) this;
    }

    public @property This minimumSize(this This)(float minimumWidth, float minimumHeight) {
        this.style.frame.minimumWidth = minimumWidth;
        this.style.frame.minimumHeight = minimumHeight;
        return cast(This) this;
    }

    public @property This size(this This)(float width, float height) {
        this.style.frame.width = width;
        this.style.frame.height = height;
        return cast(This) this;
    }

    public @property This beginX(this This)(float value) {
        this.style.frame.beginX = value;
        return cast(This) this;
    }

    public @property This beginY(this This)(float value) {
        this.style.frame.beginY = value;
        return cast(This) this;
    }

    public @property This begin(this This)(float beginX, float beginY) {
        this.style.frame.beginX = beginX;
        this.style.frame.beginY = beginY;
        return cast(This) this;
    }
    //--frame--//
}