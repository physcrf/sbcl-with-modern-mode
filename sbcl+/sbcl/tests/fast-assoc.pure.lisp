
;; This is supposed to be representative of an alien enum.
(defvar *symbols*
'(:unspecified-aircraft :|_123| :|_100| :|_141| :|_142| :|_143| :|_146| :|-14-F|
 :|-14-X| :|-14-Y| :|-14-Z| :|_219| :|_220| :|_221| :|_223| :|_275| :|_290|
 :|_295| :|_310| :|_312| :|_313| :|_318| :|_319| :|-31-A| :|-31-B| :|-31-F|
 :|-31-N| :|-31-X| :|-31-Y| :|_320| :|_321| :|-32-A| :|-32-B| :|-32-F| :|-32-N|
 :|-32-Q| :|-32-S| :|-32-X| :|_330| :|_332| :|_333| :|_338| :|_339| :|-33-B|
 :|-33-F| :|-33-X| :|-33-Y| :|_340| :|_342| :|_343| :|_345| :|_346| :|_350|
 :|_351| :|_358| :|_359| :|_377| :|-37-F| :|_380| :|_388| :|-38-F| :|_703|
 :|_707| :|-70-F| :|-70-M| :|_717| :|_721| :|_722| :|_727| :|-72-A| :|-72-B|
 :|-72-C| :|-72-F| :|-72-M| :|-72-S| :|-72-W| :|-72-X| :|-72-Y| :|_731| :|_732|
 :|_733| :|_734| :|_735| :|_736| :|_737| :|_738| :|_739| :|-73-A| :|-73-C|
 :|-73-E| :|-73-F| :|-73-G| :|-73-H| :|-73-J| :|-73-K| :|-73-L| :|-73-M|
 :|-73-N| :|-73-P| :|-73-Q| :|-73-R| :|-73-S| :|-73-T| :|-73-U| :|-73-W|
 :|-73-X| :|-73-Y| :|_741| :|_742| :|_743| :|_744| :|_747| :|-74-B| :|-74-C|
 :|-74-D| :|-74-E| :|-74-F| :|-74-H| :|-74-J| :|-74-L| :|-74-M| :|-74-N|
 :|-74-R| :|-74-T| :|-74-U| :|-74-V| :|-74-X| :|-74-Y| :|_752| :|_753| :|_757|
 :|-75-C| :|-75-E| :|-75-F| :|-75-M| :|-75-T| :|-75-V| :|-75-W| :|_762| :|_763|
 :|_764| :|_767| :|-76-F| :|-76-V| :|-76-W| :|-76-X| :|-76-Y| :|_772| :|_773|
 :|_777| :|_779| :|-77-F| :|-77-L| :|-77-W| :|-77-X| :|_781| :|_783| :|_787|
 :|_788| :|_789| :|-7-F8| :|-7-M1| :|-7-M7| :|-7-M8| :|-7-M9| :|-7-S7| :|-7-S8|
 :|-7-S9| :|_919| :a22 :a26 :a28 :a30 :a32 :a38 :a40 :a58 :a78 :a81 :ab3 :ab4
 :ab6 :abb :abf :abx :aby :acd :acp :act :agh :ai4 :an4 :an6 :an7 :anf :apf
 :aph :ar1 :ar7 :ar8 :arj :arx :at3 :at4 :at5 :at7 :atd :atf :atp :atr :atz
 :aw6 :aw8 :awh :ax1 :ax8 :b11 :b12 :b13 :b14 :b15 :b72 :be1 :be2 :be4 :be9
 :bec :bef :beh :bep :bes :bet :bh2 :bni :bnt :bta :bus :c17 :c19 :c21 :c27
 :c75 :cc6 :cc7 :ccj :ccx :cd2 :cj1 :cj2 :cj5 :cj6 :cj7 :cj8 :cjl :cjm :cjs
 :cjt :cjx :cl3 :cl4 :cl5 :cn1 :cn2 :cn7 :cna :cnc :cnf :cnj :cnt :cr1 :cr2
 :cr5 :cr7 :cr9 :cra :crf :crj :crk :crv :cs1 :cs2 :cs3 :cs4 :cs5 :cs9 :csb
 :cv2 :cv4 :cv5 :cvf :cvr :cvv :cvx :cvy :cwc :d10 :d11 :d14 :d1-c :d1-f :d1-m
 :d1-x :d1-y :d20 :d28 :d2-l :d38 :d3-f :d3-x :d42 :d4-x :d62 :d6-f :d8-f :d8-l
 :d8-m :d8-q :d8-t :d8-x :d8-y :d91 :d92 :d93 :d94 :d95 :d9-c :d9-d :d9-f :d9-l
 :d9-s :d9-x :dam :dc3 :dc4 :dc6 :dc8 :dc9 :df1 :df2 :df3 :df5 :df7 :df8 :df9
 :dfl :dh1 :dh2 :dh3 :dh4 :dh7 :dh8 :dhb :dhc :dhd :dhf :dhh :dhl :dho :dhp
 :dhr :dhs :dht :e70 :e75 :e7-w :e90 :e95 :ea5 :eac :ec3 :ec4 :ec5 :ec7 :em2
 :em3 :em4 :em5 :em7 :em9 :emb :emj :eml :ep1 :ep3 :eph :eqv :er3 :er4 :erd
 :erj :et5 :et6 :etr :ev5 :f21 :f22 :f23 :f24 :f27 :f28 :f50 :f5-f :f70 :fa7
 :fk7 :frj :g2-b :g2-s :ga1 :ga5 :ga6 :ga8 :gj2 :gj3 :gj4 :gj5 :gj6 :gj7 :gr1
 :gr2 :gr3 :grg :grj :grm :grs :h16 :h20 :h21 :h24 :h25 :h28 :h29 :hba :hec
 :hhj :hov :hph :hs7 :hsf :i14 :i4-f :i9-f :ice :il4 :il6 :il7 :il8 :il9 :ilw
 :j31 :j32 :j41 :jet :jst :ju5 :l10 :l11 :l12 :l15 :l1-a :l1-f :l49 :l4-f :l4-t
 :lch :lhp :lj2 :lj3 :lj4 :lj6 :lj7 :lj8 :lmo :loe :lof :loh :lom :lrj :m11
 :m1-f :m1-m :m2-f :m3-f :m6-f :m80 :m81 :m82 :m83 :m87 :m88 :m8-f :m90 :m95
 :ma6 :mbh :md9 :mih :mtl :mu2 :nd2 :ndc :nde :ndh :p18 :pa1 :pa2 :pag :pat
 :pig :pl2 :pl4 :pl6 :pn6 :pr1 :rfs :s20 :s58 :s61 :s76 :s9-s :sf3 :sf5 :sfa
 :sfb :sff :sh3 :sh6 :shb :shs :ssc :su1 :su7 :su9 :swf :swm :sy8 :t12 :t20
 :t2-f :t34 :tat :tbm :tcm :tee :tgv :ths :tht :tic :tpt :trd :trn :trs :tsl
 :tu3 :tu5 :vcv :vgf :wwp :yk2 :yk4 :ym3 :ymc :yn2 :yn5 :yn7 :ys1)
  )

