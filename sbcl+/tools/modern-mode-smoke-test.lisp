;;;; Smoke test for the SBCL modern-mode image.
;;;;
;;;; Run with the modern core:
;;;;   sbcl/src/runtime/sbcl --core sbcl/output/sbcl.core \
;;;;     --no-sysinit --no-userinit --load tools/modern-mode-smoke-test.lisp

(in-package "cl-user")

(defun check-modern (name actual expected)
  (unless (equal actual expected)
    (error "~A: got ~S, expected ~S" name actual expected))
  (format t "  ok: ~A~%" name))

(format t "Basic modern-mode semantics:~%")
(check-modern "readtable-case"
              (readtable-case *readtable*)
              :preserve)
(check-modern "symbol-name car"
              (symbol-name 'car)
              "car")
(check-modern "symbol-name nil"
              (symbol-name 'nil)
              "nil")
(check-modern "find-symbol is case-sensitive"
              (multiple-value-list (find-symbol "CAR" "cl"))
              '(nil nil))
(check-modern "lowercase lookup finds the standard symbol"
              (multiple-value-list (find-symbol "car" "cl"))
              '(car :external))
(check-modern "foo and Foo are distinct"
              (eq (read-from-string "foo")
                  (read-from-string "Foo"))
              nil)
(check-modern "SBCL feature present"
              (not (null (member :sbcl *features*)))
              t)
(check-modern "modern feature present"
              (not (null (member :modern *features*)))
              t)
(check-modern "default print case"
              *print-case*
              :downcase)

(format t "Compile/load test (defstruct, LOOP, CXR, array fill):~%")
(let* ((source-path "modern-smoke-tmp-source.lisp")
       (package "modern-smoke-test"))
  (when (find-package package)
    (delete-package package))
  (with-open-file (stream source-path :direction :output
                                       :if-exists :supersede)
    (write-string "
(defpackage :modern-smoke-test
  (:use :cl)
  (:export #:run #:point #:make-point #:point-x #:point-p))
(in-package :modern-smoke-test)
(defstruct point x y)
(defun run ()
  (let ((p (make-point :x 42 :y 2)))
    (list (point-p p)
          (point-x p)
          (cadr '(1 2))
          (length (make-string 5 :initial-element #\\x))
          (length (loop for i from 1 to 3 collect i)))))
" stream))
  (unwind-protect
       (let ((fasl (compile-file source-path)))
         (load fasl)
         (check-modern "compiled function result"
                       (funcall (find-symbol "run" "modern-smoke-test"))
                       '(t 42 2 5 3))
         (multiple-value-bind (symbol status)
             (find-symbol "make-point" "modern-smoke-test")
           (check-modern "generated constructor is lowercase"
                         (list (and symbol (symbol-name symbol)) status)
                         (list "make-point" :external)))
         (check-modern "uppercase generated name is absent"
                       (multiple-value-list
                        (find-symbol "MAKE-POINT" "modern-smoke-test"))
                       '(nil nil)))
    (ignore-errors (delete-file source-path))
    (ignore-errors (delete-file "modern-smoke-tmp-source.fasl"))))

(format t "Package case-sensitivity test:~%")
(check-modern "uppercase standard package name is absent"
              (find-package "COMMON-LISP")
              nil)
(check-modern "lowercase standard package name resolves"
              (package-name (find-package "common-lisp"))
              "common-lisp")
(let ((name "Smoke-Case-Package"))
  (eval `(defpackage ,name (:use :cl) (:export "Smoke-Case-Symbol")))
  (unwind-protect
       (progn
         (check-modern "defpackage preserves package-name case"
                       (package-name (find-package name))
                       name)
         (check-modern "defpackage does not fold package name"
                       (find-package (string-downcase name))
                       nil)
         (check-modern "defpackage preserves symbol-name case"
                       (nth-value 1 (find-symbol "Smoke-Case-Symbol" name))
                       :external))
    (delete-package name)))

(format t "All modern-mode smoke tests passed.~%")
