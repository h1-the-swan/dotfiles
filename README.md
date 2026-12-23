# dotfiles

My shell, editor, tmux and git configuration. It works on Linux, WSL and macOS,
including machines where I have no `sudo` and only bash is available.

## Set up a machine

```sh
git clone https://github.com/h1-the-swan/dotfiles.git ~/.dotfiles
~/.dotfiles/install
```

The checkout can be in any folder. `install` needs only git and bash, and it can
be run again at any time. It:

- links the zsh, Vim and tmux config and the global git ignore file into the
  home folder
- adds one line to `~/.bashrc` that loads the bash settings
- adds one line to the top of `~/.gitconfig` that includes the shared git
  settings, or to `~/.config/git/config` on a machine that uses that file
- creates a `~/.bash_profile` that loads `~/.bashrc`, if bash has no login file
- moves any existing `~/.vim` folder to a backup, so its plugins stop loading
- backs up any other file it replaces or edits, including `~/.gitignore`. Backups
  are named `<name>.backup.<date and time>`.

It doesn't change the login shell. To use zsh by default, run
`chsh -s "$(command -v zsh)"`.

If git has no name and email yet, `install` prints the commands that set them.

To undo it, delete the links, remove the lines ending in
`# added by dotfiles install` from `~/.bashrc` and the git config, and rename the
backups to their original names.

### Optional tools

```sh
~/.dotfiles/install-tools
```

This installs zsh, zsh-autosuggestions, fzf, zoxide, tmux, Vim and git with apt
(using `sudo`) or Homebrew. The config works without them, and each feature
turns on once its tool is installed.

### Claude accounts

```sh
~/.dotfiles/install-claude-router
```

This lets one machine use two Claude Code accounts and picks the account from
the folder Claude starts in. It's separate from `install`, which doesn't touch
Claude. See [docs/claude-router.md](docs/claude-router.md).

## Update

Run `git pull` in the checkout, then `reload!` in open shells. If the pull adds a
new config file, run `install` again to link it.

### Moving over from the old layout

Machines set up before the redesign have links to `*.symlink` files that no
longer exist. Run the installer straight after pulling, because new shells have
no config in between:

```sh
cd ~/.dotfiles && git pull && ./install
```

This removes the dead links, moves an old `~/.vim` folder to a backup, and turns
`~/.gitconfig` into a private file that keeps your name, email and credential
helper. Other settings from the old git config, such as commit signing, are only
in its backup, and `install` lists their names. Move
anything you need from `~/.localrc`, `~/.config_vars.zsh`,
`~/.anaconda_path.zsh` and `~/.tex_path.zsh` to `~/.shellrc.local`.

## Private and machine-specific settings

These files are never committed:

- `~/.shellrc.local` is loaded last by both shells, so it can override anything.
- `~/.config/claude-accounts.map` says which folders use which Claude account.
- `~/.gitconfig` holds the git identity and whatever `git config --global`
  writes. Its settings win over the shared ones.

## What's here

| Folder  | Contents |
| ------- | -------- |
| `shell` | Settings that both zsh and bash load, starting from `init.sh`. `linux.sh` and `mac.sh` are for one system only. |
| `zsh`   | The main shell: options, completion, keys, prompt and optional tools, loaded in order by `zshrc`. |
| `bash`  | A smaller setup for machines without zsh. |
| `git`   | Shared git settings and the global ignore file. |
| `tmux`  | tmux config. |
| `vim`   | Vim config and colour theme. |
| `claude` | The router that picks a Claude account for each folder, and its status line. |
| `test`  | Tests. |

zsh uses vi keys at the prompt, and Ctrl-D doesn't close the shell. Type `exit`.

Some commands worth knowing:

- `c <project>` goes to a folder in `~/code`. Tab completes the name. Set
  `PROJECTS` in `~/.shellrc.local` to use a different folder.
- `extract <file>` unpacks most kinds of archive.
- `tunnel <port> <host>` reaches a port on another machine at the same local
  port.
- `pubkey` copies my SSH public key, or prints it if there's no clipboard.
- `lastlog` opens the newest `.log` file in the current folder.
- `reload!` loads the shell config again.
- `z <name>` jumps to a folder I visit often (needs zoxide).

## Tests

```sh
test/run
```

This installs into throwaway home folders and drives real shells, git, tmux and
Vim there. Checks are skipped when the program they need is missing. With Docker,
it also tests a machine that has only git and bash 3.2. GitHub Actions runs the
same script on Ubuntu and macOS.

## Credit

This began as a fork of [Zach Holman's dotfiles](https://github.com/holman/dotfiles)
and still uses parts of it, under the [MIT licence](LICENSE.md). The prompt's format comes from
[Ehren Murdick's config](https://github.com/ehrenmurdick/config). The Vim theme is
Tomorrow Night, with [its own licence](vim/colors/LICENSE-tomorrow-theme.md).
