(eval-when (:compile-toplevel :load-toplevel :execute)
  (cond
    ((find-package "foo")
     (rename-package "foo" "bar" '("foo")))
    ((not (find-package "bar"))
     (make-package "bar" :use '("cl") :nicknames '("foo"))
     (export (list (intern "baz" "bar")) "bar"))))

(in-package "bar")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun baz ()
    :good))
