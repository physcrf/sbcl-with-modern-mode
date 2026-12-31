;;;; Shared port environment, independent of the reader case.
;;;;
;;;; This file must be loaded after the caller has chosen the readtable case:
;;;; build.lisp uses :downcase; verify.lisp uses the strict :preserve image.
;;;; It registers the checked-in library directories as the only source tree.
;;;; Quicklisp is not loaded here, so no dist or vendored copy can shadow the
;;;; ports.

(in-package #:cl-user)

(require :asdf)

(defparameter *port-root*
  (uiop:ensure-directory-pathname
   (merge-pathnames "../" (directory-namestring *load-truename*))))

(defparameter *workspace-root*
  (uiop:pathname-parent-directory-pathname *port-root*))

(defparameter *manifest*
  (with-open-file (stream (merge-pathnames "libraries.sexp" *port-root*))
    (read stream)))

(defparameter *libraries* (getf *manifest* :libraries))

(defparameter *external-system-names*
  (loop for library in *libraries*
        append (copy-list (getf library :systems))))

(defun external-system-name-p (name)
  (and (stringp name)
       (not (uiop:string-prefix-p "eikonal." name))
       (not (member name '("asdf" "uiop") :test #'string=))
       (not (uiop:string-prefix-p "sb-" name))))

(defparameter *library-directories*
  (mapcar (lambda (library)
            (uiop:ensure-directory-pathname
             (merge-pathnames (getf library :asd-directory)
                              *workspace-root*)))
          *libraries*))

(asdf:initialize-source-registry
 `(:source-registry
   ,@(mapcar (lambda (directory) `(:directory ,directory))
             *library-directories*)
   :inherit-configuration))
