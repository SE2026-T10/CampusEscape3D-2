# Build and Release

This page covers how Campus Escape 3D is validated, tested and built, both locally and by GitHub Actions, and how to make a release.

The current directory layout is documented in [Working on a map](architecture/MAP_LAYOUT.md). Runtime code is under `shared/`, `features/` and `maps/`. Validation also checks resource paths and the map-specific HUD contract. Export excludes test/tool/docs folders within maps and the template workspace.

## What's pinned

| Thing | Value | Where |
|---|---|---|
| Godot | 4.7.2 stable, official build | `GODOT_VERSION` in `.github/workflows/build.yml`; checked by `tools/ci/validate.sh` and `tests/test_scene.gd` |
| Godot download | `Godot_v4.7.2-stable_linux.x86_64.zip` from `github.com/godotengine/godot-builds` releases, checked against the release's `SHA512-SUMS.txt` | `tools/ci/setup_godot.sh` |
| Export templates | `Godot_v4.7.2-stable_export_templates.tpz` from the same release, same checksum check; the requested Windows x64 or single-threaded Web templates are kept | `tools/ci/setup_godot.sh` |
| Export preset | "Windows Desktop": x86_64, release, `.pck` next to the `.exe`; root/map tests and tools, map docs, templates and CI logs excluded | `export_presets.cfg` |
| Game version | `application/config/version` (now `2.1.0`), with the preset's file and product versions at `2.1.0.0` | `project.godot`, `export_presets.cfg`; checked by `tools/ci/validate.sh` |
| CI runner | `ubuntu-24.04` | workflow |

No secrets are needed or stored. The release step uses the workflow's own short-lived `GITHUB_TOKEN`.

## The steps (the same locally and in CI)

| Script | What it does | Fails when |
|---|---|---|
| `tools/ci/setup_godot.sh` | downloads Godot and the export templates, verifies their SHA-512 checksums, installs the templates; prints the Godot path | a download fails or a checksum doesn't match |
| `tools/ci/validate.sh` | checks the exact Godot version, imports the project, compiles every script, validates map paths and the HUD integration contract, then checks version numbers | wrong Godot; import/compile/path/contract errors; versions don't match |
| `tools/ci/run_tests.sh` | runs the full test suite (`tests/test_scene.tscn`), the game-flow run (`tools/qa_flow.gd`) and the map-selection run (`tools/map_flow.gd`), both with real scene changes, headless; then the Expanded Library drift check (`maps/library/tools/rebuild_level.py --check`: the saved level scene and navmesh must equal a rebuild from source) | the suite doesn't exit 0 or print "All tests passed"; any script error; a flow run doesn't pass; any error or warning in the map-selection run; the saved level differs from its rebuild |
| `tools/ci/export_windows.sh` | builds the Windows x64 ZIP containing the executable, game pack and `README.txt` | export fails, executable or resources are missing, or the pack check fails |
| `tools/ci/export_web.sh` | exports the single-threaded Web build to `build/web/` and checks the pack | export or pack validation fails |

Both exporters run [check_pack.gd](../tools/ci/check_pack.gd) in an empty directory. It loads the menu, all six maps and both guard-free variants from the exported pack and checks for development files.

Logs go to `ci-logs/`, and the build goes to `build/` and `dist/`. Git ignores all three folders.

### Run it locally (Linux, or WSL on Windows)

```
export GODOT="$(bash tools/ci/setup_godot.sh | tail -n 1)"   # or point GODOT at your own Godot 4.7.2
bash tools/ci/validate.sh
bash tools/ci/run_tests.sh
bash tools/ci/export_windows.sh
```

### Build from the Godot editor (Windows)

1. **Install the export templates:** Editor → Manage Export Templates → Download and Install, for 4.7.2.
2. **Export:** Project → Export → **Windows Desktop** → Export Project → `build/CampusEscape3D.exe`, with **Export With Debug** unticked.
3. **Ship:** `build/` then holds `CampusEscape3D.exe` and `CampusEscape3D.pck`. Ship both together.

## GitHub Actions (`.github/workflows/build.yml`)

| Event | What runs |
|---|---|
| PR into `main` | **Validate and test**, then **Export Windows x64** and **Export Web**. Neither build is published to players. |
| Push or manual run on `main` | Same checks as the PR. **Deploy Web to GitHub Pages** depends on the Web export and can finish before Windows. |
| Push or PR to `Development` or `twp`, or manual run on another branch | **Validate and test**, then **Export Windows x64**. |
| Push of a version tag `vX.Y.Z` | **Validate and test**, **Export Windows x64**, then **GitHub Release** with the Windows ZIP and `docs/release-notes/vX.Y.Z.md`. Pages stays on the build from `main`. |

Both export jobs require passing validation and tests. Check the two exports and the Pages deployment on the same `main` commit before tagging.

**Downloading a build:** open the workflow run on GitHub → **Artifacts** → `CampusEscape3D-<version>-windows-x64`. It is kept for 30 days. Test and export logs are attached as `test-logs` and `export-logs`.

