# Windows Parser comparison

The [comparison workflow](../../../../../.github/workflows/ParserComparison.yml)
runs all eight Release flavors on Windows x64. Each job builds the same commit
in Release with MiniJSON for .NET Framework 4.8.1 and .NET 10. The latter uses
`-p:ParserNet10=true` and writes outside the deployed tools directory. It uses
Windows NLS to match Framework sorting. The default ICU collation reordered
World Drops entries and caused Parser to rewrite `shared/constants/headerIDs.lua`.

Each flavor runs twice with each of three executables in each mode. The
`shipped` executable is the checked-in Parser. Compare it with `net481` to
identify rebuild differences, then compare `net481` with `net10` for runtime
changes. The repeat pairs reveal unstable output. The `check` mode runs the
flavor config alone, and `simplify` also uses the Release simplification config.
Each invocation starts with a fresh copy of the inputs and an empty output tree.

The `windows-parser-*` artifacts contain generated databases, process logs,
input changes, timings and environment details. The `parser-comparison` artifact
contains file hashes and Markdown and JSON reports. To repeat the checks on
a case-sensitive Linux checkout with Python 3 and Lua 5.1, check out the exact
commit shown in the report. Merge the eight Windows artifact directories and
run from the repository root.

```sh
python3 .contrib/src/Parser/tests/compare/compare.py /path/to/merged-artifacts
```

The checks compile Lua and run the TOC and localization suites on each distinct
database. Changed XML must retain its structure. Changed Lua must preserve
loaded values, constructor arguments, list order and shared references.
Unknown differences, missing files, changed input side effects or failed tests
require review. The simulated client exercises one inventory and race profile.
It cannot establish full in-game behavior or test every deferred callback.
