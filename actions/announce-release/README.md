# announce-release

Composite action that announces a GitHub release of a utPLSQL project:

1. posts the release notes to the **Announcements** category of the organization discussions
   (repository `utPLSQL/.github`),
2. optionally publishes a release post on the website (repository `utPLSQL/utPLSQL.github.io`,
   file `docs/announcements/posts/<year>/<date>-[<project>-]version<x.y.z>-released.md`).

The release notes, URL and publish date are read from the GitHub release itself, so the release must already
exist when the action runs. The action runs as a step in the caller's job: it needs no extra job or runner.

## Usage

Add it as a step **after** the step that creates the GitHub release:

```yaml
      - name: Create GitHub Release
        uses: softprops/action-gh-release@v2
        with:
          tag_name: v${{ inputs.release_version }}
          generate_release_notes: true

      - name: Announce release in org discussions and on utplsql.github.io
        uses: utPLSQL/.github/actions/announce-release@v1
        with:
          project-name: utPLSQL-cli
          tag: v${{ inputs.release_version }}
          discussion-token: ${{ secrets.API_TOKEN_GITHUB }}
          site-token: ${{ secrets.API_TOKEN_GITHUB }}
          site-category: utplsql-cli
```

> A release created with the default `GITHUB_TOKEN` does not trigger other workflows (for example `on: release`).
> That is why the action is a step of the release workflow instead of a separate workflow.

## Inputs

| Input                   | Required | Default                    | Description                                                                 |
|-------------------------|----------|----------------------------|-----------------------------------------------------------------------------|
| `project-name`          | yes      |                            | Display name used in titles, e.g. `utPLSQL-cli`                             |
| `tag`                   | yes      |                            | Tag of the release to announce, e.g. `v3.2.6`                               |
| `repository`            | no       | the calling repository     | Repository that owns the release                                            |
| `github-token`          | no       | `github.token`             | Token used to read the release                                              |
| `discussion-token`      | no       |                            | Token allowed to create discussions. When empty, no discussion is posted    |
| `discussion-repository` | no       | `utPLSQL/.github`          | Repository holding the discussions                                          |
| `discussion-category`   | no       | `Announcements`            | Discussion category                                                         |
| `site-token`            | no       |                            | Token with write access to the website. When empty, no website post is made |
| `site-category`         | with `site-token` | | Website category: `utplsql-core`, `utplsql-cli`, `utplsql-maven-plugin`, `utplsql-java-api`, ... |
| `site-repository`       | no       | `utPLSQL/utPLSQL.github.io`| Website repository                                                          |
| `site-branch`           | no       | `main`                     | Website branch to push to                                                   |

Website posts get the categories `releases` and `site-category`. The post file name follows the existing
convention: `utplsql-core` gives `2026-07-10-version3.2.3-released.md`, `utplsql-cli` gives
`2026-09-27-cli-version3.2.1-released.md`. Running the action twice for the same release does not create a second
website post.

## Scripts

The scripts can also be run outside of the action, they are configured with environment variables
(see the header of each script):

* `post_discussion.sh` - creates the discussion,
* `publish_site_post.sh` - creates and pushes the website post,
* `lib.sh` - loads the release data with `gh release view`.

Callers should pin the action to the major version tag (`@v1`). The tag is moved forward for backward-compatible
changes and a new major tag is created for breaking changes.
