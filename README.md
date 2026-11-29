# undergrounddemo

Test bed for **Underground**, a semantic diff and merge tool for SysML v2 models. The repository holds the Apollo 11 SysML v2 model with a small branch history that gives Underground something to compare and merge.

## Branches

```
* 18676f6 (main)    Theirs: changes on main
| * dd6decc (feature) Mine: changes on the feature branch
|/
* 7ae1f88          Base
```

| Branch | Role |
| --- | --- |
| `7ae1f88` | **Base**, the common ancestor |
| `main` | **Theirs**, changes made on the target branch |
| `feature` | **Mine**, changes made on the feature branch |

Open a pull request from `feature` into `main` to see the pipeline work.

## Pipeline

[`.github/workflows/underground-diff.yml`](.github/workflows/underground-diff.yml) runs on every pull request:

1. Checks out three copies of the repository into separate folders:
   - `mine/`: the PR head (feature branch)
   - `theirs/`: the tip of the target branch
   - `base/`: the merge base, kept for the planned 3-way conflict detection
2. Downloads `underground-cli.exe` from the private [`danielsiegl/undergrounddiff`](https://github.com/danielsiegl/undergrounddiff/releases) releases.
3. Runs a 2-way semantic diff over all `*.sysml` files: `underground-cli diff --mine=mine --theirs=theirs --review=review.md --group=kind`
4. Posts the review markdown as a PR comment. The comment starts with the marker `<!-- underground-diff-review -->`, so later runs update the same comment instead of adding a new one.
5. Uploads `review.md` as a workflow artifact.

The job runs on `windows-latest` because the release only ships Windows executables. Pull requests from forks are skipped, since they can't read secrets.

### Setup

Both repositories are private, so the default `GITHUB_TOKEN` cannot download the CLI. Add a repository secret:

| Secret | Value |
| --- | --- |
| `UNDERGROUND_TOKEN` | A personal access token that can read the contents of `danielsiegl/undergrounddiff` (fine-grained: *Contents: read*) |

To pin a CLI version, change `UNDERGROUND_VERSION` in the workflow (default `latest`).

## Repository layout

The model lives in `Apollo11Model.sysml` and the folders `Analysis`, `CoSMA`, `Execution`, `Function`, `Logical`, `Operation`, `Program`, `Purpose`, `Requirements` and `Technical`. `scripts/` holds helpers.
