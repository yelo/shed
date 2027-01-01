# Releasing Shed

Shed uses [Release Please](https://github.com/googleapis/release-please) to
prepare a release pull request from Conventional Commits merged into `main`.

## Release flow

1. Squash-merge change pull requests with a Conventional Commit title:
   `feat:` requests a feature release, `fix:` requests a patch release, and
   `!` marks a breaking change. This keeps one changelog entry per pull
   request. Documentation-only and chore commits do not request a release.
2. The `release-please` workflow opens or updates a release pull request with
   the generated `CHANGELOG.md` and version updates.
3. Review and merge the release pull request. Release Please then creates the
   matching `vX.Y.Z` tag and GitHub Release. The workflow attaches a
   `Shed-X.Y.Z.zip` containing only the `Shed/` addon folder.
4. CurseForge's automatic packager can build from the same tag. The root
   `.pkgmeta` moves the repository's `Shed/` source folder into the `Shed/`
   package root and excludes repository docs, tests, artwork, and release
   configuration.

The first release is bootstrapped at `0.1.0` from the initial addon feature
commit. Later releases follow the Conventional Commit version bump rules.
Release Please updates `version.txt` and the `## Version` field in
`Shed/Shed_Camelot.toc` together.

## GitHub Actions setting

In **Settings → Actions → General**, allow GitHub Actions to create and approve
pull requests. The workflow already grants the required `contents`, `issues`,
and `pull-requests` permissions through `GITHUB_TOKEN`.

To enable CurseForge automatic packaging, connect the CurseForge project to
this GitHub repository and configure its packaging webhook. The GitHub Release
archive is also addon-only for direct downloads.
