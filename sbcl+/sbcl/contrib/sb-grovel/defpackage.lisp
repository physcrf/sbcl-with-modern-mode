(defpackage "sb-grovel"
  (:export "grovel-constants-file")
  (:shadow "type" "union")
  ;; FIXME: This is a really quick and dirty package lock compliance
  ;; fix, that should be redone. Specifically, this is needed to address the
  ;; nasty things done with SB-ALIEN:STRUCT.
  (:implement "sb-alien")
  (:use "common-lisp" "sb-alien" #+asdf "asdf" #+asdf "uiop"))
(eval-when (:compile-toplevel :load-toplevel :execute)
  (setf (sb-int:system-package-p (find-package "sb-grovel")) t))
