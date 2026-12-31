;;;; Compute the third-party system closure of the eikonal entry systems.
;;;;
;;;; Run under sbcl+ with this port workspace's cache, e.g.
;;;;   ports/tools/run-sbcl+.sh --load ports/tools/closure.lisp
;;;;
;;;; The eikonal checkouts are read with the legacy :downcase reader so the
;;;; dependency graph can be inspected before the eikonal sources themselves
;;;; are migrated.  Quicklisp's local-projects scanner is removed: it would
;;;; otherwise pick vendored copies from _reference/ and hide the pinned dist
;;;; versions.

(in-package #:cl-user)

(setf (readtable-case *readtable*) :downcase)

(load "~/.quicklisp/setup.lisp")

(defparameter *port-root*
  (uiop:ensure-directory-pathname
   (merge-pathnames "../" (directory-namestring *load-truename*))))

;; Two eikonal.clim .asd files still say (in-package "ASDF-USER").  Modern
;; package lookup is case-sensitive, so provide the uppercase package they
;; ask for in this inventory image.  This shim disappears once those two .asd
;; files are migrated; it is not part of any runtime image.
(unless (find-package "ASDF-USER")
  (defpackage "ASDF-USER" (:use #:asdf #:cl)))

(setf asdf:*system-definition-search-functions*
      (remove 'quicklisp-client:local-projects-searcher
              asdf:*system-definition-search-functions*))

(defparameter *asd-directories*
  (mapcar #'uiop:ensure-directory-pathname
          (uiop:read-file-lines
           (merge-pathnames "asd-dirs.txt" *port-root*))))

(asdf:initialize-source-registry
 `(:source-registry
   ,@(mapcar (lambda (directory) `(:directory ,directory))
             *asd-directories*)
   :inherit-configuration))

(defun system-dependency-names (system)
  "Resolve SYSTEM's dependencies the same way ASDF does.

A raw STRING-only walk over SYSTEM-DEPENDS-ON misses :feature and :version
specs; dexador's cl+ssl dependency is one such entry."
  (let ((names '()))
    (dolist (dependency (asdf:system-depends-on system))
      (let ((resolved
              (handler-case
                  (asdf::resolve-dependency-spec system dependency)
                (error () nil))))
        (when resolved
          (let ((name (asdf:component-name resolved)))
            (when (stringp name)
              (push name names))))))
    names))

(defun system-closure (root)
  (let ((seen (make-hash-table :test #'equal))
        (order '()))
    (labels ((walk (name)
               (unless (gethash name seen)
                 (setf (gethash name seen) t)
                 (let ((system (asdf:find-system name nil)))
                   (if (null system)
                       (push (list name :missing) order)
                       (progn
                         (push (list name
                                     (asdf:component-version system)
                                     (let ((directory
                                             (ignore-errors
                                              (asdf:system-source-directory
                                               system))))
                                       (and directory (namestring directory))))
                               order)
                         (dolist (dependency
                                  (system-dependency-names system))
                           (walk dependency))))))))
      (walk root))
    (nreverse order)))

(let ((editor (system-closure "eikonal.editor"))
      (harness (system-closure "eikonal.chat.harness")))
  (with-open-file (stream (merge-pathnames "closure.sexp" *port-root*)
                          :direction :output
                          :if-exists :supersede
                          :if-does-not-exist :create)
    (write (list :editor editor :harness harness)
           :stream stream :pretty t)
    (terpri stream))
  (format t "~&editor: ~d systems~%harness: ~d systems~%"
          (length editor) (length harness)))
