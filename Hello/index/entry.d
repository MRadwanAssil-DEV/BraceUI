module index.entry;

import glintui;
import app;

version (Android)
{
    export extern (C) int SDL_main(int argc, char** argv)
    {
        import core.runtime : rt_init, rt_term;
        if (!rt_init())
            return 1;
        scope(exit) rt_term();

        runEntryPoint!app();
        return 0;
    }
}
else
{
    void main()
    {
        runEntryPoint!app();
    }
}
