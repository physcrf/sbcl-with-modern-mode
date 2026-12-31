;;;; Load the checked-in third-party libraries in strict :preserve mode.
;;;;
;;;; The FASLs were built by build.lisp under the build-time :downcase
;;;; reader.  This process must only load them; an attempt to recompile a
;;;; legacy source would be visible in the log as "compiling file".

(in-package #:cl-user)

(load (merge-pathnames "env-strict.lisp"
                       (directory-namestring *load-truename*)))

(defparameter *verify-failures* '())

(defun verify-check (label function)
  (handler-case
      (progn
        (funcall function)
        (format t "~&SMOKE-OK ~a~%" label))
    (error (condition)
      (push (list label (princ-to-string condition)) *verify-failures*)
      (format t "~&SMOKE-FAIL ~a: ~a~%" label condition))))

(format t "~&readtable=~s print-case=~s modern=~s~%"
        (readtable-case *readtable*)
        *print-case*
        (member :modern *features*))

(dolist (name *external-system-names*)
  (handler-case
      (asdf:load-system name)
    (error (condition)
      (push (list name (princ-to-string condition)) *verify-failures*)
      (format t "~&LOAD-FAIL ~a: ~a~%" name condition))))

(format t "~&loaded ~d/~d systems~%"
        (- (length *external-system-names*) (length *verify-failures*))
        (length *external-system-names*))

(verify-check "cffi strlen"
              (lambda ()
                (let ((value (cffi:foreign-funcall "strlen" :string "hello" :int)))
                  (unless (= value 5)
                    (error "unexpected strlen result ~s" value)))))

(verify-check "cl-json roundtrip"
              (lambda ()
                (let* ((input "{\"foo\":1,\"bar\":[true,null]}")
                       (decoded (cl-json:decode-json-from-string input))
                       (encoded (cl-json:encode-json-to-string decoded)))
                  (unless (search "foo" encoded)
                    (error "roundtrip lost the foo key: ~s" encoded)))))

(verify-check "cl-autowrap/cl-plus-c packages"
              (lambda ()
                (unless (and (find-package "autowrap")
                             (find-package "plus-c"))
                  (error "autowrap or plus-c package is missing"))))

(verify-check "log4cl logging"
              (lambda ()
                (let ((logger (log4cl:make-logger)))
                  (log4cl:log-info :logger logger "sbcl+ port smoke"))))

(verify-check "cl+ssl initialization"
              (lambda ()
                (cl+ssl:ensure-initialized)))

(when (find-symbol "*fold-symbol-case*" "sb-impl")
  (push '("no runtime symbol folding")
        *verify-failures*))

(format t "~&failures: ~d~%" (length *verify-failures*))
(dolist (failure (nreverse *verify-failures*))
  (format t "FAIL ~a~%" failure))

(when *verify-failures*
  (sb-ext:exit :code 1))
