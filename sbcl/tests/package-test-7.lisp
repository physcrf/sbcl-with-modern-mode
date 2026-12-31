(eval-when (:compile-toplevel :load-toplevel :execute)
  (unless (find-package "compile-twice")
    (make-package "compile-twice" :use '("cl"))))

(in-package "compile-twice")

(defstruct bar-compile-twice (foo))
