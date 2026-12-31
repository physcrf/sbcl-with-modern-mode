;;;; miscellaneous tests of package-related stuff

;;;; This software is part of the SBCL system. See the README file for
;;;; more information.
;;;;
;;;; While most of SBCL is derived from the CMU CL system, the test
;;;; files (like this one) were written from scratch after the fork
;;;; from CMU CL.
;;;;
;;;; This software is in the public domain and is provided with
;;;; absolutely no warranty. See the COPYING and CREDITS files for
;;;; more information.

(load "compiler-test-util.lisp")

(require :sb-md5)
#+64-bit
(progn
  (let ((n 0))
    (do-all-symbols (s)
      (when (> (sb-kernel:symbol-package-id s) 100) (incf n)))
    (assert (= n 0))))

(defun set-bad-package (x)
  (declare (optimize (safety 0)))
  (setq *package* x))

;; When interpreting, the error occurs in SET-BAD-PACKAGE,
;; not at the INTERN call.
(with-test (:name :set-bad-package :skipped-on :interpreter)
  (set-bad-package :cl-user)
  (assert-error (intern "fred") type-error))

;;; Expect an error about the nickname not being a string designator,
;;; not about the nickname being taken by another package.
(with-test (:name :nickname-is-string-designator)
  (let ((errmsg (handler-case (make-package "x" :nicknames (list (find-package "cl")))
                  (error (c) (princ-to-string c)))))
    (assert (search "does not designate a string" errmsg))))

