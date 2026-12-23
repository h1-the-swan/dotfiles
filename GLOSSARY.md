# Dotfiles

Personal shell, editor, tmux and git configuration, shared across machines that differ in operating system, installed tools and access rights.

## Language

**Main machine**:
A machine the owner works from, with zsh as its login shell.
_Avoid_: Workstation, desktop, primary

**Guest machine**:
A machine the owner only visits, using whatever shell is already there, usually bash.
_Avoid_: Server, remote

**Shared shell files**:
Tracked shell settings that both zsh and bash load.
_Avoid_: Common config, core

**Local settings**:
Private or machine-specific settings that are never committed.
_Avoid_: Overrides, secrets file

**Default Claude account**:
The Claude account used in every folder that the Claude account map doesn't give to another one. "Default account" is fine where the text is already about Claude accounts.
_Avoid_: Personal account, main account

**Work Claude account**:
The Claude account used in work folders. "Work account" is fine where the text is already about Claude accounts.
_Avoid_: Second account, company account

**Claude account map**:
The private list of which folders belong to which Claude account. "Account map" is fine where the text is already about Claude accounts.
_Avoid_: Routing table, config map