**Speed:** the Godot download (about 60 MB) and the Windows templates are cached between runs. The first run downloads the full 1.3 GB template archive once.

## Web and GitHub Pages

The `Web` preset produces `build/web/index.html` and its companion files. It uses the Compatibility renderer and the single-threaded Web template. The same menu and playable maps ship in the Web pack.

For a local browser check, open **Project → Export → Web** in Godot with the 4.7.2 export templates installed. Use the editor's **Run in Browser** button, or export to `build/web/index.html` and serve that folder over HTTP. For example, from the repository root run `python -m http.server --bind 127.0.0.1 --directory build/web 8060` and open `http://127.0.0.1:8060/`. Test with a desktop browser and a keyboard and mouse.

In GitHub, a maintainer or admin sets **Settings → Pages → Build and deployment → Source** to **GitHub Actions** once. Pull requests targeting `main` run the Web export and pack check after tests pass. Pushes and manual workflow runs on `main` also publish the validated build. Use the URL shown by the **Deploy Web to GitHub Pages** job to verify the public game in a private browser window. [GitHub Pages setup](https://docs.github.com/en/pages/getting-started-with-github-pages/configuring-a-publishing-source-for-your-github-pages-site)

## Release process

For **v2.1.0**, see the [QA report](qa/phase-4-5/REPORT.md) for the builds tested and the remaining gameplay checks. Verify the packaged game on the target platform alongside the automated checks.

1. Create a release branch from the approved `origin/main` commit. Check that the tag and release do not already exist.
2. Set `config/version="2.1.0"` in `project.godot`. Set both `application/file_version` and `application/product_version` to `2.1.0.0` in `export_presets.cfg`.
3. Add [the release notes](release-notes/v2.1.0.md) and the Pages link. Open a pull request into `main`. Wait for review and passing Windows and Web checks before merging.
4. Record the full commit SHA after merge. Wait for all required jobs on that exact `main` commit, including the Pages deployment. Match the deployment URL to the link in the notes. If the branch advances, review the additional changes before selecting a new commit.
5. Set `RELEASE_SHA` to the full SHA from step 4. Push only the annotated release tag.

   ```sh
   git tag -a v2.1.0 "${RELEASE_SHA:?Set RELEASE_SHA to the verified main commit}" -m "Campus Escape 3D v2.1.0"
   git push origin refs/tags/v2.1.0
   ```

6. Wait for the tag workflow. It verifies the version, reruns tests, exports Windows and publishes the release automatically. Check the tag target, release notes and Pages link.
7. Inspect `CampusEscape3D-2.1.0-windows-x64.zip`. It must contain `CampusEscape3D.exe`, `CampusEscape3D.pck` and `README.txt` in the same directory. Match the version and commit in `README.txt` to the tag. Record the PR, CI runs, release and Pages URLs.

The release is reproducible from the tag:
- the same Godot build and templates (checked by checksum);
- the same scripts, run by the same pipeline.

The `.exe` and `.pck` aren't byte-for-byte identical between builds, because the pack records file times. The game they contain is the same.

### Recovery

If a required job fails before tagging, stop and inspect the logs. Retry transient failures on the same commit. Send fixes through review and CI again. After pushing a tag, check for a partially created release before retrying. Keep published tags fixed and use a new patch version for corrections.

A rollback on Pages requires a reviewed change on `main` and a successful deployment. Publishing a Windows patch alone does not change Pages.

## Historical release instructions

The following sections describe earlier releases and their original branch conventions.

## Release 1.1.0: both maps

The project is at version `1.1.0` (the Expanded Library added to the tutorial), and the release notes are in `docs/release-notes/v1.1.0.md`. The release check is in `maps/library/docs/phase-7-release.md`.

To publish (the maintainer; nothing here pushes on its own):
1. Commit the release changes on `Development` and push.
2. Wait for the **Build** workflow to pass on that commit, then download the artifact `CampusEscape3D-1.1.0-windows-x64` and run the Windows checks still open in `maps/library/docs/phase-7-release.md` (launch, both maps, the benchmark).
3. Tag the commit:
   ```
   git tag -a v1.1.0 -m "Campus Escape 3D 1.1.0 (Expanded Library)"
   git push origin v1.1.0
   ```

`v1.0.0` was never pushed as a tag. To publish it as well, tag the MVP commit `15b3ebf` (`git tag -a v1.0.0 15b3ebf -m "Campus Escape 3D 1.0.0 (MVP)"`). Its tag build checks out that commit, so it builds the MVP as it was.

## MVP release: v1.0.0

The MVP was version `1.0.0`, with release notes in `docs/release-notes/v1.0.0.md`.

To publish:
1. Commit and push to `Development`.
2. Wait for the **Build** workflow to pass on that commit.
3. Tag the commit:
   ```
   git tag -a v1.0.0 -m "Campus Escape 3D 1.0.0 (MVP)"
   git push origin v1.0.0
   ```

The tag build runs every check again and publishes the GitHub Release with the Windows zip.
