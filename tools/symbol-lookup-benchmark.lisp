;;;; Symbol lookup benchmark for native modern SBCL.
;;;;
;;;; Measures the normal (lowercase) FIND-SYMBOL/INTERN lookup path and the
;;;; legacy uppercase package-designator fallback.  Run with a built core:
;;;;
;;;;   ./stage2/run.sh --noinform --no-sysinit --no-userinit \
;;;;     --non-interactive --load tools/symbol-lookup-benchmark.lisp

(defpackage :symbol-lookup-benchmark (:use :cl))
(in-package :symbol-lookup-benchmark)

(defun bench (label iterations thunk &key consing)
  (dotimes (i 1000) (funcall thunk))       ; warm up
  (let ((bytes-before (and consing (sb-ext:get-bytes-consed)))
        (start (get-internal-real-time)))
    (dotimes (i iterations)
      (funcall thunk))
    (let ((elapsed (/ (- (get-internal-real-time) start)
                      (float internal-time-units-per-second))))
      (format t "~&~A: ~,3F s~@[ (~D bytes consed)~]~%"
              label elapsed
              (and consing (- (sb-ext:get-bytes-consed) bytes-before))))))

(let* ((pkg (find-package "keyword"))
       (names
        (map 'vector #'symbol-name
             (remove-if-not #'symbolp
                            (sb-impl::symtbl-cells
                             (sb-impl::package-external-symbols pkg)))))
       (count (length names)))
  (format t "~&~D keyword names; lowercase legacy fallback check~%" count)
  (let ((found 0))
    (bench "find-symbol existing names" 2000
           (lambda ()
             (dotimes (i count)
               (when (find-symbol (aref names i) pkg)
                 (incf found))))
           :consing t)
    (format t "  found ~D/~D lookups~%" found (* count 2000)))
  (bench "intern existing names" 2000
         (lambda ()
           (dotimes (i count)
             (intern (aref names i) pkg)))
         :consing t)
  ;; A modern-image program normally uses lowercase package names and takes
  ;; the exact lookup.  The legacy uppercase designator goes through the
  ;; FIND-PACKAGE compatibility fallback, which allocates a downcased string.
  (let* ((package-names
          (vector "keyword" "sb-impl" "cl" "common-lisp-user" "sb-ext"))
         (upper-names (map 'vector #'string-upcase package-names))
         (n (length package-names))
         (found 0))
    (bench "find-package lowercase" 1000000
           (lambda ()
             (dotimes (i n)
               (when (find-package (aref package-names i))
                 (incf found))))
           :consing t)
    (bench "find-package legacy uppercase" 1000000
           (lambda ()
             (dotimes (i n)
               (when (find-package (aref upper-names i))
                 (incf found))))
           :consing t)
    (format t "  found ~D/~D package lookups~%" found (* n 2000000)))
  (format t "~&done~%"))
