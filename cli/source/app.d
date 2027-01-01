import std.algorithm : startsWith;
import std.ascii : isAlphaNum;
import std.file : dirEntries, SpanMode, exists, mkdirRecurse, readText, write;
import std.path : baseName, buildPath, stripExtension;
import std.process : spawnProcess, wait;
import std.stdio : stderr, writeln;
import std.string : indexOf, replace, splitLines, strip;

private struct EntryMatch
{
    string moduleName;
    string className;
    string filePath;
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

private void writeIndexEntry(string projectDir, EntryMatch match)
{
    string indexDir = buildPath(projectDir, "index");
    mkdirRecurse(indexDir);

    string entryCode =
`import glintui;
static import EntryMod = app;

version (Android)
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
{
    void main()
    {
        runEntryPoint!EntryMod();
    }
}
`;
    write(buildPath(indexDir, "entry.d"), entryCode);
}

int main(string[] args)
{
    if (args.length < 2)
    {
        stderr.writeln("Usage: glint new <project_name> | glint sync [project_dir] | glint build [project_dir]");
        return 1;
    }

    string cmd = args[1];

    if (cmd == "new")
    {
        if (args.length < 3)
        {
            stderr.writeln("Usage: glint new <project_name>");
            return 1;
        }

        string projectDir = args[2].strip;
        if (exists(projectDir))
        {
            stderr.writeln("Error: directory already exists: ", projectDir);
            return 1;
        }

        string pkgName = baseName(projectDir).replace("-", "_");

        mkdirRecurse(buildPath(projectDir, "source"));
        mkdirRecurse(buildPath(projectDir, "index"));

        string dubJson = `{
  "name": "` ~ pkgName ~ `",
  "description": "GlintUI application",
  "targetType": "executable",
  "sourcePaths": ["source", "index"],
  "importPaths": ["source", "index"],
  "mainSourceFile": "index/entry.d",
  "dependencies": {
    "glintui": "*"
  },
  "versions": ["SDL_3_4"],
  "libs": ["SDL3"]
}
`;
        string sourceMain = `import glintui;

@EntryPoint
class BasicText : GlintApplication {
    override View content() {
        return new Label("Welcome, GlintUI")
            .textAlign(TEXT_ALIGN.CENTER)
            .stretch();
    }
}

`;

        write(buildPath(projectDir, "dub.json"), dubJson);
        write(buildPath(projectDir, "source", "app.d"), sourceMain);

        EntryMatch match;
        if (!findEntryPointInSource(projectDir, match))
        {
            stderr.writeln("Error: no @EntryPoint class found under source/.");
            return 1;
        }
        writeIndexEntry(projectDir, match);

        writeln("Project created: ", projectDir, " (entry: ", match.moduleName, ".", match.className, ")");
        return 0;
    }

    if (cmd == "sync" || cmd == "build")
    {
        string projectDir = (args.length >= 3) ? args[2] : ".";
        EntryMatch match;
        if (!findEntryPointInSource(projectDir, match))
        {
            stderr.writeln("Error: no @EntryPoint class found under source/.");
            return 1;
        }

        writeIndexEntry(projectDir, match);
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