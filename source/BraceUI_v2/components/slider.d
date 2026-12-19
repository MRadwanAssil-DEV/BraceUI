import std.algorithm.comparison : clamp;
import std.math : round;
import gesture_detector;
import view;
import bindbc.sdl;
import style;

class Slider : GestureDetector {
    public float value;
    public float maxValue;
    public float minValue = 0;
    public float rangeBegin = 0;
    public float rangeEnd = 100;
    public float stepSize = 1;
    public void delegate(float value) onChange;

    protected View notchReference;

    public this(
        float value,
        float maxValue = 100,
        float minValue = 0,
        float rangeBegin = 0,
        float rangeEnd = 100,
        float stepSize = 1,
        void delegate(float value) onChange = null
    ) {
        this.value = value;
        this.maxValue = maxValue;
        this.minValue = minValue;
        this.rangeBegin = rangeBegin;
        this.rangeEnd = rangeEnd;
        this.stepSize = stepSize;
        this.onChange = onChange;
        super();

        this
            .size(this.rangeEnd + 20, 20)
            .backgroundColor(Color(200, 200, 200, 255));
    }

    override void onHold(SDL_Event event) {
        this.slide(event);
    }

    override void onPressIn(SDL_Event event) {
        this.slide(event);
    }

    private float extractPointerX(SDL_Event event) const {
        if (event.type == SDL_EVENT_MOUSE_BUTTON_DOWN || event.type == SDL_EVENT_MOUSE_BUTTON_UP) {
            return event.button.x;
        }
        if (event.type == SDL_EVENT_MOUSE_MOTION) {
            return event.motion.x;
        }
        float mx = 0.0f, my = 0.0f;
        SDL_GetMouseState(&mx, &my);
        return mx;
    }

    protected void slide(SDL_Event event) {
        immutable float pointerX = extractPointerX(event);
        immutable float originX = this.beginX + this.transformX;
        float pos = (pointerX - originX) - 10.0f;

        pos = clamp(pos, this.rangeBegin, this.rangeEnd);

        if (this.stepSize > 0) {
            immutable float offset = pos - this.rangeBegin;
            immutable float stepped = round(offset / this.stepSize) * this.stepSize;
            pos = clamp(this.rangeBegin + stepped, this.rangeBegin, this.rangeEnd);
        }

        this.value = pos;

        if (this.notchReference !is null) {
            this.notchReference.transformX(this.value);
            this.onChange(this.value);
        }
    }

    override View content() {
        return new View()
            .setReference(this.notchReference)
            .size(20, 20)
            .transformX(this.value)
            .backgroundColor(Color(255, 0, 0, 255));
    }
}