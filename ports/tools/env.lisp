;;;; Build-time environment: legacy sources are read with :downcase.
;;;; Use env-strict.lisp for the strict :preserve verification process.

(in-package #:cl-user)

(setf (readtable-case *readtable*) :downcase)

(load (merge-pathnames "env-common.lisp"
                       (directory-namestring *load-truename*)))
