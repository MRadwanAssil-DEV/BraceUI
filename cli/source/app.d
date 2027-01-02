module silicon_cli;

import std.file : exists, mkdirRecurse, readText, write;
import std.json : JSONValue, parseJSON;
import std.path : baseName, buildPath;
import std.process : spawnProcess, wait;
import std.stdio : stderr, writeln;
import std.string : replace, strip, toLower;

int main(string[] args)
{
    if (args.length != 3 || args[1] != "new")
    {
        stderr.writeln("Usage: silicon new <project_name>");
        return 1;
    }

    string projectDir = args[2].strip;
    if (projectDir.length == 0)
    {
        stderr.writeln("Usage: silicon new <project_name>");
        return 1;
    }

    if (exists(projectDir))
    {
        stderr.writeln("Error: directory already exists: ", projectDir);
        return 1;
    }

    string pkgName = baseName(projectDir).toLower.replace("-", "_");

    auto pid = spawnProcess([
        "dub", "init", projectDir,
        "--format=json",
        "--type=minimal",
        "--non-interactive"
    ]);
    int status = wait(pid);
    if (status != 0)
    {
        stderr.writeln("Error: dub init failed with code ", status);
        return status;
    }

    string dubPath = buildPath(projectDir, "dub.json");
    JSONValue root = exists(dubPath)
        ? parseJSON(readText(dubPath))
        : JSONValue(string[string].init);

    root.object["name"] = JSONValue(pkgName);
    root.object["description"] = JSONValue("SiliconUI application");
    root.object["targetType"] = JSONValue("executable");
    root.object["sourcePaths"] = JSONValue([JSONValue("source"), JSONValue("index")]);
    root.object["importPaths"] = JSONValue([JSONValue("source"), JSONValue("index")]);
    root.object["mainSourceFile"] = JSONValue("index/entry.d");

    JSONValue deps = JSONValue(string[string].init);
    deps.object["siliconui"] = JSONValue("*");
    root.object["dependencies"] = deps;

    root.object["versions"] = JSONValue([JSONValue("SDL_3_4")]);
    root.object["libs"] = JSONValue([JSONValue("SDL3")]);

    write(dubPath, root.toPrettyString() ~ "\n");

    mkdirRecurse(buildPath(projectDir, "index"));
    mkdirRecurse(buildPath(projectDir, "source"));

    string entryD = `module entry;

import siliconui;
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
`;

    string appD = `module app;

import siliconui;

@EntryPoint
class BasicText : SiliconApplication {
    override View content() {
        return new Label("Welcome, SiliconUI")
            .textAlign(TEXT_ALIGN.CENTER)
            .stretch();
    }
}
`;

    write(buildPath(projectDir, "index", "entry.d"), entryD);
    write(buildPath(projectDir, "source", "app.d"), appD);

    writeln("Project created: ", projectDir);
    return 0;
}
