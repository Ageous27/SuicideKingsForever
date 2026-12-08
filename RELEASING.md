# Releasing

Pushing a tag such as `v0.4.2` builds `SuicideKingsForever-0.4.2.zip`, attaches it to the GitHub release, and uploads that zip to CurseForge project 1778606.

The zip has one top-level `SuicideKingsForever/` folder. Lua, TOC, and Markdown files use Windows line endings. `tests/`, `images/`, `docs/`, and dotfiles such as `.github/` are left out. `README.md` and `sample-roster.csv` are included.

## One-time setup

1. Create a CurseForge API token at https://authors.curseforge.com/#/settings/api-tokens
2. In this repository, open Settings, then Secrets and variables, then Actions, and add a repository secret named `CF_API_KEY` with that token.

No other secrets are required. GitHub uses the workflow's built-in `GITHUB_TOKEN`.

## Cut a release

1. Set `## Version:` in `SuicideKingsForever.toc`, `SuicideKingsForever_Camelot.toc`, and `SuicideKingsForever_Mainline.toc` to the version without a `v`, for example `0.4.2`. Commit that change. The workflow refuses the tag if those three lines do not match.
2. Publish the notes and the tag. Either way works:
   - On GitHub, create a release named `0.4.2` with the tag `v0.4.2`. The release notes are the CurseForge changelog, and the workflow attaches the zip.
   - Or create an annotated tag whose message is the changelog, and push it. The workflow creates the GitHub release named `0.4.2` and uses that message as the notes.

```sh
git tag -a v0.4.2 -m "Raiders who have Gargul and do not have SKF get Gargul's roll window."
git push origin v0.4.2
```

A lightweight tag with no GitHub release falls back to that commit's message.

To package a tag that is already on the remote, run the Release workflow from the Actions tab and enter the tag, for example `v0.4.2`.

Tags whose names contain `alpha` or `beta` are uploaded as that CurseForge release type. Anything else, including `v0.4.2`, is a Release. A CurseForge upload cannot be replaced in place: running the workflow again adds another file.

## Game version

`## Interface: 16001` is WoW Forever. The packager turns that interface number into CurseForge game version `1.60.1` on the Forever game (version type 88568): the leading digits are `1`, the next two are `60`, and the last two are `01`.

The workflow does not pass a game-version override, so a later interface bump follows the same rule. To force the version anyway, add `-g 1.60.1` to the packager arguments in `.github/workflows/release.yml`. Versions `1.60` through `1.69` are Forever. The default packager filename would end in `-forever`; the workflow sets the name to `SuicideKingsForever-<version>.zip` instead.
