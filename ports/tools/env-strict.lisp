;;;; Strict runtime environment: keep the :preserve readtable.
;;;; Load the FASLs built by build.lisp and do not recompile the legacy sources.

(in-package #:cl-user)

(load (merge-pathnames "env-common.lisp"
                       (directory-namestring *load-truename*)))
