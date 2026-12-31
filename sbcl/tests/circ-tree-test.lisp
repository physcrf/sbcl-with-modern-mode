;;; fasl-dumper and circular trees, reported by Marco Monteiro
(compile nil
         '(lambda ()
           (list '#5= (#5# #5# . #5#))
           (list '#6= (#7= (#6#) . #7#))))
