#lang scribble/manual

@(require (for-label prcoords
                     racket/base))

@title{PRCoords for Racket}
@author{Mingye Wang}

@defmodule[prcoords]

A Typed Racket port of People's Rectified Coordinates: the GCJ-02 and BD-09
obfuscations of Chinese map coordinates, along with the Caijun refinement for
the inverses.

Coordinates are @racket[latlon] structs holding Flonums in degrees. The
transforms are @racket[wgs-gcj], @racket[gcj-wgs], @racket[gcj-bd],
@racket[bd-gcj], @racket[wgs-bd] and @racket[bd-wgs]; each takes an optional
@tt{#:check-china?} keyword, off by default, which leaves points outside China
untouched.  The @tt{-bored} procedures pass that keyword through, check China
once up front when it is true, then run ten rounds of the Caijun fixed-point
refinement; @racket[bored3] runs three fixed rounds.

@defstruct[latlon ([lat Flonum] [lon Flonum])]{A point in degrees.}

@defproc[(latlon-compare [a latlon] [b latlon]) exact-integer?]{
 Returns @racket[-1], @racket[0] or @racket[1] as @racket[a] sorts before,
 equal to or after @racket[b], by latitude then longitude.}

@defproc[(latlon<? [a latlon] [b latlon]) boolean?]{
 True when @racket[a] sorts before @racket[b].}

@defproc[(latlon>? [a latlon] [b latlon]) boolean?]{
 True when @racket[a] sorts after @racket[b].}
