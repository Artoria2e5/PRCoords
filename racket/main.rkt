#lang typed/racket

;; People's Rectified Coordinates
;; Dedicated to the Public Domain under CC0
;; https://artoria2e5.github.io/PRCoords/

;; Typed Racket, with every coordinate a Flonum so the checker keeps the
;; arithmetic in unboxed doubles. sin(pi x) and cos(pi x) get their own
;; flonum helpers (flsinpi, flcospi); the GCJ polynomials below are phrased
;; in them, since their arguments are literally integer or rational
;; multiples of pi.

(require racket/flonum)

(provide latlon latlon? latlon-lat latlon-lon
         latlon-compare latlon<? latlon>?
         in-china?
         wgs-gcj gcj-wgs
         gcj-bd bd-gcj wgs-bd bd-wgs
         gcj-wgs-bored bd-gcj-bored bd-wgs-bored
         bored3
         dcoord dcoord-abs dist)

;; A point in degrees.
(struct latlon ([lat : Flonum] [lon : Flonum])
  #:transparent
  #:property prop:custom-write
  (lambda (v out mode)
    (fprintf out "(latlon ~s ~s)" (latlon-lat v) (latlon-lon v))))

;; Three-way comparison, latitude first then longitude, like the C++ port.
(: latlon-compare (-> latlon latlon Integer))
(define (latlon-compare a b)
  (cond
    [(fl< (latlon-lat a) (latlon-lat b)) -1]
    [(fl> (latlon-lat a) (latlon-lat b)) 1]
    [(fl< (latlon-lon a) (latlon-lon b)) -1]
    [(fl> (latlon-lon a) (latlon-lon b)) 1]
    [else 0]))

(: latlon<? (-> latlon latlon Boolean))
(define (latlon<? a b) (negative? (latlon-compare a b)))

(: latlon>? (-> latlon latlon Boolean))
(define (latlon>? a b) (positive? (latlon-compare a b)))

;; Krasovsky 1940, the ellipsoid GCJ-02 pretends to use.
(: gcj-a Flonum)
(define gcj-a 6378245.0)
(: gcj-ee Flonum)
(define gcj-ee 0.00669342162296594323) ; f = 1/298.3

;; Baidu's artificial deviations.
(: bd-dlat Flonum)
(define bd-dlat 0.0060)
(: bd-dlon Flonum)
(define bd-dlon 0.0065)

;; Stop refining once the offset is below this many degrees.
(: prc-eps Flonum)
(define prc-eps 1e-5)

;; Mean Earth radius, for `dist`.
(: earth-r Flonum)
(define earth-r 6371000.0)

(: flsinpi (-> Flonum Flonum))
(define (flsinpi x) (flsin (* pi x)))

(: flcospi (-> Flonum Flonum))
(define (flcospi x) (flcos (* pi x)))

;; Racket only ships the 1-argument flatan, so atan2 needs the coercion.
(: flatan2 (-> Flonum Flonum Flonum))
(define (flatan2 y x) (real->double-flonum (atan y x)))

(: d2r (-> Flonum Flonum))
(define (d2r d) (* d (/ pi 180.0)))

(: dcoord (-> latlon latlon latlon))
(define (dcoord a b)
  (latlon (- (latlon-lat a) (latlon-lat b))
          (- (latlon-lon a) (latlon-lon b))))

(: dcoord-abs (-> latlon latlon Flonum))
(define (dcoord-abs a b)
  (let ([d (dcoord a b)])
    (+ (abs (latlon-lat d)) (abs (latlon-lon d)))))

(: hav (-> Flonum Flonum))
(define (hav theta)
  (let ([s (flsin (/ theta 2.0))])
    (* s s)))

;; Haversine, for estimating deviations.
(: dist (-> latlon latlon Flonum))
(define (dist a b)
  (let* ([a-lat (d2r (latlon-lat a))]
         [b-lat (d2r (latlon-lat b))]
         [d (dcoord a b)])
    (* 2.0 earth-r
       (flasin (flsqrt (+ (hav (d2r (latlon-lat d)))
                          (* (hav (d2r (latlon-lon d)))
                             (flcos a-lat)
                             (flcos b-lat))))))))

;; GCJ-02 and BD-09 are only defined in China.
(: in-china? (-> latlon Boolean))
(define (in-china? c)
  (and (<= 0.8293 (latlon-lat c) 55.8271)
       (<= 72.004 (latlon-lon c) 137.8347)))

(: with-china-check (-> (-> latlon latlon) latlon Boolean latlon))
(define (with-china-check f p check-china?)
  (if (and check-china? (not (in-china? p))) p (f p)))

;; Bored factories have two point arguments; the second argument here is the
;; bad input, which is the one the China check belongs on.
(: with-china-check-b (-> (-> (-> latlon latlon) latlon latlon latlon)
                          (-> (-> latlon latlon) latlon latlon Boolean latlon)))
