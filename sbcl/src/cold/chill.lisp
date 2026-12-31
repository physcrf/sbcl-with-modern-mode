;;;; This file is not used at cold load time. Instead, it can be
;;;; loaded into an initialized SBCL to get it into a nostalgic frame
;;;; of mind, remembering the way things were in cold init, so that it
;;;; can READ code which is ordinarily read only when bootstrapping.
;;;; (This can be useful when debugging the system, since the debugger
;;;; likes to be able to read the source for the code. It can also be
;;;; useful when experimenting with patches on a running system.)

;;;; This software is part of the SBCL system. See the README file for
;;;; more information.
;;;;
;;;; This software is derived from the CMUCL system, which was
;;;; written at Carnegie Mellon University and released into the
;;;; public domain. The software is in the public domain and is
;;;; provided with absolutely no warranty. See the COPYING and CREDITS
;;;; files for more information.

(defpackage :sb-cold
  (:use :cl)
  (:export
   :backend-subfeatures
   :find-bootstrap-file
   :preserving-host-function
   :stem-source-path))
(in-package :sb-cold)

(setq *features* (cons :sb-xc (union *features* sb-impl:+internal-features+)))

(defun backend-asm-package-name ()
  (package-name sb-assem::*backend-instruction-set-package*))

(defun target-platform-keyword ()
  (let ((arch (intersection '(:arm :arm64 :loongarch64 :mips :ppc :ppc64 :riscv :sparc :x86 :x86-64) *features*)))
    (assert (= (length arch) 1))
    (car arch)))

(defun backend-assembler-target-name ()
  (let ((keyword (target-platform-keyword)))
    (case keyword
      (:ppc :ppc64)
      (t keyword))))

(sb-ext:unlock-package :cl)
(rename-package :common-lisp :common-lisp
                (cons :sb-xc (package-nicknames :cl)))
;; Unlock all other SB- packages
(dolist (package (list-all-packages))
  (let ((name (package-name package)))
    (when (sb-int:system-package-p (find-package name))
      (sb-ext:unlock-package package))))

(handler-bind ((sb-int:package-at-variance #'muffle-warning))
  ;; exports.lisp spells package CL as "CL" so that the bootstrap loader can
  ;; substitute XC-STRICT-CL.  In a final modern image map that spelling to
  ;; the actual lowercase package instead.
  (let ((*readtable* (copy-readtable)))
    (let ((fun (get-macro-character #\" *readtable*)))
      (set-macro-character #\"
                           (lambda (stream char)
                             (let ((string (funcall fun stream char)))
                               (if (string= string "CL")
                                   (if (member :modern *features*) "cl" "XC-STRICT-CL")
                                   string)))))
    (load (merge-pathnames "exports.lisp" *load-pathname*))))

(rename-package :sb-sequence :sb-sequence
                (cons :sequence (package-nicknames :sb-sequence)))

(unless (fboundp 'sb-int:!cold-init-forms)
  (defmacro sb-int:!cold-init-forms (&rest forms) `(progn ,@forms)))

;; If :sb-show is present, then these symbols are fboundp.
;; Otherwise define them as no-ops.
(unless (fboundp 'sb-int:/show)
  (defmacro sb-int:/show (&rest junk) (declare (ignore junk)))
  (setf (macro-function 'sb-int:/noshow) (macro-function 'sb-int:/show)
        (macro-function 'sb-int:/show0) (macro-function 'sb-int:/show)
        (macro-function 'sb-int:/noshow0) (macro-function 'sb-int:/show)))

(defmacro preserving-host-function (form) form)

(load "SYS:src;compiler;vop-existsp.lisp")
