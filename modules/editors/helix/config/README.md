# Helix

`hx` is steelix, Helix built from its Steel plugin branch. nixpkgs packages it
until the branch merges upstream. Plugins and keybindings are written in Steel,
a Scheme. Normal mode uses vim motions from
[vim.hx](https://github.com/mattwparas/vim.hx), and Space opens a leader menu.

Start it from the project's development shell:

```fish
devenv shell -- hx .
```

The project shell supplies language servers and formatters through `PATH`.
A server that isn't on `PATH` doesn't start. When a language's formatter is
missing, saving uses the language server's formatting instead.

## Files

| File | Source |
| --- | --- |
| `config.toml` | `_settings.nix`, rendered at build time |
| `languages.toml` | `_languages.nix`, rendered at build time |
| `init.scm` | Loads the plugins, sets their colours from the theme, and binds the keys below |
| `autoread.scm` | Reloads buffers whose file changed on disk |
| `helix.scm` | Typed commands for `init.scm` to bind. It's empty for now |
| `themes/reactive.toml` | `_theme.nix` rendered with the wallpaper palette |

Plugin sources are pinned in `_cogs.nix` and reach Helix through
`STEEL_SEARCH_PATHS`, set by the `hx` wrapper. The wrapper also sets
`STEEL_HOME` to `~/.local/share/steel` unless it's already set. Helix rewrites
its own Steel modules into `$STEEL_HOME/cogs/helix` on every start, and Steel
loads native libraries only from `$STEEL_HOME/native`, where furnish links
scooter.hx's library.

`:config-reload` re-runs `init.scm`, which also picks up a theme regenerated
from a new wallpaper. A repository with both `.helix/init.scm` and
`.helix/helix.scm` replaces these two files while Helix runs in it.

## Plugins

| Plugin | What it does here |
| --- | --- |
| [forest.hx](https://github.com/Ra77a3l3-jar/forest.hx) | File tree docked on the left. It reveals the current file, hides git-ignored files and dotfiles until `i` / `g`, and has a fuzzy filter on `/` |
| [oil.hx](https://github.com/Ra77a3l3-jar/oil.hx) | A directory as an editable buffer: rename, create or delete lines, then `:oil-save` applies them |
| [flash.hx](https://github.com/shybovycha/flash.hx) | Type a few characters, then a one-letter label, to jump anywhere on screen |
| [scooter.hx](https://github.com/thomasschafer/scooter.hx) | Project-wide search and replace with a preview of each match. `C-h` in its window lists its keys |
| [scopeline.hx](https://github.com/Ra77a3l3-jar/scopeline.hx) | Breadcrumbs of the enclosing scopes, under the bufferline |
| [moka.hx](https://github.com/Ra77a3l3-jar/moka.hx) | Statusline (mode, file, branch, diagnostics, language servers, position) and bufferline |
| [notify.hx](https://github.com/chuwy/notify.hx), [glyph.hx](https://github.com/Ra77a3l3-jar/glyph.hx) | Popups and file icons for the plugins above |

The icons need a Nerd Font in the terminal.

`autoread.scm` checks open buffers every second and when the terminal regains
focus. A buffer whose file is newer on disk than Helix's last save reloads,
unless it has unsaved changes.

## Motions

vim.hx adds vim motions in normal mode: `dd`, `cw`, `ciw`, `yy`, `p`, `x`,
`u`, `C-r`, `f`/`t` with `,` and `;`, `0`/`$`/`^`, `{`/`}`, `G`, `V` for
line-wise selection and `>>`/`<<`. Operators take the text objects `w`, `p`,
`f` (function), `c` (comment), `t` (type), `T` (test), `e` (data structure),
`x` (HTML tag) and brackets or quotes, as in `daf` or `ci(`. `v` enters select
mode, where `a` and `i` select the same objects.

Keys vim.hx doesn't bind keep their Helix meaning. `.` repeats the last
insert, so it doesn't repeat `dd` or `x`. Yanks and pastes use the system
clipboard.

## Keys

Submenus in the Space menu show without group names, because this Helix
branch doesn't let a keymap name them.

| Key | Action |
| --- | --- |
| Space Space / Space f f | Find a file in the workspace |
| Space f F | Find a file in the current file's directory |
| Space f g | Search the workspace's contents |
| Space f s / Space f S | Symbols in the file / workspace |
| Space f b | Buffers |
| Space f r | Reopen the last picker |
| Space f h | Command palette |
| Space e | Open or focus the file tree |
| Space E | Helix's file explorer at the current file's directory |
| Space - | Edit the current directory with oil |
| Space s r | Search and replace across the workspace |
| Space b b / Space b d / Space b o | Pick / close / close other buffers |
| H / L | Previous / next buffer |
| Ctrl-h/j/k/l | Move between splits |

| Key | Action |
| --- | --- |
| `gd` / `gD` / `gy` | Definition / declaration / type definition |
| `gr` / `gI` | References / implementations |
| Space c r / Space c a | Rename symbol / code actions |
| Space c f | Format the file |
| Space c s | Symbols in the file |
| Space u h | Toggle inlay hints |
| Space u d | Toggle diagnostics under the cursor line |
| Space u b | Toggle the breadcrumbs |
| Space x x / Space x X | Diagnostics in the workspace / file |
| `s` | Jump with flash; in select mode it extends the selection |
| `S` | Select the enclosing syntax node; repeat to grow it |
| `gcc`, or `gc` in select mode | Toggle comments |
| `gsa` / `gsd` / `gsr` | Add / delete / replace surroundings of the selection |
| `[f` / `]f`, `[C` / `]C` | Previous / next function, class |
| `[h` / `]h` | Previous / next git change |
| Space h v | Pick a changed file |
| Space h r | Reset the git change under the cursor |
| Space d b | Toggle a breakpoint |
| Space d s / Space d c | Start / continue debugging |
| Space d i / Space d o / Space d O | Step into / over / out |
| Space d q | Stop debugging |

In the file tree, `Enter` opens or toggles, `n` creates (end the name with `/`
for a directory), `r` renames, `d` deletes, `Esc` returns to the editor and `q`
closes it.

Debugging uses Helix's experimental debug adapter support and the launch
configurations built into Helix's language list.

## Languages

Saving formats with nixfmt, stylua, ktlint, Ruff, clang-format, Taplo, and
Prettier for Markdown and YAML. Rust formats through rust-analyzer. Java isn't
formatted on save. Nix uses nixd, Python uses Pyright and Ruff, and Kotlin
uses kotlin-lsp. Other languages keep Helix's defaults. Inline diagnostics
show for the cursor line only.
