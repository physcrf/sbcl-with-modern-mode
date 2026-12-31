;;;; Run with:  sbcl --script tools/scan-symbol-case.lisp
;;;;
;;;; This tool inspects the CURRENT image and reports:
;;;;   1. interned symbols whose names contain letters but are not all-uppercase;
;;;;   2. per-package collisions that would occur if all symbol names were
;;;;      downcased.
;;;;
;;;; It is meant to be run on an ANSI SBCL image BEFORE attempting a modern
;;;; build, and again on the candidate modern image.  In the ANSI image the
;;;; first number should be small and the collision count should be zero
;;;; for a source tree that has been made modern-ready.

(defun collect-home-symbols ()
  (let ((seen (make-hash-table :test 'eq))
        (by-package (make-hash-table :test 'eq)))
    (dolist (package (list-all-packages))
      (when (and (package-name package)
                 (not (gethash package seen)))
        (setf (gethash package seen) t)
        (let ((symbols '()))
          (do-symbols (symbol package)
            (when (eq (symbol-package symbol) package)
              (push symbol symbols)))
          (setf (gethash package by-package) symbols))))
    by-package))

(defun cased-p (string)
  (some #'alpha-char-p string))

(defun report-symbol-cases ()
  (ecase (readtable-case *readtable*)
    (:upcase)
    (:preserve)
    ((:downcase :invert)
     (format t ";;; warning: current READTABLE-CASE is ~S; results may be unusual~%"
             (readtable-case *readtable*))))
  (let ((by-package (collect-home-symbols))
        (total 0)
        (lower 0)
        (mixed 0)
        (collisions 0)
        (examples nil))
    (maphash (lambda (package symbols)
               (let ((seen (make-hash-table :test 'equal)))
                 (dolist (symbol symbols)
                   (incf total)
                   (let* ((name (symbol-name symbol))
                          (up (string-upcase name))
                          (down (string-downcase name)))
                     (when (and (cased-p name) (not (string= name up)))
                       (if (string= name down)
                           (incf lower)
                           (incf mixed))
                       (when (< (length examples) 80)
                         (push (list (package-name package) name) examples)))
                     (let ((other (gethash down seen)))
                       (when other
                         (incf collisions)
                         (when (< (length examples) 80)
                           (push (list (package-name package) name
                                       (symbol-name other))
                                 examples)))
                       (setf (gethash down seen) symbol))))))
             by-package)
    (format t "packages with home symbols: ~D~%" (hash-table-count by-package))
    (format t "interned symbols:          ~D~%" total)
    (format t "cased, all-lowercase:      ~D~%" lower)
    (format t "cased, mixed-case:         ~D~%" mixed)
    (format t "downcase collisions:       ~D~%" collisions)
    (when examples
      (format t "~%examples (package name [other-name]):~%")
      (dolist (e (nreverse examples))
        (format t "  ~S~%" e))))
  (values))

(report-symbol-cases)
