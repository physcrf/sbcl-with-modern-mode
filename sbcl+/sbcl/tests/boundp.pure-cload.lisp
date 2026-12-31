;;; the test is mostly whether this file can be compiled or not
(defun b () (boundp (load-time-value (intern "derp"))))
(defun v () (symbol-value (load-time-value (intern "derp"))))

(test-util:with-test (:name :boundp-l-t-v-constant)
  (assert (not (b)))
  (progv '(derp) '(yes)
    (assert (b))
    (assert (eq (v) 'yes)))
  (progv '(derp) '() (assert (not (b))))
  (setf (symbol-value 'derp) 'ok)
  (assert (b))
  (assert (eq (v) 'ok)))
