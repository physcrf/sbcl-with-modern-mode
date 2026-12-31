;;;; Host-side designator compatibility for native modern builds.
;;;;
;;;; In a native build the target packages and symbols are created with
;;;; lowercase names. Bootstrap scripts, however, are still written in the
;;;; ANSI style and use uppercase string designators, e.g. (INTERN "FORK"
;;;; "SB-EXT").  This host-only layer lowers designators while constructing
;;;; the image; it is never loaded into the final image, whose package and
;;;; symbol APIs are strictly case-sensitive.
;;;;
;;;; These definitions live in SB-COLD and shadow the corresponding CL
;;;; symbols there only.  Target code and the host's own compiler are
;;;; unaffected.

(in-package :sb-cold)

(defun legacy-designator-string (name)
  (declare (string name))
  ;; Target names are lowercase.  Build scripts also compute names by
  ;; concatenating lowercase pieces with uppercase affixes, so downcase the
  ;; whole designator rather than only all-uppercase spellings.
  (string-downcase name))

(defun normalize-name (designator)
  (typecase designator
    (string (legacy-designator-string designator))
    (character (legacy-designator-string (string designator)))
    (t designator)))

(defun normalize-package-designator (designator)
  (typecase designator
    (package designator)
    (string (legacy-designator-string designator))
    (symbol (legacy-designator-string (symbol-name designator)))
    (character (legacy-designator-string (string designator)))
    (t designator)))

(defun normalize-defpackage-option (option)
  (destructuring-bind (op &rest args) option
    (case op
      ((:documentation :size :lock) option)
      (:nicknames (list* op (mapcar #'normalize-name args)))
      (:local-nicknames
       (list* op
              (mapcar (lambda (pair)
                        (list (first pair)
                              (normalize-package-designator (second pair))))
                      args)))
      ((:use :export :intern :shadow)
       (list* op (mapcar #'normalize-name args)))
      ((:import-from :shadowing-import-from)
       (list* op (normalize-package-designator (first args))
              (mapcar #'normalize-name (rest args))))
      (t option))))

(cl:shadow '("intern" "find-symbol" "export" "import" "shadow"
             "shadowing-import" "use-package" "unuse-package"
             "rename-package" "make-package" "find-package"
             "find-all-symbols" "defpackage"
             "delete-package" "unintern" "package-use-list"
             "package-used-by-list" "package-nicknames"
             "package-shadowing-symbols" "package-name"))

(defmacro defpackage (name &rest options)
  `(cl:defpackage ,(normalize-name name)
     ,@(mapcar #'normalize-defpackage-option options)))

(defun intern (name &optional (package *package*))
  (cl:intern (normalize-name name)
             (normalize-package-designator package)))

(defun find-symbol (name &optional (package *package*))
  (cl:find-symbol (normalize-name name)
                  (normalize-package-designator package)))

(defun find-package (name)
  (or (cl:find-package (normalize-package-designator name))
      (cl:find-package name)))

(defun find-all-symbols (name)
  (cl:find-all-symbols (normalize-name name)))

(defun export (symbols &optional (package *package*))
  (cl:export (if (listp symbols)
                 (mapcar #'normalize-name symbols)
                 (normalize-name symbols))
             (normalize-package-designator package)))

(defun import (symbols &optional (package *package*))
  (cl:import (if (listp symbols)
                 (mapcar #'normalize-name symbols)
                 (normalize-name symbols))
             (normalize-package-designator package)))

(defun shadow (symbol-names &optional (package *package*))
  (cl:shadow (if (listp symbol-names)
                 (mapcar #'normalize-name symbol-names)
                 (normalize-name symbol-names))
             (normalize-package-designator package)))

(defun shadowing-import (symbols &optional (package *package*))
  (cl:shadowing-import (if (listp symbols)
                           (mapcar #'normalize-name symbols)
                           (normalize-name symbols))
                       (normalize-package-designator package)))

(defun use-package (packages &optional (package *package*))
  (cl:use-package (if (listp packages)
                      (mapcar #'normalize-package-designator packages)
                      (normalize-package-designator packages))
                  (normalize-package-designator package)))

(defun unuse-package (packages &optional (package *package*))
  (cl:unuse-package (if (listp packages)
                        (mapcar #'normalize-package-designator packages)
                        (normalize-package-designator packages))
                    (normalize-package-designator package)))

(defun rename-package (package new-name &optional new-nicknames)
  (cl:rename-package (normalize-package-designator package)
                     (normalize-name new-name)
                     (mapcar #'normalize-name new-nicknames)))

(defun make-package (name &key nicknames use)
  (cl:make-package (normalize-name name)
                   :nicknames (mapcar #'normalize-name nicknames)
                   :use (mapcar #'normalize-package-designator use)))

(defun delete-package (package)
  (cl:delete-package (normalize-package-designator package)))

(defun unintern (symbol &optional (package *package*))
  (cl:unintern (if (stringp symbol) (normalize-name symbol) symbol)
               (normalize-package-designator package)))

(defun package-use-list (package)
  (cl:package-use-list (normalize-package-designator package)))

(defun package-used-by-list (package)
  (cl:package-used-by-list (normalize-package-designator package)))

(defun package-nicknames (package)
  (cl:package-nicknames (normalize-package-designator package)))

(defun package-shadowing-symbols (package)
  (cl:package-shadowing-symbols (normalize-package-designator package)))

(defun package-name (package)
  (cl:package-name (normalize-package-designator package)))
