module entry;

import silicon_ui;

static import EntryMod = app;

version (Android)
{
    extern (C) int SDL_main(int argc, char** argv)
    {
        import core.runtime : rt_init, rt_term;

        if (!rt_init())
            return 1;
        scope (exit)
            rt_term();

        runEntryPoint!EntryMod();
        return 0;
    }
}
else
{
    void main()
    {
        runEntryPoint!EntryMod();
    }
}
