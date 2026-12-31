;; win32 is very specific about the order in which catch blocks
;; must be allocated on the stack
;;
;; This test is extremely slow, so it deserves its own file.
(with-test (:name (compile :bug-1072739) :slow t)
  (checked-compile-and-assert (:optimize :safe)
      `(lambda ()
         (string=
          (let ((% 23))
            (with-output-to-string (g13908)
              (princ
               (let ()
                 (declare (optimize (sb-ext:inhibit-warnings 3)))
                 (handler-case
                     (with-output-to-string (g13909) (princ %a%b% g13909) g13909)
                   (unbound-variable nil
                     (handler-case
                         (with-output-to-string (g13914)
                           (princ %a%b% g13914)
                           (princ "" g13914)
                           g13914)
                       (unbound-variable nil
                         (handler-case
                             (with-output-to-string (g13913)
                               (princ %a%b g13913)
                               (princ "%" g13913)
                               g13913)
                           (unbound-variable nil
                             (handler-case
                                 (with-output-to-string (g13912)
                                   (princ %a% g13912)
                                   (princ "b%" g13912)
                                   g13912)
                               (unbound-variable nil
                                 (handler-case
                                     (with-output-to-string (g13911)
                                       (princ %a g13911)
                                       (princ "%b%" g13911)
                                       g13911)
                                   (unbound-variable nil
                                     (handler-case
                                         (with-output-to-string (g13910)
                                           (princ % g13910)
                                           (princ "a%b%" g13910)
                                           g13910)
                                       (unbound-variable nil
                                         (error "Interpolation error in \"%a%b%\"
"))))))))))))))
               g13908)))
          "23a%b%"))
     (() t)))