(define (with-china-check-b bored)
  (lambda (fwd guess bad check-china?)
    (if (and check-china? (not (in-china? bad)))
        bad
        (bored fwd guess bad))))

(: wgs-gcj (-> latlon [#:check-china? Boolean] latlon))
(define (wgs-gcj wgs #:check-china? [check-china? #f])
  (with-china-check
   (lambda ([wgs : latlon])
     (let* ([lat (latlon-lat wgs)]
            [lon (latlon-lon wgs)]
            [x (- lon 105.0)]
            [y (- lat 35.0)]
            ;; Distortions in meters of arc length, as functions of
            ;; (lon - 105, lat - 35).
            [dlat-m (+ -100.0 (* 2.0 x) (* 3.0 y) (* 0.2 y y) (* 0.1 x y)
                       (* 0.2 (flsqrt (abs x)))
                       (/ (* (+ (* 2.0 (flsinpi (* x 6.0)))
                                (* 2.0 (flsinpi (* x 2.0)))
                                (* 2.0 (flsinpi y))
                                (* 4.0 (flsinpi (/ y 3.0)))
                                (* 16.0 (flsinpi (/ y 12.0)))
                                (* 32.0 (flsinpi (/ y 30.0))))
                             20.0)
                         3.0))]
            [dlon-m (+ 300.0 x (* 2.0 y) (* 0.1 x x) (* 0.1 x y)
                       (* 0.1 (flsqrt (abs x)))
                       (/ (* (+ (* 2.0 (flsinpi (* x 6.0)))
                                (* 2.0 (flsinpi (* x 2.0)))
                                (* 2.0 (flsinpi x))
                                (* 4.0 (flsinpi (/ x 3.0)))
                                (* 15.0 (flsinpi (/ x 12.0)))
                                (* 30.0 (flsinpi (/ x 30.0))))
                             20.0)
                         3.0))]
            [rlat (d2r lat)]
            [sinr (flsin rlat)]
            [magic (- 1.0 (* gcj-ee sinr sinr))]
            ;; Length of a degree of latitude and of longitude, in meters.
            [arclat (d2r (/ (* gcj-a (- 1.0 gcj-ee))
                            (* magic (flsqrt magic))))]
            [arclon (d2r (/ (* gcj-a (flcos rlat)) (flsqrt magic)))])
       (latlon (+ lat (/ dlat-m arclat))
               (+ lon (/ dlon-m arclon)))))
   wgs check-china?))

(: gcj-wgs (-> latlon [#:check-china? Boolean] latlon))
(define (gcj-wgs gcj #:check-china? [check-china? #f])
  (with-china-check
   (lambda ([gcj : latlon])
     (dcoord gcj (dcoord (wgs-gcj gcj) gcj)))
   gcj check-china?))

(: gcj-bd (-> latlon [#:check-china? Boolean] latlon))
(define (gcj-bd gcj #:check-china? [check-china? #f])
  (with-china-check
   (lambda ([gcj : latlon])
     (let* ([y (latlon-lat gcj)]
            [x (latlon-lon gcj)]
            [r (+ (flsqrt (+ (* x x) (* y y)))
                  (* 0.00002 (flsinpi (/ (* y 3000.0) 180.0))))]
            [theta (+ (flatan2 y x)
                      (* 0.000003 (flcospi (/ (* x 3000.0) 180.0))))])
       (latlon (+ (* r (flsin theta)) bd-dlat)
               (+ (* r (flcos theta)) bd-dlon))))
   gcj check-china?))

(: bd-gcj (-> latlon [#:check-china? Boolean] latlon))
(define (bd-gcj bd #:check-china? [check-china? #f])
  (with-china-check
   (lambda ([bd : latlon])
     (let* ([x (- (latlon-lon bd) bd-dlon)]
            [y (- (latlon-lat bd) bd-dlat)]
            [r (- (flsqrt (+ (* x x) (* y y)))
                  (* 0.00002 (flsinpi (/ (* y 3000.0) 180.0))))]
            [theta (- (flatan2 y x)
                      (* 0.000003 (flcospi (/ (* x 3000.0) 180.0))))])
       (latlon (* r (flsin theta))
               (* r (flcos theta)))))
   bd check-china?))

(: wgs-bd (-> latlon [#:check-china? Boolean] latlon))
(define (wgs-bd wgs #:check-china? [check-china? #f])
  (with-china-check
   (lambda ([wgs : latlon])
     (gcj-bd (wgs-gcj wgs)))
   wgs check-china?))

(: bd-wgs (-> latlon [#:check-china? Boolean] latlon))
(define (bd-wgs bd #:check-china? [check-china? #f])
  (with-china-check
   (lambda ([bd : latlon])
     (gcj-wgs (bd-gcj bd)))
   bd check-china?))

;; Caijun 2014: nudge the rough inverse until the forward image lands back on
;; the input, ten rounds or 1e-5 deg.  with-china-check-b adds the flag and
;; checks the bad input once, outside the loop.
(: bored (-> (-> latlon latlon) latlon latlon [#:check-china? Boolean] latlon))
(define (bored fwd guess bad #:check-china? [check-china? #f])
  ((with-china-check-b
    (lambda (fwd guess bad)
      (let loop ([wgs guess]
                 [diff (latlon +inf.0 +inf.0)]
                 [i 0])
        (cond
          [(or (>= i 10) (<= (dcoord-abs diff (latlon 0.0 0.0)) prc-eps)) wgs]
          [else
           (let ([d (dcoord (fwd wgs) bad)])
             (loop (dcoord wgs d) d (+ i 1)))]))))
   fwd guess bad check-china?))

;; Three fixed rounds are usually enough; no convergence test, same shape.
(: bored3 (-> (-> latlon latlon) latlon latlon [#:check-china? Boolean] latlon))
(define (bored3 fwd guess bad #:check-china? [check-china? #f])
  ((with-china-check-b
    (lambda (fwd guess bad)
      (let loop ([n 3] [p guess])
        (if (zero? n)
            p
            (loop (sub1 n) (dcoord p (dcoord (fwd p) bad)))))))
   fwd guess bad check-china?))

(: gcj-wgs-bored (-> latlon [#:check-china? Boolean] latlon))
(define (gcj-wgs-bored bad #:check-china? [check-china? #f])
  (bored wgs-gcj (gcj-wgs bad) bad #:check-china? check-china?))

(: bd-gcj-bored (-> latlon [#:check-china? Boolean] latlon))
(define (bd-gcj-bored bad #:check-china? [check-china? #f])
  (bored gcj-bd (bd-gcj bad) bad #:check-china? check-china?))

(: bd-wgs-bored (-> latlon [#:check-china? Boolean] latlon))
(define (bd-wgs-bored bad #:check-china? [check-china? #f])
  (bored wgs-bd (bd-wgs bad) bad #:check-china? check-china?))

(module+ test
  (require typed/rackunit)

  ;; Two points, six transforms each, against the Python reference.
  (define (chk [got : latlon] [lat : Flonum] [lon : Flonum])
    (check-= (latlon-lat got) lat 1e-12)
    (check-= (latlon-lon got) lon 1e-12))

  (define a (latlon 35.0 105.0))
  (chk (wgs-gcj a) 34.99909863223526 105.00328624145706)
  (chk (gcj-wgs a) 35.00090136776474 104.99671375854294)
  (chk (gcj-bd a) 35.00630952256762 105.0063785678672)
  (chk (bd-gcj a) 34.99370731767234 104.99361165598081)
  (chk (wgs-bd a) 35.00540366845696 105.00966682831948)
  (chk (bd-wgs a) 34.9946348980774 104.99035737281594)

  ;; The optional keyword leaves outside points untouched when enabled; the
  ;; default is checkless.
  (define outside (latlon 48.8566 2.3522))
  (check-not-equal? (latlon-lat (gcj-bd outside)) 48.8566)
  (chk (gcj-bd outside #:check-china? #t) 48.8566 2.3522)
  (chk (bd-gcj outside #:check-china? #t) 48.8566 2.3522)
  (chk (gcj-wgs-bored outside #:check-china? #t) 48.8566 2.3522)
  (chk (bd-gcj-bored outside #:check-china? #t) 48.8566 2.3522)
  (chk (bd-wgs-bored outside #:check-china? #t) 48.8566 2.3522)
  (chk (bored3 (lambda ([w : latlon]) (wgs-gcj w))
               (gcj-wgs outside)
               outside
               #:check-china? #t)
       48.8566 2.3522)

  (define b (latlon 30.0 120.0))
  (chk (wgs-gcj b) 29.997534331696095 120.00466044559735)
  (chk (gcj-wgs b) 30.002465668303905 119.99533955440265)
  (chk (gcj-bd b) 30.006359999864998 120.00640999946)
  (chk (bd-gcj b) 29.99366216605467 119.9935908161529)
  (chk (wgs-bd b) 30.003883055512777 120.011070620552)
  (chk (bd-wgs b) 29.99614733160918 119.98894747845797)

  ;; Ordering: latitude first, then longitude.
  (check-true (latlon<? (latlon 35.0 105.0) (latlon 35.0 106.0)))
  (check-false (latlon<? (latlon 35.0 106.0) (latlon 35.0 105.0)))
  (check-equal? (latlon-compare (latlon 35.0 105.0) (latlon 34.0 120.0)) 1))

