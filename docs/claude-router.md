# Claude account router

The router lets one user run Claude Code with two accounts, such as a personal
one and one for work, and picks the account from the folder Claude starts in.
Both accounts can run at the same time, in different terminals or VS Code chats.

- `~/.claude` stays the config folder of the **default Claude account**.
- `~/.claude-work` is the config folder of the **work Claude account**. It shares
  settings, skills, plugins and similar with `~/.claude` through links. Sign-ins,
  conversations and MCP servers stay separate.
- The **Claude account map**, `~/.config/claude-accounts.map`, is a private file
  that says which folders use the work account.

Before a session starts, the router asks Claude who is signed in. If that isn't
who the map expects, Claude doesn't start. A status line shows which account a
session bills, and warns about sessions that started without the router.

It builds on Claude Code's documented way to
[stay signed in to multiple accounts](https://code.claude.com/docs/en/authentication#log-in-with-multiple-accounts),
which is to give each one its own config folder.

This is an unofficial tool, not made or supported by Anthropic. It sends each
folder's usage to the account it belongs to. It isn't a way to rotate accounts
around usage limits.

## Requirements

- Linux, WSL or macOS, with bash 3.2 or later.
- Python 3 at `/usr/bin/python3`. On a Mac it comes with Apple's command line
  tools: `xcode-select --install`.
- The `claude` command.
- The shell settings from this repo, which define the `claude` function. Without
  them, add this to the shell's startup file:

  ```sh
  claude() { "$HOME/.local/bin/claude-router" claude "$@"; }
  ```

The tests run on Linux and macOS with a fake `claude`. Real sign-ins and VS Code
haven't been tested on a Mac yet. Claude Code keeps sign-ins in the Keychain
there, under a name that depends on the exact path of the config folder. The
router always passes the same spelling of that path, so sign in through the
router, as below, instead of setting `CLAUDE_CONFIG_DIR` by hand.

## Set up

1. **Check the default account.** `claude auth status` should show the account
   you want in every folder that isn't for work.

2. **Turn off other account switchers.** A tool that copies logins in and out of
   `~/.claude` will conflict with the router. If you use the
   [Claude Code Manager](https://github.com/vishalguptax/claude-code-manager)
   extension for VS Code, stop using its Switch Account command, which changes
   the login in `~/.claude`. If you turned on its optional live quota, turn that
   off too, because it could put back the status line you had before the router.
   Version 2.22.0 has no button for this, so do it by hand:

   - Delete `statusline-inner.json`, `statusline-tap.js` and `statusline.json` from
     `~/.claude/.claude-manager`. If you had a status line before live quota, first
     copy its command from `priorCommand` in `statusline-inner.json`.
   - In `~/.claude/settings.json`, remove the `statusLine` entry that runs
     `statusline-tap.js`, or put your earlier command back in it.

   The rest of the extension can stay.

3. **Run the installer.**

   ```sh
   ~/.dotfiles/install-claude-router
   ```

   It links the scripts into `~/.local/bin`, creates `~/.claude-work`, backs up
   `~/.claude/settings.json` and adds the status line and startup notice to it.
   A status line of your own is left alone. It can be run again at any time.

4. **Write the map**, `~/.config/claude-accounts.map`, with your own folders and
   addresses:

   ```
   # folder = config folder  who should be signed in
   ~/work  = ~/.claude-work  you@company.example
   default = you@personal.example
   ```

5. **Sign in to the work account.**

   ```sh
   CLAUDE_ACCOUNT=work ~/.local/bin/claude-router claude auth login
   ```

   Then add each account's organization to the map as `org:<orgId>`. These
   commands print it:

   ```sh
   CLAUDE_ACCOUNT=default ~/.local/bin/claude-router claude auth status --json
   CLAUDE_ACCOUNT=work ~/.local/bin/claude-router claude auth status --json
   ```

6. **Open a new shell.** `type claude` should say that it's a function. An alias
   in `~/.shellrc.local` would take its place, so remove any you have there.

7. **Set up VS Code**, if you use its Claude extension. Add this to the user
   settings, or to the remote settings for a WSL or SSH window, with your own
   home folder. Then run **Developer: Reload Window**.

   ```json
   "claudeCode.claudeProcessWrapper": "/home/you/.local/bin/claude-router"
   ```

   With a wrapper set, the extension can't read the integrated terminal's recent
   commands or delete sessions from its list, and new chats start in Manual
   permission mode until you pick another. Its session list shows only the
   default account's sessions. To avoid all this, leave the setting out and use
   `claude` in the integrated terminal for work. VS Code chats then always use
   the default account.

8. **Add MCP servers to the work account.** Servers added for all projects, or
   privately for one project, are stored per account. Run `claude mcp add` in a
   work folder to add them.

## Check that it works

- `~/.local/bin/claude-router --which` prints the account of the current folder
  and who is signed in. Try it in a work folder and in another one.
- Put a wrong address in the map's work line and run `claude` in a work folder.
  It should stop with `claude-router: STOPPED`. `claude auth status` should still
  work there.
- Run `command claude` in a work folder, which skips the router. The status line
  should show "this folder belongs to work" in red.
- Change a setting in a work session. `ls -l ~/.claude-work/settings.json` should
  still show a link. Check this again after Claude Code updates.
- Start a background session in a work folder with `claude --bg`, and open it. The
  status line should show the work account.
- In a VS Code chat in a work folder, ask Claude to run `echo $CLAUDE_CONFIG_DIR`.
  It should print the path of `~/.claude-work`. In other folders it prints an
  empty line.

## The account map

- Each line gives a folder and the config folder Claude uses there. A rule also
  covers everything inside the folder, and the closest rule wins.
- Links are followed first, so a folder's real location decides. A link inside a
  work folder that leads somewhere else doesn't use the work account, unless the
  map also lists the place it leads to.
- `default` covers every other folder, and always uses `~/.claude`.
- After the config folder comes who should be signed in: an email address,
  `org:<orgId>`, or both. All of them have to match. An address can use `*`, as
  in `*@company.example`, and case doesn't matter. The organization is the
  stronger check, because one address can belong to several. A line that names
  nobody isn't checked. Without a `default` line, neither is the default account.
- `#` starts a comment. Paths start with `/` or `~/`, and can't contain spaces,
  `#` or `..`.
- If the map is missing or empty, or a line can't be read, Claude doesn't start, and the
  message names the line.

Each account has a label. It's `default` for `~/.claude`, and the config folder's
name without `.claude-` for any other, so `~/.claude-work` is `work`.

The map holds addresses and organization IDs, so keep it out of public repos.

## Use the other account on purpose

```sh
CLAUDE_ACCOUNT=default claude   # the default account, whatever the folder
CLAUDE_ACCOUNT=work claude      # the work account, whatever the folder
```

- The sign-in is still checked, against every rule for that account.
- The status line shows a yellow note, or a red one if the session isn't using
  the account that `CLAUDE_ACCOUNT` names.
- A conversation is saved with the account that ran it. Resume it with the same
  `CLAUDE_ACCOUNT`.
- Any `claude` started from inside the session uses the same account.
- In VS Code, `CLAUDE_ACCOUNT` in `claudeCode.environmentVariables` would apply
  to every chat in every folder. Use a terminal instead.
- Consider where the data goes. The default account in a work folder sends work
  code under your own account and its privacy settings, and the work account
  elsewhere sends personal files to your employer's organization.

`command claude` starts Claude with no router and no check.

## Reference

| Command | What it does |
| ------- | ------------ |
| `claude-router --which` | Prints the account this folder uses and who is signed in. |
| `claude-router --resolve [DIR]` | Prints the label, the config folder and who should be signed in for `DIR`, then the same for `CLAUDE_ACCOUNT` if it's set. Doesn't check the sign-in. |
| `claude-account-status --notice` | Prints the startup notice, as JSON for a Claude Code hook. |

`claude auth`, `claude update`, and `--version` or `--help` on their own skip the
sign-in check, so that `claude auth login` can fix a wrong sign-in. They still
use the folder's account.

The router sets or clears `CLAUDE_CONFIG_DIR`, and clears
`CLAUDE_SECURESTORAGE_CONFIG_DIR`, because either one could make Claude use
another account's login.

| Variable | Effect |
| -------- | ------ |
| `CLAUDE_ACCOUNT` | Picks an account by its label. |
| `CLAUDE_ACCOUNT_MAP` | Uses another map file. |
| `CLAUDE_ROUTER_TIMEOUT` | How many seconds to wait for `claude auth status`. The default is 20. |

| Red warning in the status line | What to do |
| ------------------------------ | ---------- |
| "this folder belongs to …" | The session started without the router and bills the wrong account. Start it again with `claude`. |
| "CLAUDE_ACCOUNT=…, but this session uses …" | Start the session again through the router. |
| "this session should use …" | Another account is signed in, or a variable overrides the sign-in. Run `claude auth login` or unset the variable, then start again. |
| "ANTHROPIC_BASE_URL sends requests to …" | Unset the variable, unless you use that server on purpose. |
| "no longer linked to ~/.claude: …" | Claude replaced a link with its own file. Copy its changes to the file in `~/.claude`, delete it, and run `install-claude-router` again. |
| A message about the map | Fix the line it names. |

If a VS Code chat won't start, run `claude-router --which` in a terminal in that
folder. The chat panel may not show the router's message.

## Limits

- **The accounts aren't isolated.** Both run as the same user, so a session of
  either one can read the other's files and edit the router or the map. The
  router prevents mistakes. Real separation needs another user, a container or
  another machine.
- **Shared files go to both accounts.** The content of `CLAUDE.md`, skills, agents
  and agent memory is sent to whichever account a session uses.
- **Project settings load after the check.** A repo's `.claude/settings.json` can
  set an API key or an `apiKeyHelper`. Claude's workspace trust prompt guards
  against that, but Claude skips the prompt with `-p` and when its output isn't a
  terminal. The router can't see a key that a project sets.
- **The status line doesn't show every override.** It shows API keys, tokens,
  named profiles and cloud providers that are set in the environment. Other
  things that
  [take priority over a login](https://code.claude.com/docs/en/authentication#authentication-precedence),
  such as an `apiKeyHelper`, don't appear there.
- **A gateway doesn't stop Claude.** `ANTHROPIC_BASE_URL` can send requests to
  another server. Some people want that, so the router starts Claude and the
  status line shows a red warning.
- **It's meant for claude.ai accounts.** An email address in the map only matches
  a claude.ai sign-in. Claude Code stores a Claude Console sign-in without an API
  key outside the config folder, so separate folders don't keep two of those
  apart.
- **A background session uses the account it was started from.** In Claude Code
  2.1.357 on Linux, `claude --bg` in a work folder used the work account. Each
  account has its own background service, so starting a session for a work folder
  from the agents view of the default account probably uses the default account.
  That hasn't been tested. Start background sessions from the folder they're for.
- **The check runs before the trust prompt.** The router runs `claude auth status`
  in the folder Claude starts in. In Claude Code 2.1.357 on Linux, that didn't
  run a project's `apiKeyHelper` or hooks. Later versions could differ.
- **Signing in during a session doesn't stop it.** If nobody is signed in, Claude
  starts and says who should sign in. If the wrong account signs in then, or
  later with `/login`, the status line turns red, and the next start stops.
- **Updates to Claude Code can break this.** The likeliest causes are Claude
  replacing links with files, new ways to start sessions that skip the router,
  and changes to the output of `claude auth status`. In the last case the router
  refuses to start Claude.

## Undo

1. Close every work session.
2. Remove `claudeProcessWrapper` from the VS Code settings.
3. In `~/.claude/settings.json`, remove the `statusLine` and the `SessionStart`
   hook that run `claude-account-status`.
4. Delete `~/.local/bin/claude-router`, `~/.local/bin/claude-account-status`,
   `~/.config/claude-accounts.map` and `~/.claude-work/.shared-links`, then open a
   new shell. While the map or `.shared-links` is left, `claude` in a new shell
   stops and says that the router is missing.
5. To remove the work account too, first copy `~/.claude-work/projects` if you
   want its conversations. Then sign out and delete the folder:

   ```sh
   CLAUDE_CONFIG_DIR="$(cd -P ~/.claude-work && pwd)" command claude auth logout
   rm -rf ~/.claude-work
   ```

   This leaves the shared files in `~/.claude` alone. Don't delete a linked folder
   with a slash at the end, as in `rm -rf ~/.claude-work/plugins/`, because that
   empties the shared one.