(defun f (x)
  (gethash x #.(let ((h (make-hash-table :size (length *symbols*)))
                     (val -100))
                 (dolist (sym *symbols* h)
                   (setf (gethash sym h) (incf val))))))

;;; See https://bugs.launchpad.net/sbcl/+bug/1980460
;;; We could add an expansion for CASE into ASSOC
;;; if the values of the case are constant.

(defun g (x)
  (cdr (assoc x '#.(loop for x in *symbols* for i from -99 collect (cons x i)))))

(defun way1 (n syms)
  (loop repeat (the fixnum n) sum (loop for x in syms sum (f x) fixnum)))
(defun way2 (n syms)
  (loop repeat (the fixnum n) sum (loop for x in syms sum (g x) fixnum)))

(with-test (:name :fast-assoc :skipped-on :interpreter)
  (let* ((inputs (append (shuffle *symbols*)
                         (reverse *symbols*)
                         (shuffle *symbols*)
                         *symbols*))
         (begin-time (get-internal-real-time))
         (answer1 (way1 10000 inputs))
         (end-time-1 (get-internal-real-time))
         (answer2 (way2 10000 inputs))
         (end-time-2 (get-internal-real-time))
         (elapsed1 (- end-time-1 begin-time))
         (elapsed2 (- end-time-2 end-time-1)))
    (assert (= answer1 answer2))
    ;; There isn't anything to assert about the speedup,
    ;; it's just an interesting number to see
    (format t "Speedup=~F~%" (/ elapsed1 elapsed2))
    (let* ((constants (ctu:find-code-constants #'g))
           (key-vector (find-if #'simple-vector-p constants))
           (data-vector
            (find-if (lambda (x)
                       (and (vectorp x)
                            (not (eq x key-vector))
                            (= (length x) (length key-vector))))
                     constants)))
      ;; DATA are in a specialized vector. The perfect hash generator would
      ;; never use a signed-byte vector, so this has to be the data vector.
      (assert (typep data-vector `(simple-array (signed-byte 16) (*)))))))

(with-test (:name :unoptimized-bad-code) ; lp#2054857
  (flet ((try (expr)
           (let ((f (compile nil `(lambda (a b)
                                    (declare (muffle-conditions warning))
                                    ,expr))))
             (assert-error (funcall f 1 'z)))))
    (try '(cdr a (assoc b '((x) (y) (z)))))
    (try '(cdr (assoc b '((x) (y) (z))) 1))))

(defglobal *my-alist* '((#\a . c) (#\b . :b) (#\c . see)
                        (#\d . d) (1 . foo) (foo . 32) (-4 . hello)))
(defun assoc-mixed-keytypes (x) (cdr (assoc x '#.*my-alist*)))
(defun rassoc-mixed-keytypes (x) (car (rassoc x '#.*my-alist*)))
(compile 'assoc-mixed-keytypes)
(compile 'rassoc-mixed-keytypes)

(with-test (:name :assoc-mixed-keytypes)
  (let ((c (ctu:find-code-constants #'assoc-mixed-keytypes)))
    (assert (typep (car c) '(simple-vector 7)))
    (assert (typep (cadr c) '(simple-vector 7)))
    (assert (not (cddr c))))

  (let ((c (ctu:find-code-constants #'rassoc-mixed-keytypes)))
    (assert (typep (car c) '(simple-vector 7)))
    (assert (typep (cadr c) '(simple-vector 7)))
    (assert (not (cddr c))))

  (dolist (pair *my-alist*)
    (assert (eql (assoc-mixed-keytypes (car pair)) (cdr pair)))
    (assert (eql (rassoc-mixed-keytypes (cdr pair)) (car pair)))))

(defglobal *my-pos-testvector*
    #(a #\_ :cmonkey nil :key 2 #\z #\space :zook -1 2 500))
(defun fast-rpos-mixed-keytypes (x)
  (position x #.*my-pos-testvector* :from-end t))
(compile 'fast-rpos-mixed-keytypes)
(with-test (:name :pos-mixed-keytypes)
  (let ((c (delete-if (lambda (x) (typep x '(or (vector * 8) integer)))
                      (ctu:find-code-constants #'fast-rpos-mixed-keytypes))))
    (assert (typep (car c) '(simple-vector 11)))
    (assert (typep (cadr c) '(vector (unsigned-byte 8) 11)))
    (assert (not (cddr c))))
  (dotimes (i (length *my-pos-testvector*))
    (let* ((k (aref *my-pos-testvector* i))
           (p (fast-rpos-mixed-keytypes k)))
      (if (eql k 2) ; duplicated
          (assert (= p 10))
          (assert (= p i))))))

(sb-int:defconstant-eqx +averylongstring+
    (map 'base-string 'code-char
          '(94 44 61 78 122 124 90 68 104 113 63 90 111 49 101 89 96 106 116 39 81 82 54
            52 66 100 123 78 95 51 55 124 111 83 124 110 40 39 124 115 94 42 105 102 102
            78 56 126 81 10 94 117 103 53 40 88 119 104 90 48 75 48 68 88 78 50 65 41 115
            117 120 51 63 72 63 96 33 32 112 70 106 43 94 96 50 101 88 66 87 88 60 76 99
            91 90 45 87 89 90 102 10 85 115 102 57 51 107 54 125 81 44 57 38 66 91 64 71
            119 101 103 51 42 34 125 55 122 42 65 36 66 85 92 65 58 46 84 41 98 53 101 95
            104 40 71 78 108 105 126 54 116 93 59 108 61 60 37 43 111 72 85 108 109 90 65
            73 50 97 45 103 62 102 49 52 90 56 119 77 107 93 111 69 114 125 64 55 96 122
            119 108 69 92 106 65 73 55 67 122 87 74 111 46 36 103 109 103 115 75 106 74
            113 62 63 86 55 89 69 84 35 115 49 67 106 54 68 110 47 114 95 44 90 41 59 88
            94 34 33 63 10 56 109 103 60 105 40 53 125 40 51 42 91 100 47 67 46 96 89 118))
  #'equal)

(with-test (:name :position-in-very-long-string)
  ;; This function should not crash the compiler.
  ;; The element type for the output array was getting choosen too restrictively.
  ;; Due to dup chars in the string, the vector of possible answers is only
  ;; as long as (length (remove-duplicates +averylongstring+)) but the element
  ;; is as large as (1- (length +averylongstring+)) inclusive.
  (let ((f (compile nil '(lambda (c) (position c +averylongstring+)))))
    (declare (notinline position))
    ;; the function should work
    (dotimes (i (or #+sb-unicode 1000 256))
      (assert (eql (position (code-char i) +averylongstring+)
                   (funcall f (code-char i)))))))

(defglobal *assoc-char-example*
    '((#\g . 100) (#\d . 102) (#\i . 103) (#\f . 104) (#\e . 105)))
(defun rassoc-int-range (x) (car (rassoc x '#.*assoc-char-example*)))
(with-test (:name :assoc-dense-ranges)
  (let* ((f (compile nil '(lambda (x) (cdr (assoc x '#.*assoc-char-example*)))))
         (vector (car (ctu:find-code-constants f))))
    (assert (equalp vector #(102 105 104 100 nil 103)))
    (dolist (x *assoc-char-example*)
      (assert (eql (funcall f (car x)) (cdr x)))))
  (let* ((f (compile nil '(lambda (x) (car (rassoc x '#.*assoc-char-example*)))))
         (vector (car (ctu:find-code-constants f))))
    (assert (equalp vector #(#\g nil #\d #\i #\f #\e)))
    (dolist (x *assoc-char-example*)
      (assert (eql (funcall f (cdr x)) (car x))))))
