(eval-when (:compile-toplevel :load-toplevel :execute)
  (cond
    ((find-package "foo")
     (rename-package "foo" "foo-new" '("foo")))
    ((not (find-package "foo-new"))
     (make-package "foo-new" :use '("cl") :nicknames '("foo"))
     (export (list (intern "bar" "foo-new") (intern "baz" "foo-new")) "foo-new"))))

(in-package "foo-new")

(eval-when (:compile-toplevel :load-toplevel :execute)
  (defmacro bar (&rest args)
    `(baz ,@args)))
