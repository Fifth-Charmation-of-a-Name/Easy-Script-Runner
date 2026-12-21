> [!WARNING]
> Completely vibe coded.

# Script Runner

**One command to run any source file.** `run` looks at the file extension, compiles it if it needs compiling, and runs it, with a clean, readable UI.

```console
$ run add.c 3 4

  ██████╗
 ██╔════╝
 ██║
 ██║
 ╚██████╗
  ╚═════╝

  ▶ add.c  C · gcc
    args: 3 4
  ────────────────────────────────────────────
  ✓ Compiled in 0.07s
  ▸ output

sum = 7

  ────────────────────────────────────────────
  ✓ finished in 0.00s
```

```sh
run print.c                    # compile, then run
run print.c --no-compile       # already compiled? just run it
run add.py 6 5                 # program arguments
run add.java --no-compile 6 5  # any combination of the above
run main.c --flags "-O2 -Wall" # extra compiler flags
run main.c --clean             # delete the compiled binary
```

## Features

- Picks the toolchain from the extension: C, C++, Rust, Java, Kotlin, Swift, Go, Zig, Python, Node, TypeScript, Bash, Zsh, Ruby, PHP, Perl, Lua, Dart, Julia, R
- Compiled output goes **next to the source file, with the same name** (`print.c` → `print`, `Main.java` → `Main.class`), packages included
- Java **packages and multi-file programs work**: dependencies are compiled automatically, each next to its own source
- An indeterminate progress indicator while compiling (always visible, even for instant builds), compile time, run time and exit code
- Compiler warnings and errors are shown clearly, with the exact command that failed
- Big ASCII-art banner of the language, which **adapts to your terminal width**
- Add your own languages and default flags in a config file
- Friendly messages for common problems: missing compiler (with an install hint), Java class/file name mismatch, Java package/folder mismatch
- Plain output when piped or redirected: no colors, no animation
- Tab completion for bash and zsh

## Install

```sh
git clone https://github.com/Fifth-Charmation-of-a-Name/easy-script-runner
cd easy-script-runner
bash ./install.sh
```

This installs `run` to `~/.local/bin`, adds tab completion, and creates `~/.config/run/config`. Use `PREFIX=/usr/local sudo ./install.sh` for a system-wide install, and `./install.sh --uninstall` to remove it.

If `run` isn't found afterwards, add `~/.local/bin` to your PATH:

```sh
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
```

**Requirements:** Linux with bash 4+ (macOS ships bash 3.2, so `brew install bash` first). Plus whatever compilers you want to use.

```sh
sudo apt install build-essential default-jdk python3 nodejs
```

## Options

| Option | What it does |
| --- | --- |
| `-n`, `--no-compile`, `--skip-compile` | Skip compiling and reuse the existing binary |
| `-f`, `--flags "<flags>"` | Extra flags for the compiler (or interpreter) |
| `--clean` | Delete the compiled file and exit |
| `--no-art` | Hide the ASCII-art banner |
| `-l`, `--list` | List supported languages and the commands they use |
| `-h`, `--help` | Show help |
| `-V`, `--version` | Show the version |

Anything after the file name that isn't one of these options is passed to your program.

## Java

Java works the way you'd expect, and the `.class` files always end up beside the `.java` files.

**Packages.** If the file is in the folder its package says, `run` finds the project root by itself:

```
src/com/ex/App.java      ← package com.ex;
src/com/ex/util/Util.java ← package com.ex.util;
```

```sh
run src/com/ex/App.java
# → src/com/ex/App.class and src/com/ex/util/Util.class, then runs com.ex.App
```

Run it from any folder. Anything your file imports is compiled too, next to its own source.

**Several files, no packages.** `Main.java` using `Helper.java` from the same folder works the same way.

**Folder doesn't match the package.** Java can only load a packaged class from a matching folder structure. If you have `package com.ex;` in a lone file in `~/Downloads`, `run` warns you and puts the classes in `~/Downloads/com/ex/` so it still runs. Move the file into a `com/ex/` folder to keep output beside it.

**`--clean`** removes the main class and its nested classes (`App$Inner.class`). Compiled dependencies are left alone.

## Configuration

`~/.config/run/config` (or whatever `$RUN_CONFIG` points to). `install.sh` creates it from [`examples/config`](examples/config).

**Default flags** are applied every time you run that language:

```ini
flags.c   = -Wall -Wextra
flags.cpp = -std=c++20 -Wall
```

`--flags` on the command line is added after these.

**Add or override a language** with one line: `ext | label | compile command | artifact | run command`

```ini
# interpreted: leave compile command and artifact empty
fish | Fish | | | fish {file}

# compiled
d | D · dmd | dmd {file} -of={art} {flags} | {dir}/{name} | {art}

# use clang instead of gcc
c | C · clang | clang {file} -o {art} {flags} -lm | {dir}/{name} | {art}
```

| Placeholder | Meaning |
| --- | --- |
| `{file}` | full path of the source file |
| `{dir}` | the folder it's in |
| `{name}` | file name without extension |
| `{art}` | the compiled output (the "artifact" column) |
| `{flags}` | default flags plus `--flags` |
| `{root}` | source root: same as `{dir}`, except for Java packages |
| `{main}` | main class: same as `{name}`, except for Java packages (`com.ex.App`) |
| `{pkgpath}` | Java package as a path (`com/ex/`), empty otherwise |

Program arguments are appended to the run command automatically. Paths with spaces are handled correctly.

## Notes and limitations

- Java: the public class must match the file name. `run` tells you if not.
- The terminal width is read once at startup.
- TypeScript uses [`tsx`](https://tsx.is) (`npm i -g tsx`).