(with-test (:name :packages-sanely-nicknamed)
  (dolist (p (list-all-packages))
    (let* ((nicks (package-nicknames p))
           (check (remove-duplicates nicks :test 'string=)))
      (assert (= (length check) (length nicks))))))

(make-package "foo")
(defvar *foo* (find-package (coerce "foo" 'base-string)))
(rename-package "foo" (make-array 0 :element-type 'character))
(assert (eq *foo* (find-package "")))
(assert (delete-package ""))

(make-package "bar")
(defvar *baz* (rename-package "bar" "baz"))
(assert (eq *baz* (find-package "baz")))
(assert (delete-package *baz*))

(handler-case
    (export :foo)
  (package-error (c) (princ c))
  (:no-error (&rest args) (error "(export :foo) returned ~s" args)))

(make-package "foo")
(assert (shadow #\a :foo))

(defpackage :package-designator-1 (:use #.(find-package :cl)))

(defpackage :package-designator-2
  (:import-from #.(find-package :cl) "+"))

(defpackage "example-indirect"
  (:import-from "cl" "+"))

(defpackage "example-package"
  (:shadow "car")
  (:shadowing-import-from "cl" "caar")
  (:use)
  (:import-from "cl" "cdr")
  (:import-from "example-indirect" "+")
  (:export "car" "cdr" "example"))

(flet ((check-symbol (name expected-status expected-home-name)
         (multiple-value-bind (symbol status)
             (find-symbol name "example-package")
           (let ((home (symbol-package symbol))
                 (expected-home (find-package expected-home-name)))
             (assert (eql home expected-home))
             (assert (eql status expected-status))))))
  (check-symbol "car" :external "example-package")
  (check-symbol "cdr" :external "cl")
  (check-symbol "example" :external "example-package")
  (check-symbol "caar" :internal "cl")
  (check-symbol "+" :internal "cl")
  (check-symbol "cddr" nil "cl"))

(defpackage "test-original" (:nicknames "a-nickname"))

(assert-error (defpackage "a-nickname"))

(assert (eql (find-package "a-nickname")
             (find-package "test-original")))

;;;; Utilities
(defun sym (package name)
 (let ((package (or (find-package package) package)))
   (multiple-value-bind (symbol status)
       (find-symbol name package)
     (assert status
             (package name symbol status)
             "no symbol with name ~a in ~s." name package symbol status)
   (values symbol status))))

(defmacro with-name-conflict-resolution ((symbol &key restarted)
                                         form &body body)
  "resolves potential name conflict condition arising from form.

the conflict is resolved in favour of symbol, a form which must
evaluate to a symbol.

if restarted is a symbol, it is bound for the body forms and set to t
if a restart was invoked."
  (check-type restarted symbol "a binding name")
  (let ((%symbol (copy-symbol 'symbol)))
    `(let (,@(when restarted `((,restarted)))
           (,%symbol ,symbol))
       (handler-bind
           ((sb-ext:name-conflict
             (lambda (condition)
               ,@(when restarted `((setf ,restarted t)))
               (assert (member ,%symbol (sb-ext:name-conflict-symbols condition)))
               (invoke-restart 'sb-ext:resolve-conflict ,%symbol))))
         ,form)
       ,@body)))

(defmacro with-packages (specs &body forms)
  (let ((names (mapcar #'car specs)))
    `(unwind-protect
          (progn
            (delete-packages ',names)
            ,@(mapcar (lambda (spec)
                        `(defpackage ,@spec))
                      specs)
            ,@forms)
       (delete-packages ',names))))

(defun delete-packages (names)
  (dolist (p names)
    (ignore-errors (delete-package p))))


;;;; Tests
;;; USE-PACKAGE
(with-test (:name :use-keyword-nope)
  (assert-error (use-package "keyword")
                (and simple-error (not name-conflict)))
  (assert-error (use-package "cl-user" "keyword")
                simple-error))

(with-test (:name :use-package.1)
  (with-packages (("foo" (:export "sym"))
                  ("bar" (:export "sym"))
                  ("baz" (:use)))
    (with-name-conflict-resolution ((sym "bar" "sym") :restarted restartedp)
        (use-package '("foo" "bar") "baz")
      (is restartedp)
      (is (eq (sym "bar" "sym")
              (sym "baz" "sym"))))))

(with-test (:name :use-package.2)
  (with-packages (("foo" (:export "sym"))
                  ("baz" (:use) (:intern "sym")))
    (with-name-conflict-resolution ((sym "foo" "sym") :restarted restartedp)
        (use-package "foo" "baz")
      (is restartedp)
      (is (eq (sym "foo" "sym")
              (sym "baz" "sym"))))))

(with-test (:name :use-package.2a)
  (with-packages (("foo" (:export "sym"))
                  ("baz" (:use) (:intern "sym")))
    (with-name-conflict-resolution ((sym "baz" "sym") :restarted restartedp)
        (use-package "foo" "baz")
      (is restartedp)
      (is (equal (list (sym "baz" "sym") :internal)
                 (multiple-value-list (sym "baz" "sym")))))))

(with-test (:name :use-package-conflict-set)
  (with-packages (("foo" (:export "sym"))
                  ("qux" (:export "sym"))
                  ("bar" (:intern "sym"))
                  ("baz" (:use) (:import-from "bar" "sym")))
    (let ((conflict-set))
      (block nil
        (handler-bind
            ((sb-ext:name-conflict
              (lambda (condition)
                (setf conflict-set (copy-list
                                    (sb-ext:name-conflict-symbols condition)))
                (return))))
          (use-package '("foo" "qux") "baz")))
      (setf conflict-set
            (sort conflict-set #'string<
                  :key (lambda (symbol)
                         (package-name (symbol-package symbol)))))
      (is (equal (list (sym "bar" "sym") (sym "foo" "sym") (sym "qux" "sym"))
                 conflict-set)))))

;;; EXPORT
(with-test (:name :export.1)
  (with-packages (("foo" (:intern "sym"))
                  ("bar" (:export "sym"))
                  ("baz" (:use "foo" "bar")))
    (with-name-conflict-resolution ((sym "foo" "sym") :restarted restartedp)
        (export (sym "foo" "sym") "foo")
      (is restartedp)
      (is (eq (sym "foo" "sym")
              (sym "baz" "sym"))))))

(with-test (:name :export.1a)
  (with-packages (("foo" (:intern "sym"))
                  ("bar" (:export "sym"))
                  ("baz" (:use "foo" "bar")))
    (with-name-conflict-resolution ((sym "bar" "sym") :restarted restartedp)
        (export (sym "foo" "sym") "foo")
      (is restartedp)
      (is (eq (sym "bar" "sym")
              (sym "baz" "sym"))))))

(with-test (:name :export.ensure-exported)
  (with-packages (("foo" (:intern "sym"))
                  ("bar" (:export "sym"))
                  ("baz" (:use "foo" "bar") (:import-from "bar" "sym")))
    (with-name-conflict-resolution ((sym "foo" "sym") :restarted restartedp)
        (export (sym "foo" "sym") "foo")
      (is restartedp)
      (is (equal (list (sym "foo" "sym") :external)
                 (multiple-value-list (sym "foo" "sym"))))
      (is (eq (sym "foo" "sym")
              (sym "baz" "sym"))))))

(with-test (:name :export.3.intern)
  (with-packages (("foo" (:intern "sym"))
                  ("baz" (:use "foo") (:intern "sym")))
    (with-name-conflict-resolution ((sym "foo" "sym") :restarted restartedp)
        (export (sym "foo" "sym") "foo")
      (is restartedp)
      (is (eq (sym "foo" "sym")
              (sym "baz" "sym"))))))

(with-test (:name :export.3a.intern)
  (with-packages (("foo" (:intern "sym"))
                  ("baz" (:use "foo") (:intern "sym")))
    (with-name-conflict-resolution ((sym "baz" "sym") :restarted restartedp)
        (export (sym "foo" "sym") "foo")
      (is restartedp)
      (is (equal (list (sym "baz" "sym") :internal)
                 (multiple-value-list (sym "baz" "sym")))))))

(with-test (:name :export-conflict.1.only-one-exported)
  (with-packages (("foo" (:intern "sym"))
                  ("bar" (:intern "sym"))
                  ("baz"))
    (handler-bind ((package-error #'continue))
      (with-name-conflict-resolution ((sym "bar" "sym") :restarted restartedp)
          (export (list (sym "foo" "sym") (sym "bar" "sym")) "baz")
        (is restartedp)
        (is (equal (list (sym "bar" "sym") :external)
                   (multiple-value-list (sym "baz" "sym"))))
        (let (result)
          (do-external-symbols (s "baz")
            (push s result))
          (is (= 1 (length result)))
          (is (eql (sym "bar" "sym") (car result))))))))

(with-test (:name :export-conflict.2.only-one-exported)
  (with-packages (("foo" (:intern "sym"))
                  ("bar" (:intern "sym"))
                  ("baz"))
    (handler-bind ((package-error #'continue))
      (with-name-conflict-resolution ((sym "foo" "sym") :restarted restartedp)
          (export (list (sym "foo" "sym") (sym "bar" "sym")) "baz")
        (is restartedp)
        (is (equal (list (sym "foo" "sym") :external)
                   (multiple-value-list (sym "baz" "sym"))))
        (let (result)
          (do-external-symbols (s "baz")
            (push s result))
          (is (= 1 (length result)))
          (is (eql (sym "foo" "sym") (car result))))))))

(with-test (:name (export :name-conflict :restart sb-impl::take-new))
  (with-packages (("old-exporting" (:export "foo"))
                  ("new-exporting" (:intern "foo"))
                  ("using" (:use "old-exporting" "new-exporting")))
    (let* ((old-exporting (find-package "old-exporting"))
           (new-exporting (find-package "new-exporting"))
           (using (find-package "using"))
           (old-symbol (find-symbol "foo" old-exporting))
           (new-symbol (find-symbol "foo" new-exporting)))
      (assert (equal (list old-symbol :inherited)
                     (multiple-value-list (find-symbol "foo" using))))
      (handler-bind ((sb-ext:name-conflict
                       (lambda (condition)
                         (declare (ignore condition))
                         (invoke-restart 'sb-impl::take-new))))
        (export new-symbol new-exporting))
      (assert (equal (list new-symbol :internal)
                     (multiple-value-list (find-symbol "foo" using)))))))

;;; IMPORT
(with-test (:name :import-nil.1)
  (with-packages (("foo" (:use) (:intern "nil"))
                  ("baz" (:use) (:intern "nil")))
    (with-name-conflict-resolution ((sym "foo" "nil") :restarted restartedp)
        (import (list (sym "foo" "nil")) "baz")
      (is restartedp)
      (is (eq (sym "foo" "nil")
              (sym "baz" "nil"))))))

(with-test (:name :import-nil.2)
  (with-packages (("baz" (:use) (:intern "nil")))
    (with-name-conflict-resolution ('cl:nil :restarted restartedp)
        (import '(cl:nil) "baz")
      (is restartedp)
      (is (eq 'cl:nil
              (sym "baz" "nil"))))))

(with-test (:name :import-single-conflict)
  (with-packages (("foo" (:export "nil"))
                  ("bar" (:export "nil"))
                  ("baz" (:use)))
    (let ((conflict-sets '()))
      (handler-bind
          ((sb-ext:name-conflict
            (lambda (condition)
              (push (copy-list (sb-ext:name-conflict-symbols condition))
                    conflict-sets)
              (invoke-restart 'sb-ext:resolve-conflict 'cl:nil))))
        (import (list 'cl:nil (sym "foo" "nil") (sym "bar" "nil")) "baz"))
      (is (eql 1 (length conflict-sets)))
      (is (eql 3 (length (first conflict-sets)))))))

;;; Make sure that resolving a name-conflict in IMPORT doesn't leave
;;; multiple symbols of the same name in the package (this particular
;;; scenario found in 1.0.38.9, but clearly a longstanding issue).
(with-test (:name :import-conflict-resolution)
  (with-packages (("foo" (:export "nil"))
                  ("bar" (:use)))
    (with-name-conflict-resolution ((sym "foo" "nil"))
      (import (list 'cl:nil (sym "foo" "nil")) "bar"))
    (do-symbols (sym "bar")
      (assert (eq sym (sym "foo" "nil"))))))

;;; UNINTERN
(with-test (:name :unintern.1)
  (with-packages (("foo" (:export "sym"))
                  ("bar" (:export "sym"))
                  ("baz" (:use "foo" "bar") (:shadow "sym")))
    (with-name-conflict-resolution ((sym "foo" "sym") :restarted restartedp)
        (unintern (sym "baz" "sym") "baz")
      (is restartedp)
      (is (eq (sym "foo" "sym")
              (sym "baz" "sym"))))))

(with-test (:name :unintern.2)
  (with-packages (("foo" (:intern "sym")))
    (unintern :sym "foo")
    (assert (find-symbol "sym" "foo"))))

;;; WITH-PACKAGE-ITERATOR error signalling had problems
(with-test (:name :with-package-iterator.error)
  (assert (eq :good
              (handler-case
                  (progn
                    (eval '(with-package-iterator (sym :cl-user :foo)
                            (sym)))
                    :bad)
                ((and simple-condition program-error) (c)
                  (assert (equal (list :foo) (simple-condition-format-arguments c)))
                  :good)))))

;; X3J13 writeup HASH-TABLE-PACKAGE-GENERATORS says
;;  "An argument of NIL is treated as an empty list of packages."
;; This used to fail with "NIL does not name a package"
(with-test (:name :with-package-iterator-nil-list)
  (with-package-iterator (iter '() :internal)
    (assert (null (iter)))))

;;; MAKE-PACKAGE error in another thread blocking FIND-PACKAGE & FIND-SYMBOL
(with-test (:name :bug-511072 :skipped-on (not :sb-thread))
  (let* ((p (make-package :bug-511072))
         (sem1 (sb-thread:make-semaphore))
         (sem2 (sb-thread:make-semaphore))
         (t2 (make-join-thread (lambda ()
                                 (handler-bind ((error (lambda (c)
                                                         (sb-thread:signal-semaphore sem1)
                                                         (sb-thread:wait-on-semaphore sem2)
                                                         (abort c))))
                                   (make-package :bug-511072))))))
    (declare (ignore p t2))
    (sb-thread:wait-on-semaphore sem1)
    (with-timeout 10
      (assert (eq 'cons (read-from-string "cl:cons"))))
    (sb-thread:signal-semaphore sem2)))

(defmacro handling ((condition restart-name) form)
  `(handler-bind ((,condition (lambda (c)
                                (declare (ignore c))
                                (invoke-restart ',restart-name))))
     ,form))


(with-test (:name :quick-name-conflict-resolution-import)
  (let (p1 p2)
    (unwind-protect
         (progn
           (setf p1 (make-package "quick-name-conflict-resolution-import.1")
                 p2 (make-package "quick-name-conflict-resolution-import.2"))
           (intern "foo" p1)
           (handling (name-conflict sb-impl::dont-import-it)
             (import (intern "foo" p2) p1))
           (assert (not (eq (intern "foo" p1) (intern "foo" p2))))
           (handling (name-conflict sb-impl::shadowing-import-it)
             (import (intern "foo" p2) p1))
           (assert (eq (intern "foo" p1) (intern "foo" p2))))
      (when p1 (delete-package p1))
      (when p2 (delete-package p2)))))

(with-test (:name :no-quick-name-conflict-resolution-import-two)
  (let ((p (make-package "no-quick-name-conflict-resolution-import-two")))
    (unwind-protect
         (handler-bind ((name-conflict
                          (lambda (c)
                            (declare (ignore c))
                            (assert (not (find-restart 'sb-impl::dont-import-it)))
                            (assert (not (find-restart 'sb-impl::shadowing-import-it)))
                            (invoke-restart 'abort))))
           (restart-case
               (import (list (make-symbol "foo") (make-symbol "foo")) p)
             (abort ())))
      (when p (delete-package p)))))

(with-test (:name :quick-name-conflict-resolution-export.1)
  (let (p1 p2)
    (unwind-protect
         (progn
           (setf p1 (make-package "quick-name-conflict-resolution-export.1a")
                 p2 (make-package "quick-name-conflict-resolution-export.2a"))
           (intern "foo" p1)
           (use-package p2 p1)
           (handling (name-conflict sb-impl::keep-old)
             (export (intern "foo" p2) p2))
           (assert (not (eq (intern "foo" p1) (intern "foo" p2)))))
      (when p1 (delete-package p1))
      (when p2 (delete-package p2)))))

(with-test (:name :quick-name-conflict-resolution-export.2)
  (let (p1 p2)
    (unwind-protect
         (progn
           (setf p1 (make-package "quick-name-conflict-resolution-export.1b")
                 p2 (make-package "quick-name-conflict-resolution-export.2b"))
           (intern "foo" p1)
           (use-package p2 p1)
           (handling (name-conflict sb-impl::take-new)
             (export (intern "foo" p2) p2))
           (assert (eq (intern "foo" p1) (intern "foo" p2))))
      (when p1 (delete-package p1))
      (when p2 (delete-package p2)))))

(with-test (:name :quick-name-conflict-resolution-use-package.1)
  (let (p1 p2)
    (unwind-protect
         (progn
           (setf p1 (make-package "quick-name-conflict-resolution-use-package.1a")
                 p2 (make-package "quick-name-conflict-resolution-use-package.2a"))
           (intern "foo" p1)
           (intern "bar" p1)
           (export (intern "foo" p2) p2)
           (export (intern "bar" p2) p2)
           (handling (name-conflict sb-impl::keep-old)
             (use-package p2 p1))
           (assert (not (eq (intern "foo" p1) (intern "foo" p2))))
           (assert (not (eq (intern "bar" p1) (intern "bar" p2)))))
      (when p1 (delete-package p1))
      (when p2 (delete-package p2)))))

(with-test (:name :quick-name-conflict-resolution-use-package.2)
  (let (p1 p2)
    (unwind-protect
         (progn
           (setf p1 (make-package "quick-name-conflict-resolution-use-package.1b")
                 p2 (make-package "quick-name-conflict-resolution-use-package.2b"))
           (intern "foo" p1)
           (intern "bar" p1)
           (export (intern "foo" p2) p2)
           (export (intern "bar" p2) p2)
           (handling (name-conflict sb-impl::take-new)
             (use-package p2 p1))
           (assert (eq (intern "foo" p1) (intern "foo" p2)))
           (assert (eq (intern "bar" p1) (intern "bar" p2))))
      (when p1 (delete-package p1))
      (when p2 (delete-package p2)))))

(with-test (:name :no-quick-name-conflict-resolution-use-package-two)
  (let (p1 p2 p3)
    (unwind-protect
         (progn
           (setf p1 (make-package "no-quick-name-conflict-resolution-use-package-two.1")
                 p2 (make-package "no-quick-name-conflict-resolution-use-package-two.2")
                 p3 (make-package "no-quick-name-conflict-resolution-use-package-two.3"))
           (export (intern "foo" p1) p1)
           (export (intern "foo" p2) p2)
           (handler-bind ((name-conflict
                            (lambda (c)
                              (declare (ignore c))
                              (assert (not (find-restart 'sb-impl::keep-old)))
                              (assert (not (find-restart 'sb-impl::take-new)))
                              (invoke-restart 'abort))))
             (restart-case
                 (use-package (list p1 p2) p3)
               (abort ()))))
      (when p1 (delete-package p1))
      (when p2 (delete-package p2))
      (when p3 (delete-package p3)))))

(with-test (:name (:package-at-variance-restarts :shadow))
  (let ((p nil)
        (*on-package-variance* '(:error t)))
    (unwind-protect
         (progn
           (setf p (eval `(defpackage :package-at-variance-restarts.1
                            (:use :cl)
                            (:shadow "cons"))))
           (handling (sb-kernel::package-at-variance-error sb-impl::keep-them)
             (eval `(defpackage :package-at-variance-restarts.1
                      (:use :cl))))
           (assert (not (eq 'cl:cons (intern "cons" p))))
           (handling (sb-kernel::package-at-variance-error sb-impl::drop-them)
             (eval `(defpackage :package-at-variance-restarts.1
                      (:use :cl))))
           (assert (eq 'cl:cons (intern "cons" p))))
      (when p (delete-package p)))))

(with-test (:name (:package-at-variance-restarts :use))
  (let ((p nil)
        (*on-package-variance* '(:error t)))
    (unwind-protect
         (progn
           (setf p (eval `(defpackage :package-at-variance-restarts.2
                            (:use :cl))))
           (handling (sb-kernel::package-at-variance-error sb-impl::keep-them)
             (eval `(defpackage :package-at-variance-restarts.2
                      (:use))))
           (assert (eq 'cl:cons (intern "cons" p)))
           (handling (sb-kernel::package-at-variance-error sb-impl::drop-them)
             (eval `(defpackage :package-at-variance-restarts.2
                      (:use))))
           (assert (not (eq 'cl:cons (intern "cons" p)))))
      (when p (delete-package p)))))

(with-test (:name (:package-at-variance-restarts :export))
  (let ((p nil)
        (*on-package-variance* '(:error t)))
    (unwind-protect
         (progn
           (setf p (eval `(defpackage :package-at-variance-restarts.4
                            (:export "foo"))))
           (handling (sb-kernel::package-at-variance-error sb-impl::keep-them)
             (eval `(defpackage :package-at-variance-restarts.4)))
           (assert (eq :external (nth-value 1 (find-symbol "foo" p))))
           (handling (sb-kernel::package-at-variance-error sb-impl::drop-them)
             (eval `(defpackage :package-at-variance-restarts.4)))
           (assert (eq :internal (nth-value 1 (find-symbol "foo" p)))))
      (when p (delete-package p)))))

(with-test (:name (:package-at-variance-restarts :implement))
  (let ((p nil)
        (*on-package-variance* '(:error t)))
    (unwind-protect
         (progn
           (setf p (eval `(defpackage :package-at-variance-restarts.5
                            (:implement :sb-int))))
           (handling (sb-kernel::package-at-variance-error sb-impl::keep-them)
             (eval `(defpackage :package-at-variance-restarts.5)))
           (assert (member p (package-implemented-by-list :sb-int)))
           (handling (sb-kernel::package-at-variance-error sb-impl::drop-them)
             (eval `(defpackage :package-at-variance-restarts.5)))
           (assert (not (member p (package-implemented-by-list :sb-int)))))
      (when p (delete-package p)))))

(with-test (:name (:delete-package :implementation-package))
  (let (p1 p2)
    (unwind-protect
         (progn
           (setf p1 (make-package "delete-package/implementation-package.1")
                 p2 (make-package "delete-package/implementation-package.2"))
           (add-implementation-package p2 p1)
           (assert (= 1 (length (package-implemented-by-list p1))))
           (delete-package p2)
           (assert (= 0 (length (package-implemented-by-list p1)))))
      (when p1 (delete-package p1))
      (when p2 (delete-package p2)))))

(with-test (:name (:delete-package :implementated-package))
  (let (p1 p2)
    (unwind-protect
         (progn
           (setf p1 (make-package "delete-package/implemented-package.1")
                 p2 (make-package "delete-package/implemented-package.2"))
           (add-implementation-package p2 p1)
           (assert (= 1 (length (package-implements-list p2))))
           (delete-package p1)
           (assert (= 0 (length (package-implements-list p2)))))
      (when p1 (delete-package p1))
      (when p2 (delete-package p2)))))

(with-test (:name :package-local-nicknames)
  ;; Clear slate
  (without-package-locks
    (when (find-package :package-local-nicknames-test-1)
      (delete-package :package-local-nicknames-test-1))
    (when (find-package :package-local-nicknames-test-2)
      (delete-package :package-local-nicknames-test-2)))
  (eval `(defpackage :package-local-nicknames-test-1
           (:local-nicknames (:l :cl) (:sb :sb-ext))))
  (eval `(defpackage :package-local-nicknames-test-2
           (:export "cons")))
  ;; Introspection
  (let ((alist (package-local-nicknames :package-local-nicknames-test-1)))
    (assert (equal (cons "l" (find-package "cl")) (assoc "l" alist :test 'string=)))
    (assert (equal (cons "sb" (find-package "sb-ext")) (assoc "sb" alist :test 'string=)))
    (assert (eql 2 (length alist))))
  ;; Usage
  (let ((*package* (find-package :package-local-nicknames-test-1)))
    (let ((cons0 (read-from-string "l:cons"))
          (exit0 (read-from-string "sb:exit"))
          (cons1 (find-symbol "cons" :l))
          (exit1 (find-symbol "exit" :sb))
          (cl (find-package :l))
          (sb (find-package :sb)))
      (assert (eq 'cons cons0))
      (assert (eq 'cons cons1))
      (assert (equal "l:cons" (prin1-to-string cons0)))
      (assert (eq 'sb-ext:exit exit0))
      (assert (eq 'sb-ext:exit exit1))
      (assert (equal "sb:exit" (prin1-to-string exit0)))
      (assert (eq cl (find-package :common-lisp)))
      (assert (eq sb (find-package :sb-ext)))))
  ;; Can't add same name twice for different global names.
  (assert (eq :oopsie
              (handler-case
                  (add-package-local-nickname :l :package-local-nicknames-test-2
                                              :package-local-nicknames-test-1)
                (error ()
                  :oopsie))))
  ;; But same name twice is OK.
  (add-package-local-nickname :l :cl :package-local-nicknames-test-1)
  ;; Removal.
  (assert (remove-package-local-nickname :l :package-local-nicknames-test-1))
  (let ((*package* (find-package :package-local-nicknames-test-1)))
    (let ((exit0 (read-from-string "sb:exit"))
          (exit1 (find-symbol "exit" :sb))
          (sb (find-package :sb)))
      (assert (eq 'sb-ext:exit exit0))
      (assert (eq 'sb-ext:exit exit1))
      (assert (equal "sb:exit" (prin1-to-string exit0)))
      (assert (eq sb (find-package :sb-ext)))
      (assert (not (find-package :l)))))
  ;; Adding back as another package.
  (assert (eq (find-package :package-local-nicknames-test-1)
              (add-package-local-nickname :l :package-local-nicknames-test-2
                                          :package-local-nicknames-test-1)))
  (let ((*package* (find-package :package-local-nicknames-test-1)))
    (let ((cons0 (read-from-string "l:cons"))
          (exit0 (read-from-string "sb:exit"))
          (cons1 (find-symbol "cons" :l))
          (exit1 (find-symbol "exit" :sb))
          (cl (find-package :l))
          (sb (find-package :sb)))
      (assert (eq cons0 cons1))
      (assert (not (eq 'cons cons0)))
      (assert (eq (find-symbol "cons" :package-local-nicknames-test-2)
                  cons0))
      (assert (equal "l:cons" (prin1-to-string cons0)))
      (assert (eq 'sb-ext:exit exit0))
      (assert (eq 'sb-ext:exit exit1))
      (assert (equal "sb:exit" (prin1-to-string exit0)))
      (assert (eq cl (find-package :package-local-nicknames-test-2)))
      (assert (eq sb (find-package :sb-ext)))))
  ;; Interaction with package locks.
  (lock-package :package-local-nicknames-test-1)
  (assert (eq :package-oopsie
              (handler-case
                  (add-package-local-nickname :c :sb-c :package-local-nicknames-test-1)
                (package-lock-violation ()
                  :package-oopsie))))
  (assert (eq :package-oopsie
              (handler-case
                  (remove-package-local-nickname :l :package-local-nicknames-test-1)
                (package-lock-violation ()
                  :package-oopsie))))
  (unlock-package :package-local-nicknames-test-1)
  (add-package-local-nickname :c :sb-c :package-local-nicknames-test-1)
  (remove-package-local-nickname :l :package-local-nicknames-test-1))

(defmacro with-tmp-packages (bindings &body body)
  `(let ,(mapcar #'car bindings)
     (unwind-protect
          (progn
            (setf ,@(apply #'append bindings))
            ,@body)
       ,@(mapcar (lambda (p)
                   `(when ,p (delete-package ,p)))
                 (mapcar #'car bindings)))))

(with-test (:name (:delete-package :locally-nicknames-others))
  (with-tmp-packages ((p1 (make-package "locally-nicknames-others"))
                      (p2 (make-package "locally-nicknamed-by-others")))
    (add-package-local-nickname :foo p2 p1)
    (assert (equal (list p1) (package-locally-nicknamed-by-list p2)))
    (delete-package p1)
    (assert (not (package-locally-nicknamed-by-list p2)))))

(with-test (:name (:delete-package :locally-nicknamed-by-others))
  (with-tmp-packages ((p1 (make-package "locally-nicknames-others"))
                      (p2 (make-package "locally-nicknamed-by-others")))
    (add-package-local-nickname :foo p2 p1)
    (assert (package-local-nicknames p1))
    (delete-package p2)
    (assert (not (package-local-nicknames p1)))))

(with-test (:name :own-name-as-local-nickname)
  (with-tmp-packages ((p1 (make-package "own-name-as-nickname1"))
                      (p2 (make-package "own-name-as-nickname2")))
    (assert (eq :oops
                (handler-case
                    (add-package-local-nickname :own-name-as-nickname1 p2 p1)
                  (error ()
                    :oops))))
    (handler-bind ((error #'continue))
      (add-package-local-nickname :own-name-as-nickname1 p2 p1))
    (assert (eq (intern "foo" p2)
                (let ((*package* p1))
                  (intern "foo" :own-name-as-nickname1))))))

(with-test (:name :own-nickname-as-local-nickname)
  (with-tmp-packages ((p1 (make-package "own-nickname-as-nickname1"
                                        :nicknames '("own-nickname")))
                      (p2 (make-package "own-nickname-as-nickname2")))
    (assert (eq :oops
                (handler-case
                    (add-package-local-nickname :own-nickname p2 p1)
                  (error ()
                    :oops))))
    (handler-bind ((error #'continue))
      (add-package-local-nickname :own-nickname p2 p1))
    (assert (eq (intern "foo" p2)
                (let ((*package* p1))
                  (intern "foo" :own-nickname))))))

(with-test (:name (add-package-local-nickname :nickname-conflict :restart sb-impl::keep-old))
  (with-tmp-packages ((p1 (make-package "nickname-conflict1"))
                      (p2 (make-package "nickname-conflict2"))
                      (p3 (make-package "nickname-conflict3")))
    (assert (eq p3 (add-package-local-nickname #1="n" p1 p3)))
    (handler-bind ((error (lambda (condition)
                            (declare (ignore condition))
                            (invoke-restart 'sb-impl::keep-old))))
      (assert (eq p3 (add-package-local-nickname #1# p2 p3))))
    (assert (eq p1 (cdr (assoc "n" (package-local-nicknames p3) :test #'string=))))))

(defun random-package-name (min max)
  (let* ((s (make-string (+ min (random (- max min))))))
    (dotimes (i (length s) s)
      (setf (char s i) (code-char (+ (char-code #\A) (random 26)))))))

;;; Hammer on the somewhat intricate structure that maintains the bidirection mapping
;;; between PLNs and packages, and PLN ID to package.
(with-test (:name :pln-data-structure-bashing)
  (with-tmp-packages ((referencing-pkg (make-package "foo")))
    (prog (plns)
       (dotimes (i 40)
         (let ((package (make-package (random-package-name 10 12)))
               (local-nick (random-package-name 3 6)))
           (push (cons local-nick package) plns)
           (add-package-local-nickname local-nick package referencing-pkg)))
       iterate
       ;; Test all 3 directions of the mapping
       (dolist (entry plns)
         ;; local nickname to package
         (assert (eq (sb-impl::pkgnick-search-by-name (car entry) referencing-pkg)
                     (cdr entry)))
         ;; numeric id to package
         (let ((id (sb-int:info-gethash (car entry) (car sb-impl::*package-nickname-ids*))))
           (assert (eq (sb-impl::pkgnick-search-by-id id referencing-pkg)
                       (cdr entry))))
         ;; package to local nickname
         (assert (string= (sb-impl::package-local-nickname (cdr entry)
                                                           referencing-pkg)
                          (car entry))))
       ;; Delete a random package that has a local nickname
       (let ((entry (nth (random (length plns)) plns)))
         (delete-package (cdr entry))
         ;; Deletion removes from local nicknames on attempted lookup
         (assert (not (sb-impl::find-package-using-package (car entry) referencing-pkg)))
         (setq plns (delete entry plns))
         (assert (= (length (car (sb-impl::package-%local-nicknames referencing-pkg)))
                    (* 2 (length plns)))))
       (when plns (go iterate)))))

(defun intern-in-fixed-pkg-designator (x) (intern x "pweln"))
(compile 'intern-in-fixed-pkg-designator)

(with-test (:name :cached-find-package)
  (with-tmp-packages
      ((p1 (make-package "pkg-with-exceedingly-long-name"))
       (p2 (make-package "pkg-which-everyone-loves-now" :nicknames '("pweln")))
       (p3 (defpackage "userpkg"
             (:local-nicknames ("pweln" "pkg-with-exceedingly-long-name")
                               ("foocl" "common-lisp")))))
      (let ((s (intern-in-fixed-pkg-designator "a")))
        (assert (eq (symbol-package s) p2))) ; global PWELN package
      (let ((s (let ((*package* p3))
                 (intern-in-fixed-pkg-designator "a"))))
        (assert (eq (symbol-package s) p1))) ; local PWELN package
      (delete-package p1) ; will lazily delete "inbound" nicknames
      (let ((s (let ((*package* p3))
                 (intern-in-fixed-pkg-designator "a"))))
        (assert (eq (symbol-package s) p2))))) ; global PWELN package

(with-test (:name :delete-package-restart)
  (let* (ok
         (result
           (handler-bind
               ((sb-kernel:simple-package-error
                  (lambda (c)
                    (setf ok t)
                    (continue c))))
             (delete-package (gensym)))))
    (assert ok)
    (assert (not result))))

;; WITH-PACKAGE-ITERATOR isn't well-exercised by tests (though LOOP uses it)
;; so here's a basic correctness test with some complications involving
;; shadowing symbols.
(make-package "fooformat" :use '("cl"))
(export 'fooformat::format-error 'fooformat)
(export 'fooformat::%compiler-walk-format-string 'fooformat)
(make-package "p1" :use '("fooformat"))
(make-package "p2")
(export 'p1::foo 'p1)
(shadow "format-error" 'p1)
(make-package "a" :use '("fooformat" "p1" "p2"))
(shadow '("prog2" "foo") 'a)
(intern "blah" "p2")
(export 'p2::(foo bar baz) 'p2)
(export 'a::goodfun 'a)

(with-test (:name :with-package-iterator)
  (let ((tests '((:internal) (:external) (:inherited)
                 (:internal :inherited)
                 (:internal :external)
                 (:external :inherited)
                 (:internal :external :inherited)))
        (maximum-answer
         '(;; symbols visible in A
           (a::prog2 :internal "a")
           (a::foo :internal "a")
           (a:goodfun :external "a")
           (p2:bar :inherited "a")
           (p2:baz :inherited "a")
           (fooformat:%compiler-walk-format-string :inherited "a")
           (fooformat:format-error :inherited "a")
           ;; ... P1
           (p1:foo :external "p1")
           (p1::format-error :internal "p1")
           (fooformat:%compiler-walk-format-string :inherited "p1")
           ;; ... P2
           (p2::blah :internal "p2")
           (p2:foo :external "p2")
           (p2:bar :external "p2")
           (p2:baz :external "p2"))))
    ;; Compile a new function to test each combination of
    ;; accessibility-kind since the macro doesn't eval them.
    (dolist (access tests)
      ; (print `(testing ,access))
      (let ((f (compile
                nil
                `(lambda ()
                   (with-package-iterator (iter '(p1 a p2) ,@access)
                     (let (res)
                       (loop
                        (multiple-value-bind (foundp sym access pkg) (iter)
                          (if foundp
                              (push (list sym access (package-name pkg)) res)
                              (return))))
                       res))))))
        (let ((answer (funcall f))
              (expect (remove-if-not (lambda (x) (member (second x) access))
                                     maximum-answer)))
          ;; exactly as many results as expected
          (assert (equal (length answer) (length expect)))
          ;; each result is right
          (assert (equal (length (intersection answer expect :test #'equal))
                         (length expect))))))))

;; Assert that changes in size of a symbol-hashset's symbol vector
;; do not cause WITH-PACKAGE-ITERATOR to crash. The vector shouldn't grow,
;; because it is not permitted to INTERN new symbols, but it can shrink
;; because it is expressly permitted to UNINTERN the current symbol.
;; (In fact we allow INTERN, but that's beside the point)
(with-test (:name :with-package-iterator-and-mutation)
  (flet ((table-size (pkg)
           (length (sb-impl::symtbl-cells
                    (sb-impl::package-internal-symbols pkg)))))
    (let* ((p (make-package (string (gensym))))
           (initial-table-size (table-size p))
           (strings
            '("a" "b" "c" "d" "e" "f" "g" "h" "i" "j" "k" "l" "m")))
      (dolist (x strings)
        (intern x p))
      (let ((grown-table-size (table-size p)))
        (assert (> grown-table-size initial-table-size))
        (let ((n 0))
          (with-package-iterator (iter p :internal)
            (loop (multiple-value-bind (foundp sym) (iter)
                    (cond (foundp
                           (incf n)
                           (unintern sym p))
                          (t
                           (return)))))
            (assert (= n (length strings)))
            ;; while we're at it, assert that calling the iterator
            ;; a couple more times returns nothing.
            (dotimes (i 2)
              (assert (not (iter))))))
        (let ((shrunk-table-size (table-size p)))
          (assert (< shrunk-table-size grown-table-size)))))))

(with-test (:name :symbol-externalp)
  (with-package-iterator (iter (list-all-packages) :internal :external)
    (loop
        (multiple-value-bind (foundp sym access pkg) (iter)
          (unless foundp (return))
          (when (eq access :external)
            (assert (sb-impl::symbol-externalp sym pkg)))))))

;; example from CLHS
(with-test (:name :do-symbols-block-scope)
  (assert (eq t
              (block nil
                (do-symbols (s (or (find-package "frob") (return nil)))
                  (print s))
                t))))

(with-test (:name :export-inaccessible-lookalike)
  (make-package "e1")
  (make-package "e2")
  (export (intern "a" "e2") 'e2)
  (multiple-value-bind (answer condition)
      (ignore-errors  (export (intern "a" "e1") 'e2))
    (assert (and (not answer)
                 (and (typep condition 'sb-kernel:simple-package-error)
                      (search "not accessible"
                              (simple-condition-format-control condition)))))))

;; Concurrent FIND-SYMBOL was adversely affected by package rehash.
;; It's slightly difficult to show that this is fixed, because this
;; test only sometimes failed prior to the fix. Now it never fails though.
(with-test (:name :concurrent-find-symbol :skipped-on (not :sb-thread))
 (let ((pkg (make-package (gensym)))
       (threads)
       (names)
       (run nil))
   (dotimes (i 50)
     (let ((s (string (gensym "fred"))))
       (push s names)
       (intern s pkg)))
   (dotimes (i 5)
     (push (sb-thread:make-thread
            (lambda ()
              (wait-for run)
              (let ((n-missing 0))
                (dotimes (i 10 n-missing)
                  (dolist (name names)
                    (unless (find-symbol name pkg)
                      (incf n-missing)))))))
           threads))
   (setq run t)
   ;; Interning new symbols can't cause the pre-determined
   ;; 50 names to transiently disappear.
   (let ((s (make-string 3))
         (alphabet "abcdefghijklmnopqrstuvwxyz012345"))
     (dotimes (i (expt 32 3))
       (setf (char s 0) (char alphabet (ldb (byte 5 10) i))
             (char s 1) (char alphabet (ldb (byte 5  5) i))
             (char s 2) (char alphabet (ldb (byte 5  0) i)))
       (intern s pkg)))
   (let ((tot-missing 0))
     (dolist (thread threads (assert (zerop tot-missing)))
       (incf tot-missing (sb-thread:join-thread thread))))))

(with-test (:name :defpackage-multiple-nicknames)
  (let* ((name1 (string (gensym "g")))
         (name2 (string (gensym "g")))
         (names (package-nicknames
                 (eval `(defpackage ,(gensym)
                          (:nicknames ,name1)
                          (:nicknames ,name2))))))
    (assert (or (equal
                 names
                 (list name1 name2))
                (equal
                 names
                 (list name2 name1))))))

(with-test (:name (defpackage :local-nicknames :lock))
  (destructuring-bind (name1 name2 name3)
      (loop :repeat 3 :collect (string (gensym "g")))
    (let ((package1 (eval `(defpackage ,name1)))
          (package2 (eval `(defpackage ,name2
                             (:local-nicknames (,name3 ,name1))
                             (:lock t)))))
      (assert (equal (package-local-nicknames package2) `((,name3 . ,package1))))
      (assert (package-locked-p package2)))))

(with-test (:name :locally-nicknamed-by-dedup)
  (with-tmp-packages
      ((p1 (make-package "longname.sample.fred"))
       (p2 (defpackage "baz"
             (:local-nicknames (:fred "longname.sample.fred")
                               (:f "longname.sample.fred")))))
    (assert (equal (package-locally-nicknamed-by-list "longname.sample.fred")
                   (list (find-package "baz"))))))

;;; Now a possibly useless test on an essentially useless function.
;;; But we may as well get it right - assert that GENTEMP returns
;;; a symbol that definitely did not exist in the specified package
;;; even if multiple threads are calling it simultaneously.

;;; We'll create about 25000 symbols, and mark the ones that were returned
;;; by GENTEMP. Because *GENTEMP-COUNTER* isn't synchronized, but INTERN is,
;;; returning an indicator of whether it created a symbol, it's simple enough
;;; to make GENTEMP not accidentally return a symbol created by someone else.

;;; Use array of fixnums because there're no atomic ops on array of word.
;;; This is either 58000 useful bits or 126000 bits depending on word size.
(defglobal *scoreboard* (make-array 2000 :initial-element 0))
(defglobal *testpkg* (make-package "a-nice-package"))

(defun hammer-on-gentemp (package n-iter)
  (dotimes (i n-iter)
    (let ((index (parse-integer (string (gentemp "t" package)) :start 1)))
      ;; Mark this index in the scoreboard, failing if already set.
      (multiple-value-bind (elt-index bit-index)
          (floor index sb-vm:n-positive-fixnum-bits)
        (let ((old (svref *scoreboard* elt-index)))
          (loop
           (when (logbitp bit-index old) (return-from hammer-on-gentemp :fail))
           (let ((actual-old
                  (cas (svref *scoreboard* elt-index)
                       old (logior old (ash 1 bit-index)))))
             (if (eq old actual-old) (return))
             (setq old actual-old))))))))

;; This test would consistently fail when GENTEMP first called FIND-SYMBOL
;; and then INTERN when FIND-SYMBOL said that it found no symbol.
(with-test (:name (gentemp :threadsafety) :skipped-on (not :sb-thread))
  (let ((n-threads 5)
        (n-iter 1000)
        (threads))
    (dotimes (i n-threads)
      (push (sb-thread:make-thread #'hammer-on-gentemp
                                   :arguments (list *testpkg* n-iter))
            threads))
    (let ((results (mapcar #'sb-thread:join-thread threads)))
      (assert (not (find :fail results))))))

;;; This test is a bit weak in that prior to the fix for what it tests,
;;; it didn't fail often enough to convincingly show that there was a problem.
;;; Nonetheless it did sometimes fail, and now should never fail.
(with-test (:name :concurrent-intern-bad-published-symbol-package
                  ;; No point in wasting time on concurrency bugs otherwise
                  :skipped-on (not :sb-thread))
  ;; Confirm that the compiler does not know that KEYWORDICATE
  ;; returns a KEYWORD (so the answer isn't constant-folded)
  (assert (sb-kernel:type= (sb-int:info :function :type 'sb-int:keywordicate)
                           (sb-kernel:specifier-type '(function * (values t &optional)))))
  (let ((sema (sb-thread:make-semaphore))
        (n-threads 10))
    (dotimes (i 10) ; number of trials
      (let ((threads))
        (dotimes (i n-threads)
          (push (make-join-thread
                 (lambda ()
                   (sb-thread:wait-on-semaphore sema)
                   (keywordp (sb-int:keywordicate "blub"))))
                threads))
        (sb-thread:signal-semaphore sema n-threads)
        (let ((count 0))
          (dolist (thread threads)
            (when (sb-thread:join-thread thread) (incf count)))
          (unintern (sb-int:keywordicate "blub") "keyword")
          (assert (= count n-threads)))))))

(with-test (:name :name-conflict-non-pretty-message)
  (make-package "sillypackage1")
  (export (intern "asillysym" 'sillypackage1) 'sillypackage1)
  (make-package "sillypackage2")
  (export (intern "asillysym" 'sillypackage2) 'sillypackage2)
  (use-package 'sillypackage1)
  (handler-case (use-package 'sillypackage2)
    (name-conflict (c) ; No silly string in the result
      (assert (not (search "symbols:silly"
                           (write-to-string c :pretty nil :escape nil)))))
    (condition () (error "should not get here"))
    (:no-error (c) (declare (ignore c)) (error "should not get here"))))

;; git revision f7d1550c0e16262f28213c9e3c048f42e3f0b476 broke find-all-symbols
(with-test (:name :find-all-symbols)
  (find-all-symbols "fixnum"))

(defun foo-intern (x) (intern x "pkg-a"))
(compile 'foo-intern)
;;; Basic smoke test of compiler transform of INTERN
(with-test (:name :cached-find-package)
  (assert-error (foo-intern "x"))
  (make-package "pkg-a")
  (locally (declare (notinline intern find-symbol))
    (assert (eq (foo-intern "x") (find-symbol "x" "pkg-a")))
    (delete-package "pkg-a")
    (make-package "pkg-b" :nicknames '("pkg-a"))
    (assert (eq (foo-intern "x") (find-symbol "x" "pkg-b")))))

;;; The concept behind the intricate storage representation of local nicknames
;;; was that adding a nickname does not create a strong reference to the
;;; nicknamed package, but nonetheless avoids having to do a FIND-PACKAGE
;;; on its actual name. This is efficient, but it is complicated because
;;; it involves weak objects. Here is a test which asserts that.
;;; [It probably would have been fine to penalize DELETE-PACKAGE by forcing
;;; it to scan all other packages for local nicknames of the deleted one,
;;; but I guess I didn't want to do that. But I wonder if it might be possible
;;; to reduce the complexity now that we have package IDs.]
(defvar *the-weak-ptr*) ; to determine that the test worked
(defun prepare-nickname-weakness-test ()
  (setq *the-weak-ptr* (make-weak-pointer (make-package "somepackage")))
  (make-package "mypkg" :use '("cl"))
  (add-package-local-nickname "sp" "somepackage" "mypkg")
  (intern "zook" "somepackage")
  (let ((*package* (find-package "mypkg")))
    (assert (eq (find-symbol "zook" "sp")
                (find-symbol "zook" "somepackage")))))

(with-test (:name :local-nicknames-like-weak-pointers)
  (prepare-nickname-weakness-test)
  ;; Check that SP is a local nickname
  (assert (let ((*package* (find-package "mypkg"))) (find-symbol "zook" "sp")))
  ;;; But not a global name of any package
  (assert-error (find-symbol "zook" "sp"))
  (delete-package "somepackage")
  ;; Assert that the local nickname vector has not yet removed the
  ;; deleted package. DELETE-PACKAGE does not scan all packages to adjust
  ;; their local nicknames. (There's no "locally nicknamed by" accessor so it
  ;; definitely would need to visit all packages which I didn't like.
  ;; It wouldn't be the worst thing, but I opted not to store a reverse lookup)
  ;; Rather interestingly, this operation overwrites a words of the control stack
  ;; that might otherwise randomly contain the very package that got deleted.
  (assert (= (sb-int:weak-vector-len
              (cdr (sb-impl::package-%local-nicknames (find-package "mypkg"))))
             2))
  (sb-sys:scrub-control-stack)
  (gc :full t)
  ;; Asserting that the weak pointer gets splatted _before_ doing the next FIND-SYMBOL
  ;; confirms that the nickname representation did not store a strong reference
  ;; to #<SOMEPACKAGE>. Package-local nicknames are necessarily purged of any deleted
  ;; packages just-in-time, so the assertion would not demonstrate anything if run
  ;; _after_ calling FIND-SYMBOL. I don't know why this fails on #+win32, SEARCH-ROOTS
  ;; did not return a path, so there must also be a deficiency in that.
  #-win32 (assert (not (weak-pointer-value *the-weak-ptr*)))
  (assert-error (let ((*package* (find-package "mypkg")))
                  ;; the nickname magically went away!
                  (find-symbol "zook" "sp"))))

;;; This is probably, strictly speaking, non-conforming code according
;;; to ANSI 3.2.4.4 under item 1 for symbol, taking package "same"ness
;;; to mean EQness.
(with-test (:name :defpackage-rename-package-redefpackage)
  (ctu:file-compile
   `((eval-when (:compile-toplevel :load-toplevel :execute)
       (when (find-package "defpackage4")
         (rename-package "defpackage4" "defpackage4")))
     (defpackage "defpackage4"
       (:use :cl))
     (in-package "defpackage4")
     (eval-when (:compile-toplevel :load-toplevel :execute)
       (export '(f))))
   :load t)
  (assert (eq (nth-value 1 (find-symbol "f" "defpackage4"))
              :external)))

(with-test (:name :defpackage-rename-package)
  (delete-package "bar")
  (ctu:file-compile
   `((eval-when (:compile-toplevel :load-toplevel :execute)
       (cond
         ((find-package "foo")
          (rename-package "foo"
                          "bar"))
         ((not (find-package "bar"))
          (make-package "bar" :use '("cl")))))

     (in-package "bar")

     (defun stable-union (bar) bar))
   :before-load (lambda ()
                  (delete-package "bar")
                  (defpackage foo (:use :cl)))
   :load t)
  (assert (find-symbol "stable-union" "bar"))
  (delete-package "bar"))

(with-test (:name :defpackage-rename-package-symbol-conflict)
  (with-scratch-file (fasl2 "fasl")
    (compile-file "package-test-2.lisp" :output-file fasl2)
    (delete-package "bar")
    (with-scratch-file (fasl1 "fasl")
      (compile-file "package-test-1.lisp" :output-file fasl1)
      (load fasl2)))
  (assert (eq (symbol-package (find-symbol "baz" "bar"))
              (find-package "bar")))
  (assert (eq (funcall (find-symbol "baz" "bar"))
              :good))
  (delete-package "bar"))

(with-test (:name :defpackage-rename-package-preserve-externals)
  (with-scratch-file (fasl4 "fasl")
    (compile-file "package-test-4.lisp" :output-file fasl4)
    (delete-package "foo-new")
    (with-scratch-file (fasl3 "fasl")
      (compile-file "package-test-3.lisp" :output-file fasl3)
      (load fasl4)))
  (assert (eq (nth-value 1 (find-symbol "bar" "foo-new"))
              :external))
  (delete-package "foo-new"))

(with-test (:name :defpackage-delete-package-redefpackage-fasloader)
  (with-scratch-file (fasl5 "fasl")
    (compile-file "package-test-5.lisp" :output-file fasl5)
    (load fasl5)
    (if (find-package "bar-drrfl") (delete-package "bar-drrfl"))
    (with-scratch-file (fasl6 "fasl")
      (compile-file "package-test-6.lisp" :output-file fasl6)
      (load fasl6)
      (load fasl6))
    (delete-package "bar-drrfl")))

;;; We were not creating fasls correctly when a file defining a
;;; package was compiled twice, since we were relying on the compile
;;; time effect of that happening to change the behavior of what code
;;; to put in the same component.
(with-test (:name :make-package-compile-twice)
  (with-scratch-file (fasl7 "fasl")
    (compile-file "package-test-7.lisp" :output-file fasl7)
    (compile-file "package-test-7.lisp" :output-file fasl7)
    (delete-package "compile-twice")
    (load fasl7)
    (delete-package "compile-twice")))

;;; It is legal to export or unexport a symbol in the process of
;;; iteration, since that does not change the set of symbols interned
;;; in any package.

(with-test (:name (do-symbols export))
  (when (find-package "som") (delete-package "som"))
  (let* ((package (make-package "som" :use nil))
         (mmm (intern "*mmm*" package))
         (sym (intern "sym" package)))
    (let (result)
      (do-symbols (s package)
        (export s package)
        (push s result))
      (assert (member mmm result))
      (assert (member sym result))
      (assert (= (length result) 2)))))

(with-test (:name (with-package-iterator :internal export))
  (when (find-package "som") (delete-package "som"))
  (let* ((package (make-package "som" :use nil))
         (mmm (intern "*mmm*" package))
         (sym (intern "sym" package)))
    (let (result)
      (with-package-iterator (iter package :internal)
        (loop
         (multiple-value-bind (flag symbol accessibility package)
             (iter)
           (unless flag (return nil))
           (assert (eql accessibility :internal))
           (export symbol package)
           (push symbol result))))
      (assert (member mmm result))
      (assert (member sym result))
      (assert (= (length result) 2)))))

(with-test (:name (with-package-iterator :internal :external export))
  (when (find-package "som") (delete-package "som"))
  (let* ((package (make-package "som" :use nil))
         (mmm (intern "*mmm*" package))
         (sym (intern "sym" package)))
    (let (result)
      (with-package-iterator (iter package :internal :external)
        (loop
         (multiple-value-bind (flag symbol accessibility package)
             (iter)
           (unless flag (return nil))
           (assert (eql accessibility :internal))
           (export symbol package)
           (push symbol result))))
      (assert (member mmm result))
      (assert (member sym result))
      (assert (= (length result) 2)))))

(with-test (:name (do-symbols unexport))
  (when (find-package "som") (delete-package "som"))
  (let* ((package (make-package "som" :use nil))
         (mmm (intern "*mmm*" package))
         (sym (intern "sym" package)))
    (export mmm package)
    (export sym package)
    (let (result)
      (do-symbols (s package)
        (unexport s package)
        (push s result))
      (assert (member mmm result))
      (assert (member sym result))
      (assert (= (length result) 2)))))

(with-test (:name (with-package-iterator :internal :external unexport))
  (when (find-package "som") (delete-package "som"))
  (let* ((package (make-package "som" :use nil))
         (mmm (intern "*mmm*" package))
         (sym (intern "sym" package)))
    (export mmm package)
    (export sym package)
    (let (result)
      (with-package-iterator (iter package :internal :external)
        (loop
         (multiple-value-bind (flag symbol accessibility package)
             (iter)
           (unless flag (return nil))
           (assert (eql accessibility :external))
           (unexport symbol package)
           (push symbol result))))
      (assert (member mmm result))
      (assert (member sym result))
      (assert (= (length result) 2)))))

(with-test (:name :defpackage-nicknames-not-additive)
  (defpackage "pnn" (:nicknames "pnick" "pnick2"))
  (defpackage "pnn" (:nicknames "nn"))
  (assert (= (length (package-nicknames "pnn")) 1)))
