module silicon_ui.entry_point.find_main_activity;

import std.meta : AliasSeq;
import std.traits : hasUDA;

import silicon_ui.sdl.sdl3_c;

import silicon_ui.style.style_builder;

enum EntryPoint;

template FindMainActivity(alias Mod) {
    private template Impl(size_t i, Members...) {
        static if (i == Members.length) {
            static assert(false, "No class annotated with @EntryPoint found in " ~ Mod.stringof ~ ".");
        } else {
            enum name = Members[i];
            static if (__traits(compiles, __traits(getMember, Mod, name))) {
                alias sym = __traits(getMember, Mod, name);
                static if (is(sym == class) && hasUDA!(sym, EntryPoint)) {
                    alias Impl = sym;
                } else {
                    alias Impl = Impl!(i + 1, Members);
                }
            } else {
                alias Impl = Impl!(i + 1, Members);
            }
        }
    }

    alias FindMainActivity = Impl!(0, __traits(allMembers, Mod));
}
