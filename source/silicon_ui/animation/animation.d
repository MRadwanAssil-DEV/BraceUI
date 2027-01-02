module silicon_ui.animation.animation;

import std.math : PI, cos, exp;
import std.algorithm : clamp;
import std.functional : toDelegate;

import silicon_ui.sdl.sdl3_c;

double springOvershoot(double t) pure nothrow @nogc {
    if (t <= 0.0) return 0.0;
    if (t >= 1.0) return 1.0;

    immutable double dampFactor = 6.0;
    immutable double oscillations = 2.5;
    immutable double omega = oscillations * 2.0 * PI;

    immutable double envelope = exp(x: -dampFactor * t);
    immutable double raw = 1.0 - envelope * cos(omega * t);

    immutable double endAtOne = 1.0 - envelope;
    return raw + t * (1.0 - raw) * (1.0 - (1.0 - t));
}

double easeLinear(double t) pure nothrow @nogc {
    return t;
}

double easeInCubic(double t) pure nothrow @nogc {
    return t * t * t;
}

double easeOutCubic(double t) pure nothrow @nogc {
    immutable double inv = 1.0 - t;
    return 1.0 - (inv * inv * inv);
}

double easeInOutCubic(double t) pure nothrow @nogc {
    if (t < 0.5) {
        return 4.0 * t * t * t;
    }
    immutable double inv = -2.0 * t + 2.0;
    return 1.0 - (inv * inv * inv) / 2.0;
}

double easeOutBounce(double t) pure nothrow @nogc {
    immutable double n1 = 7.5625;
    immutable double d1 = 2.75;

    if (t < 1.0 / d1) {
        return n1 * t * t;
    } else if (t < 2.0 / d1) {
        immutable double x = t - 1.5 / d1;
        return n1 * x * x + 0.75;
    } else if (t < 2.5 / d1) {
        immutable double x = t - 2.25 / d1;
        return n1 * x * x + 0.9375;
    } else {
        immutable double x = t - 2.625 / d1;
        return n1 * x * x + 0.984375;
    }
}

struct Animation {
    double duration = 168.0;
    double repeatDelay = 0.0;
    double startDelay = 0.0;
    ulong beginMS = 0;
    double fromValue = 0;
    double toValue = 100;
    void delegate(float) setter;
    double delegate(double) easingFunction;
    void delegate() onComplete;

    private bool _finished = false;
    private bool _started = false;
    private bool _completedCallbackFired = false;
    private bool _inStartDelay = false;

    private bool _infinite = false;
    private bool _reverseOnCycle = false;
    private bool _reversedDirection = false;
    private bool _inRepeatDelay = false;
    private int _repeatInterval = 1;
    private int _completedCycles = 0;

    this(double fromValue, double toValue, double duration = 168.0,
         void delegate(float) setter = null,
         double delegate(double) easingFunction = toDelegate(&easeInOutCubic)) {
        this.fromValue = fromValue;
        this.toValue = toValue;
        this.duration = duration;
        this.setter = setter;
        this.easingFunction = easingFunction;
    }

    this(double fromValue, double toValue, double duration,
         double startDelay, double repeatDelay,
         void delegate(float) setter,
         double delegate(double) easingFunction = toDelegate(&easeInOutCubic),
         void delegate() onComplete = null) {
        this.fromValue = fromValue;
        this.toValue = toValue;
        this.duration = duration;
        this.startDelay = startDelay > 0.0 ? startDelay : 0.0;
        this.repeatDelay = repeatDelay > 0.0 ? repeatDelay : 0.0;
        this._inStartDelay = this.startDelay > 0.0;
        this.setter = setter;
        this.easingFunction = easingFunction;
        this.onComplete = onComplete;
    }

    @property bool isFinished() const pure nothrow @nogc {
        return _finished;
    }

    @property bool isStarted() const pure nothrow @nogc {
        return _started;
    }

    @property bool isInfinite() const pure nothrow @nogc {
        return _infinite;
    }
    
    ref Animation whenFinished(void delegate() fn) return {
        this.onComplete = fn;
        this._completedCallbackFired = false;
        return this;
    }

    ref Animation withDuration(double milliseconds) return {
        this.duration = milliseconds;
        return this;
    }

    ref Animation delay(double milliseconds) return {
        this.startDelay = milliseconds > 0.0 ? milliseconds : 0.0;
        this._inStartDelay = this.startDelay > 0.0;
        return this;
    }

    ref Animation from(double value) return {
        this.fromValue = value;
        return this;
    }

    ref Animation to(double value) return {
        this.toValue = value;
        return this;
    }

    ref Animation withSetter(void delegate(float) fn) return {
        this.setter = fn;
        return this;
    }

    ref Animation withEasing(double delegate(double) fn) return {
        this.easingFunction = fn;
        return this;
    }

