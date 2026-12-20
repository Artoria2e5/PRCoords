# CONTRIBUTING to PRCoords

## Commit messages

* Commit messages should be scoped. The scope should be the name of the directory or port being affected.
* Commit messages should be written in the imperative mood. "Do stuff", not "Did stuff" or "Does stuff".
* AI assistance is allowed and should be indicated by `Co-authored-by: Model (effort level) <noreply@vendor.com>`.

## Releases and tags

There are two main forms of tags:
* Date tags. Because semvers necessarily diverge among ports, we only try to tag the date.
* Language-necessitated tags. These are tags that are necessary for a specific language or port.
  * `go/vX.Y.Z` for the Go module in `go/`.
  * `vX.Y.Z` for Swift.

Racket has its own release magick. See `racket/README.md`.