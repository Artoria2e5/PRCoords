# prcoords

People's Rectified Coordinates (PRCoords) is a cross-language implementation of
"public secret" Chinese coordinate obfuscation methods including GCJ-02 and
BD-09, along with general deobfuscation methods previously established in
ChinaMapShift, eviltransform, and geoChina.

This directory is the Typed Racket port, packaged as the `prcoords` collection:

    raco pkg install prcoords

The full README, the other language ports and the test vectors live in the
repository: https://github.com/Artoria2e5/PRCoords

## Release procedure

Due to https://github.com/racket/racket/issues/5701 we currently have to make a
special branch for each release.
At a commit, perform:

```bash
OLD_BRANCH=$(git rev-parse racket)
CURR_TREE=$(git rev-parse HEAD:racket)
RACKET=${RACKET:-racket}
VER=$(cd racket && "$RACKET" -e '(require setup/getinfo) (displayln ((get-info/full ".") '\''version))')
NEW_BRANCH=$(git commit-tree -m "$VER" -p "$OLD_BRANCH" "$CURR_TREE")
git branch -f racket "$NEW_BRANCH"
git push origin racket --force
git push gitee racket --force
```
