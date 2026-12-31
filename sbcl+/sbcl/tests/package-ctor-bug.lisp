(defpackage "package-ctor-bug"
  (:use "cl")
  (:export "test"))

(in-package "package-ctor-bug")

(defclass fooass ()
  ((flot :initarg :flot :reader flot)))

(defun test ()
  (flot (make-instance 'fooass :flot 3)))