    ref Animation infinity(double repeatDelayMS = 0.0, int repeatInterval = 1) return {
        this._infinite = true;
        this._reverseOnCycle = false;
        this._reversedDirection = false;
        this._inRepeatDelay = false;
        this._finished = false;
        this._completedCycles = 0;
        this.repeatDelay = repeatDelayMS > 0.0 ? repeatDelayMS : 0.0;
        this._repeatInterval = repeatInterval > 0 ? repeatInterval : 1;
        return this;
    }

    ref Animation reverseInfinity(double repeatDelayMS = 0.0, int repeatInterval = 1) return {
        this._infinite = true;
        this._reverseOnCycle = true;
        this._reversedDirection = false;
        this._inRepeatDelay = false;
        this._finished = false;
        this._completedCycles = 0;
        this.repeatDelay = repeatDelayMS > 0.0 ? repeatDelayMS : 0.0;
        this._repeatInterval = repeatInterval > 0 ? repeatInterval : 1;
        return this;
    }

    ref Animation start(void delegate() onFinish = null) return {
        this.beginMS = SDL_GetTicks();
        this._started = true;
        this._finished = false;
        this._completedCallbackFired = false;
        this._reversedDirection = false;
        this._inRepeatDelay = false;
        this._completedCycles = 0;
        this._inStartDelay = this.startDelay > 0.0;
        if (onFinish !is null) {
            this.onComplete = onFinish;
        }
        return this;
    }

    private void onCycleCompleted(ulong nowMS) {
        this._completedCycles++;
        this.beginMS = nowMS;

        immutable bool shouldDelay = (repeatDelay > 0.0) &&
            ((_completedCycles % _repeatInterval) == 0);

        if (shouldDelay) {
            this._inRepeatDelay = true;
        } else if (_reverseOnCycle) {
            this._reversedDirection = !_reversedDirection;
        }
    }

    float getValue(ulong nowMS) {
        if (!_started) {
            this.beginMS = nowMS;
            this._started = true;
            this._inStartDelay = this.startDelay > 0.0;
        }

        immutable double startVal = _reversedDirection ? toValue : fromValue;
        immutable double endVal   = _reversedDirection ? fromValue : toValue;
        double value;

        if (_inStartDelay) {
            value = startVal;
            _finished = false;

            if (nowMS > beginMS) {
                immutable double waitedMS = cast(double)(nowMS - beginMS);
                if (waitedMS >= startDelay) {
                    _inStartDelay = false;
                    this.beginMS = nowMS;
                }
            }

            immutable float delayedResult = cast(float) value;
            if (this.setter !is null) {
                this.setter(delayedResult);
            }
            return delayedResult;
        }

        if (_infinite) {
            _finished = false;

            if (duration <= 0.0) {
                value = endVal;
                if (_inRepeatDelay) {
                    if (nowMS > beginMS && cast(double)(nowMS - beginMS) >= repeatDelay) {
                        _inRepeatDelay = false;
                        this.beginMS = nowMS;
                        if (_reverseOnCycle) {
                            _reversedDirection = !_reversedDirection;
                        }
                    }
                } else {
                    onCycleCompleted(nowMS);
                }
            } else {
                immutable double elapsedMS = cast(double)(nowMS - beginMS);

                if (_inRepeatDelay) {
                    value = endVal;
                    if (elapsedMS >= repeatDelay) {
                        _inRepeatDelay = false;
                        this.beginMS = nowMS;
                        if (_reverseOnCycle) {
                            _reversedDirection = !_reversedDirection;
                        }
                    }
                } else if (elapsedMS >= duration) {
                    value = endVal;
                    onCycleCompleted(nowMS);
                } else {
                    immutable double t = clamp(elapsedMS / duration, 0.0, 1.0);
                    immutable double easedT = (easingFunction !is null) ? easingFunction(t) : t;
                    value = startVal + (endVal - startVal) * easedT;
                }
            }
        } else {
            if (duration <= 0.0) {
                value = endVal;
                _finished = true;
            } else if (nowMS <= beginMS) {
                value = startVal;
                _finished = false;
            } else {
                immutable double elapsedMS = cast(double)(nowMS - beginMS);
                if (elapsedMS >= duration) {
                    value = endVal;
                    _finished = true;
                } else {
                    immutable double t = clamp(elapsedMS / duration, 0.0, 1.0);
                    immutable double easedT = (easingFunction !is null) ? easingFunction(t) : t;
                    value = startVal + (endVal - startVal) * easedT;
                    _finished = false;
                }
            }
        }

        immutable float result = cast(float) value;
        if (this.setter !is null) {
            this.setter(result);
        }

        if (!_infinite && _finished && !_completedCallbackFired) {
            _completedCallbackFired = true;
            if (this.onComplete !is null) {
                this.onComplete();
            }
        }

        return result;
    }
}
