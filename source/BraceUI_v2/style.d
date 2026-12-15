import view;

struct Frame {
    float width;
    float height;
    float startX;
    float startY;

    @property float endX() {
        return this.startX + this.width;
    }

    @property float endY() {
        return this.startX + this.width;    
    }
}

struct Style {
    View[] children;
}