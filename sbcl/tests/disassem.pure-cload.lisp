(defun disassemble-annotate-funs-f ()
  1)
(defun disassemble-annotate-funs-f2 ()
  2)

(defun disassemble-annotate-funs (m)
  (disassemble-annotate-funs-f)
  (princ 30)
  (if m
      (disassemble-annotate-funs-f2)
      (print 20)))

(with-test (:name :disassemble-annotate-funs
            :fails-on (or :ppc :sparc :mips))
  (let ((dis (with-output-to-string (str) (disassemble #'disassemble-annotate-funs :use-labels nil :stream str))))
    (assert (test-util:search-ci "PRINC" dis))
    (assert (test-util:search-ci "PRINT" dis))
    (assert (test-util:search-ci "DISASSEMBLE-ANNOTATE-FUNS-F" dis))
    (assert (test-util:search-ci "DISASSEMBLE-ANNOTATE-FUNS-F2" dis))))
