(defpackage "foo"
  (:use "cl")
  (:export "bar" "baz"))

(in-package "foo")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun baz ()
    1)
  (defmacro bar (&rest args)
    `(baz ,@args)))
