module glint_cli;

import std.algorithm : startsWith;
import std.ascii : isAlphaNum;
import std.file : dirEntries, SpanMode, exists, mkdirRecurse, readText, write;
import std.json : JSONValue, parseJSON;
import std.path : baseName, buildPath, stripExtension;
import std.process : spawnProcess, wait;
import std.stdio : readln, stderr, stdout, writeln;
import std.string : indexOf, replace, splitLines, strip, toLower;

private struct EntryMatch
{
    string moduleName;
    string className;
    string filePath;
}

private struct NewOptions
{
    string projectDir;
    string templateName = "basic";
    bool withSdl = true;
    bool withAndroid = false;
    bool interactive = false;
}

private string extractModuleName(string content, string filePath, string sourceDir)
{
    foreach (rawLine; content.splitLines)
    {
        string line = rawLine.strip;
        if (line.startsWith("module "))
        {
            string rest = line["module ".length .. $].strip;
            auto semi = rest.indexOf(';');
            if (semi != -1)
                rest = rest[0 .. semi].strip;
            if (rest.length > 0)
                return rest;
        }
    }

    string rel = filePath;
    if (rel.startsWith(sourceDir))
    {
        rel = rel[sourceDir.length .. $];
        while (rel.length > 0 && (rel[0] == '/' || rel[0] == '\\'))
            rel = rel[1 .. $];
    }
    return rel.stripExtension.replace("/", ".").replace("\\", ".");
}

private string extractClassName(string line)
{
    string s = line.strip;
    auto idx = s.indexOf("class ");
    if (idx == -1)
        return "";

    string after = s[idx + "class ".length .. $].strip;
    size_t end = 0;
    while (end < after.length && (after[end].isAlphaNum || after[end] == '_'))
        end++;
    return after[0 .. end];
}

private bool findEntryPointInSource(string projectDir, out EntryMatch match)
{
    string sourceDir = buildPath(projectDir, "source");
    if (!exists(sourceDir))
        return false;

    foreach (entry; dirEntries(sourceDir, SpanMode.depth))
    {
        if (entry.isFile && entry.name.length > 2 && entry.name[$ - 2 .. $] == ".d")
        {
            string content = readText(entry.name);
            auto lines = content.splitLines;

            for (size_t i = 0; i < lines.length; i++)
            {
                string line = lines[i].strip;
                if (line.startsWith("@EntryPoint"))
                {
                    for (size_t j = i; j < lines.length && j <= i + 4; j++)
                    {
                        string cls = extractClassName(lines[j]);
                        if (cls.length > 0)
                        {
                            match = EntryMatch(
                                extractModuleName(content, entry.name, sourceDir),
                                cls,
                                entry.name
                            );
                            return true;
                        }
                    }
                }
            }
        }
    }
    return false;
}

private void writeIndexEntry(string projectDir, EntryMatch match, bool withAndroid)
{
    string indexDir = buildPath(projectDir, "index");
    mkdirRecurse(indexDir);

    string androidBlock = withAndroid ?
`version (Android)
{
    export extern (C) int SDL_main(int argc, char** argv)
    {
        import core.runtime : rt_init, rt_term;
        if (!rt_init())
            return 1;
        scope(exit) rt_term();

        runEntryPoint!EntryMod();
        return 0;
    }
}
else
` : "";

    string entryCode =
`import glintui;
static import EntryMod = ` ~ match.moduleName ~ `;

` ~ androidBlock ~
`{
    void main()
    {
        runEntryPoint!EntryMod();
    }
}
`;
    write(buildPath(indexDir, "entry.d"), entryCode);
}

private string buildSourceTemplate(string templateName)
{
    switch (templateName)
    {
        case "counter":
            return `import glintui;

@EntryPoint
class CounterApp : GlintApplication {
    private int count = 0;

    override View content() {
        return new Label("Count: " ~ count.to!string)
            .textAlign(TEXT_ALIGN.CENTER)
            .stretch();
    }
}
`;
        case "minimal":
            return `import glintui;

@EntryPoint
class MinimalApp : GlintApplication {
    override View content() {
        return new Label("GlintUI");
    }
}
`;
        default:
            return `import glintui;

@EntryPoint
class BasicText : GlintApplication {
    override View content() {
        return new Label("Welcome, GlintUI")
            .textAlign(TEXT_ALIGN.CENTER)
            .stretch();
    }
}
`;
    }
}

private int runDubInit(string projectDir, string pkgName)
{
    auto pid = spawnProcess([
        "dub", "init", projectDir,
        "--format=json",
        "--type=minimal",
        "--non-interactive"
    ]);
    int status = wait(pid);
    if (status != 0)
        return status;

    string dubPath = buildPath(projectDir, "dub.json");
    if (!exists(dubPath))
        return 1;

    // dub init'in ürettiği ismi normalize et (gerekirse)
    auto json = parseJSON(readText(dubPath));
    json.object["name"] = JSONValue(pkgName);
    write(dubPath, json.toPrettyString());
    return 0;
}

