(let* ((n (expt 2 29))                 ; 512 MiB
       (v (make-array n :element-type '(unsigned-byte 8)
                        :initial-element 7)))
  (assert (= (aref v 0) 7))
  (assert (= (aref v (1- n)) 7))
  (sb-ext:gc :full t)
  (assert (= (aref v (1- n)) 7))
  (let ((threads
         (loop repeat 8
               collect (sb-thread:make-thread
                        (lambda ()
                          (dotimes (i 1000)
                            (assert (find-symbol "keyword" "sb-impl")))
                          t)))))
    (assert (every #'identity (mapcar #'sb-thread:join-thread threads))))
  (format t "~&GATE2 large-heap (512 MiB) + 8-thread lookup smoke ok~%"))
