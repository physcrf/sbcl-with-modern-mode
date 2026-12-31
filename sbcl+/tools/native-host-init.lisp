;;;; Initialization for the native modern cross-compilation host.
;;;;
;;;; Loaded by tools/native-host.sh when SBCL_MODERN_NATIVE=true, before any
;;;; build script or target source is read.

(unless (member :modern *features*)
  (error "native modern build requires a modern SBCL host"))

(defvar cl-user::*sbcl-modern-native* t)

;;; Build-time reader: legacy ANSI sources are read as lowercase.
(setf (readtable-case *readtable*) :downcase)
(setf (sb-impl::%readtable-case sb-impl::*standard-readtable*) :downcase)

;;; Legacy ANSI sources sometimes force the case of a symbol with |...|
;;; escapes, e.g. |BACKQ-LIST|.  A native modern image stores lowercase
;;; target symbol names, so target sources read during the build must fold
;;; escaped characters to lowercase as well.  SB-COLD:COMPILE-STEM binds
;;; SB-COLD::*FOLD-ESCAPED-SYMBOL-CASE* only while reading target sources,
;;; because host-only sources can use escaped mixed-case symbols which
;;; become C identifiers.
(sb-ext:without-package-locks
  (let ((original (symbol-function 'sb-impl::casify-read-buffer))
        (flag-symbol nil))
    (setf (symbol-function 'sb-impl::casify-read-buffer)
          (lambda (token-buf)
            (unless flag-symbol
              (let ((package (find-package "sb-cold")))
                (when package
                  (multiple-value-bind (symbol status)
                      (find-symbol "*fold-escaped-symbol-case*" package)
                    (when (member status '(:internal :external))
                      (setq flag-symbol symbol))))))
            (if (and flag-symbol
                     (boundp flag-symbol)
                     (symbol-value flag-symbol)
                     (eq (readtable-case *readtable*) :downcase))
                (let* ((escapes (sb-impl::token-buf-escapes token-buf))
                       (fill-pointer (fill-pointer escapes)))
                  (setf (fill-pointer escapes) 0)
                  (unwind-protect (funcall original token-buf)
                    (setf (fill-pointer escapes) fill-pointer)))
                (funcall original token-buf))))))

;;; Target code sometimes interns names built from uppercase string prefixes,
;;; e.g. (INTERN (FORMAT NIL "ASH-LEFT-MOD~D" ...) "SB-VM").  In a native
;;; build the target symbols are lowercase, so normalize string names.
(sb-ext:without-package-locks
  (let ((original (symbol-function 'intern)))
    (setf (symbol-function 'intern)
          (lambda (name &optional (package *package*))
            (funcall original
                     (if (stringp name) (string-downcase name) name)
                     package))))
  (let ((original (symbol-function 'find-symbol)))
    (setf (symbol-function 'find-symbol)
          (lambda (name &optional (package *package*))
            (funcall original
                     (if (stringp name) (string-downcase name) name)
                     package)))))

;;; Host-side package lookup for legacy build source.  Native target
;;; packages have lowercase names; bootstrap scripts and target-source
;;; macros sometimes still pass uppercase string designators.  This is a
;;; build-host shim only; the final image's FIND-PACKAGE is strict.
(sb-ext:without-package-locks
  (let ((original (symbol-function 'find-package)))
    (setf (symbol-function 'find-package)
          (lambda (designator)
            (or (funcall original designator)
                (let ((name (typecase designator
                              (string designator)
                              (symbol (symbol-name designator))
                              (character (string designator)))))
                  (and name
                       (funcall original (string-downcase name)))))))))
