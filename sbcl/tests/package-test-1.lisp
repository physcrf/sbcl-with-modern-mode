(defpackage "foo"
  (:use "cl"))

(in-package "foo")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun baz ()
    :bad))
