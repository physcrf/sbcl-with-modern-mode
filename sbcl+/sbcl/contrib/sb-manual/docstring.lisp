(in-package :sb-manual)

;;;; Determining the package for parsing docstrings
;;;;
;;;; The package for parsing is the package that was in effect when
;;;; the docstring of the definition was read. This is basically the
;;;; nearest IN-PACKAGE above the definition in the sources.
;;;;
;;;; With these semantics, when editing a docstring in Slime, if M-.
;;;; works on an uppercase symbol name, then you can expect it to be
;;;; codified by MARKDOWN-TO-TEXINFO. For symbols without a
;;;; definition, you can use TAB-completion to check, but it's better
;;;; to actually load PAX and check (see
;;;; PAX::@BROWSING-LIVE-DOCUMENTATION).

;;; To avoid conflicting with PAX's heuristics, DOCSTRING-PACKAGE
;;; always returns a non-NIL package. We use a reimplementation of
;;; DREF-EXT:DEFINITION-PROPERTY for DREF-EXT:DOCSTRING*, which we
;;; feed to DOCSTRING-PACKAGE-OVERRIDES-TO-PAX in USE-PAX.

;;; These map the SYMBOL-PACKAGE of a definition's XREF-NAME to the
;;; docstring package.
(defparameter *package-to-docstring-package*
  '(("common-lisp" "sb-impl")
    ("sb-aclrepl" "sb-aclrepl")
    ("sb-alien" "sb-alien")
    ("sb-bsd-sockets" "sb-bsd-sockets")
    ("sb-concurrency" "sb-concurrency")
    ("sb-cover" "sb-cover")
    ("sb-debug" "sb-debug")
    ("sb-ext" "sb-impl")
    ("sb-gray" "sb-gray")
    ("sb-grovel" "sb-grovel")
    ("sb-introspect" "sb-introspect")
    ("sb-manual" "sb-manual")
    ("sb-md5" "sb-md5")
    ("sb-posix" "sb-posix")
    ("sb-sequence" "sb-impl")
    ("sb-profile" "sb-profile")
    ("sb-rotate-byte" "sb-rotate-byte")
    ("sb-unicode" "sb-unicode")
    ("sb-sprof" "sb-sprof")
    ("sb-sys" "sb-impl")
    ("sb-thread" "sb-thread")))

;;; The package-wide docstring packages are almost correct, but there
;;; are a couple of definitions in random files.
(defparameter *definition-to-docstring-package*
  '(((compile function) "sb-c")
    ((compile-file function) "sb-c")
    ((with-compilation-unit macro) "sb-c")
    ((sb-ext:restrict-compiler-policy function) "sb-c")
    ((sb-ext:generation-average-age function) "sb-kernel")
    ((sb-ext:generation-bytes-allocated function) "sb-kernel")
    ((sb-ext:generation-bytes-consed-between-gcs function) "sb-kernel")
    ((sb-ext:generation-minimum-age-before-gc function) "sb-kernel")
    ((sb-ext:generation-number-of-gcs function) "sb-kernel")
    ((sb-ext:generation-number-of-gcs-before-promotion function) "sb-kernel")
    ((trace macro) "sb-debug")))

;;; For when this file is recompiled in interactive development after
;;; a later, explicit call to USE-PAX
(eval-when (:load-toplevel :execute)
  (when *using-pax*
    (convert-docstring-package-overrides-to-pax)))

(defun docstring-package (xref)
  (let* ((name (xref-name xref))
         (key (list name (xref-locative xref))))
    (or (find-package
         (or (second (find key *definition-to-docstring-package*
                           :key #'first :test #'equal))
             (when (symbolp name)
               (second (find (package-name (symbol-package name))
                             *package-to-docstring-package*
                             :key #'first :test #'equal)))))
        (assert nil () "Cannot determine package of the docstring of ~S."
                xref))))