private void applySelectionsToDubJson(string projectDir, string pkgName, NewOptions opts)
{
    string dubPath = buildPath(projectDir, "dub.json");
    JSONValue root = exists(dubPath)
        ? parseJSON(readText(dubPath))
        : JSONValue(string[string].init);

    root.object["name"] = JSONValue(pkgName);
    root.object["description"] = JSONValue("GlintUI application (" ~ opts.templateName ~ ")");
    root.object["targetType"] = JSONValue("executable");
    root.object["sourcePaths"] = JSONValue([JSONValue("source"), JSONValue("index")]);
    root.object["importPaths"] = JSONValue([JSONValue("source"), JSONValue("index")]);
    root.object["mainSourceFile"] = JSONValue("index/entry.d");

    JSONValue deps = JSONValue(string[string].init);
    deps.object["glintui"] = JSONValue("*");
    root.object["dependencies"] = deps;

    JSONValue[] versions;
    JSONValue[] libs;

    if (opts.withSdl)
    {
        versions ~= JSONValue("SDL_3_4");
        libs ~= JSONValue("SDL3");
    }

    root.object["versions"] = JSONValue(versions);
    root.object["libs"] = JSONValue(libs);

    write(dubPath, root.toPrettyString() ~ "\n");
}

private void promptInteractiveOptions(ref NewOptions opts)
{
    stdout.write("Template [basic/counter/minimal] (basic): ");
    string tpl = readln.strip.toLower;
    if (tpl.length > 0)
        opts.templateName = tpl;

    stdout.write("Include SDL3? [Y/n]: ");
    string sdl = readln.strip.toLower;
    if (sdl == "n" || sdl == "no")
        opts.withSdl = false;

    stdout.write("Include Android SDL_main entry? [y/N]: ");
    string android = readln.strip.toLower;
    if (android == "y" || android == "yes")
        opts.withAndroid = true;
}

private bool parseNewArgs(string[] args, out NewOptions opts)
{
    if (args.length < 3)
        return false;

    opts.projectDir = args[2].strip;

    for (size_t i = 3; i < args.length; i++)
    {
        string arg = args[i];
        if (arg == "--no-sdl")
            opts.withSdl = false;
        else if (arg == "--sdl")
            opts.withSdl = true;
        else if (arg == "--android")
            opts.withAndroid = true;
        else if (arg == "--no-android")
            opts.withAndroid = false;
        else if (arg == "-i" || arg == "--interactive")
            opts.interactive = true;
        else if ((arg == "-t" || arg == "--template") && i + 1 < args.length)
            opts.templateName = args[++i].toLower;
        else if (arg.startsWith("--template="))
            opts.templateName = arg["--template=".length .. $].toLower;
        else
        {
            stderr.writeln("Unknown option for new: ", arg);
            return false;
        }
    }
    return true;
}

int main(string[] args)
{
    if (args.length < 2)
    {
        stderr.writeln("Usage: glint new <name> [--template basic|counter|minimal] [--no-sdl] [--android] [-i]");
        stderr.writeln("       glint sync [project_dir] [--android]");
        stderr.writeln("       glint build [project_dir] [--android]");
        return 1;
    }

    string cmd = args[1];

    if (cmd == "new")
    {
        NewOptions opts;
        if (!parseNewArgs(args, opts))
        {
            stderr.writeln("Usage: glint new <project_name> [--template basic|counter|minimal] [--no-sdl] [--android] [-i]");
            return 1;
        }

        if (exists(opts.projectDir))
        {
            stderr.writeln("Error: directory already exists: ", opts.projectDir);
            return 1;
        }

        if (opts.interactive)
            promptInteractiveOptions(opts);

        string pkgName = baseName(opts.projectDir).toLower.replace("-", "_");

        int initStatus = runDubInit(opts.projectDir, pkgName);
        if (initStatus != 0)
        {
            stderr.writeln("Error: dub init failed with code ", initStatus);
            return initStatus;
        }

        mkdirRecurse(buildPath(opts.projectDir, "source"));
        mkdirRecurse(buildPath(opts.projectDir, "index"));

        applySelectionsToDubJson(opts.projectDir, pkgName, opts);
        write(buildPath(opts.projectDir, "source", "app.d"), buildSourceTemplate(opts.templateName));

        EntryMatch match;
        if (!findEntryPointInSource(opts.projectDir, match))
        {
            stderr.writeln("Error: no @EntryPoint class found under source/.");
            return 1;
        }
        writeIndexEntry(opts.projectDir, match, opts.withAndroid);

        writeln("Project created: ", opts.projectDir, " (template: ", opts.templateName, ", entry: ", match.moduleName, ".", match.className, ")");
        return 0;
    }

    if (cmd == "sync" || cmd == "build")
    {
        string projectDir = (args.length >= 3 && !args[2].startsWith("-")) ? args[2] : ".";
        bool withAndroid = false;
        foreach (a; args[2 .. $])
            if (a == "--android") withAndroid = true;

        EntryMatch match;
        if (!findEntryPointInSource(projectDir, match))
        {
            stderr.writeln("Error: no @EntryPoint class found under source/.");
            return 1;
        }

        writeIndexEntry(projectDir, match, withAndroid);
        writeln("Synced: ", match.moduleName, ".", match.className, " -> index/entry.d");

        if (cmd == "build")
        {
            auto pid = spawnProcess(["dub", "build", "--root=" ~ projectDir]);
            return wait(pid);
        }
        return 0;
    }

    stderr.writeln("Unknown command: ", cmd);
    return 1;
}