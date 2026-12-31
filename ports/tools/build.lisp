;;;; Compile the third-party closure under the build-time :downcase reader.
;;;;
;;;; Run under sbcl+ with the port cache:
;;;;   ports/tools/run-sbcl+.sh --load ports/tools/env.lisp \
;;;;       --load ports/tools/build.lisp
;;;;
;;;; The resulting FASLs are lowercase; a separate strict :preserve process
;;;; loads them without recompiling
;;; (ports/tools/verify.lisp).

(in-package #:cl-user)

(setf (readtable-case *readtable*) :downcase)

(load (merge-pathnames "env.lisp" (directory-namestring *load-truename*)))

(defun dependency-ordered-systems ()
  "Return all external systems in dependency order."
  (let ((seen (make-hash-table :test #'equal))
        (result '()))
    (labels ((walk (name)
               (unless (gethash name seen)
                 (setf (gethash name seen) t)
                 (let ((system (asdf:find-system name nil)))
                   (when system
                     (dolist (dependency (asdf:system-depends-on system))
                       (let ((resolved
                               (handler-case
                                   (asdf::resolve-dependency-spec
                                    system dependency)
                                 (error () nil))))
                         (when resolved
                           (let ((dependency-name
                                   (asdf:component-name resolved)))
                             (when (and (stringp dependency-name)
                                        (external-system-name-p
                                         dependency-name))
                               (walk dependency-name))))))))
                 (push name result))))
      (dolist (name *external-system-names*)
        (walk name)))
    (nreverse result)))

(let ((systems (dependency-ordered-systems))
      (failures '())
      (built 0))
  (dolist (name systems)
    (format t "~&=== build ~a~%" name)
    (handler-case
        (progn
          (asdf:load-system name)
          (incf built))
      (error (condition)
        (push (cons name (princ-to-string condition)) failures)
        (format t "~&!!! BUILD-FAIL ~a: ~a~%" name condition))))
  (format t "~&=== built ~d/~d systems, ~d failures~%"
          built (length systems) (length failures))
  (dolist (failure (nreverse failures))
    (format t "FAIL ~a: ~a~%" (car failure) (cdr failure)))
  (with-open-file (stream (merge-pathnames "build-report.sexp" *port-root*)
                          :direction :output
                          :if-exists :supersede
                          :if-does-not-exist :create)
    (write (list :built built
                 :total (length systems)
                 :failures (nreverse failures))
           :stream stream :pretty t)
    (terpri stream))
  (when failures
    (sb-ext:exit :code 1)))
