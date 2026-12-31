#-arm64 (invoke-restart 'run-tests::skip-file)

(load "compiler-test-util.lisp")

(with-test (:name :alien-deref-indexed)
  (flet ((try (type left-shift)
           (let ((lines
                  (ctu:disassembly-lines
                   `(lambda (i)
                      (declare (optimize (debug 0)))
                      (let ((a (alien-funcall (extern-alien "f" (function (* (unsigned ,type)))))))
                        (deref a (sb-ext:truly-the sb-int:index i))))))
                 (look-for
                  (format nil ", lsl #~D]" left-shift)))
             ;; some line should have an LDR with an "extended" index
             (unless
                 (= (count-if (lambda (line)
                                (and (search "ldr" line) (search look-for line)))
                              lines)
                    1)
               (error "~{~a~%~}" lines)
               ))))
    (try 16 1)
    (try 32 2)
    (try 64 3)))
