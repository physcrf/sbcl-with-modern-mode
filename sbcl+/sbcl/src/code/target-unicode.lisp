;;;; Unicode functions

;;;; This software is part of the SBCL system. See the README file for
;;;; more information.
;;;;
;;;; This software is derived from the CMUCL system, which was
;;;; written at Carnegie Mellon University and released into the
;;;; public domain. The software is in the public domain and is
;;;; provided with absolutely no warranty. See the COPYING and CREDITS
;;;; files for more information.

(in-package :sb-unicode)

(export
 '(general-category bidi-class combining-class decimal-value digit-value
   numeric-value mirrored-p bidi-mirroring-glyph age hangul-syllable-type
   east-asian-width script char-block unicode-1-name line-break-class
   proplist-p uppercase-p lowercase-p cased-p case-ignorable-p alphabetic-p
   ideographic-p math-p whitespace-p hex-digit-p soft-dotted-p default-ignorable-p
   normalize-string normalized-p uppercase lowercase titlecase casefold
   grapheme-break-class word-break-class sentence-break-class graphemes
   words sentences lines
   unicode= unicode-equal unicode< unicode<= unicode> unicode>=
   confusable-p scalar-p
   utf8-decode-from-sap utf8-decode-from-octets))

(eval-when (:compile-toplevel :execute)
  (defun lisp-expr-file-pathname (namestring)
    (declare (notinline concatenate))
    ;; Presence of slash in the NAMESTRING implies a source file,
    ;; that is to say, *not* a generated file. Otherwise, it is generated.
    (let ((dirname
           ;; src/cold/warm assigns these directories our usual values
           ;; but other build systems may arrange files differently.
           (if (find #\/ namestring)
               cl-user::*sbclroot*
               cl-user::*generated-sources-root*)))
      (pathname (concatenate 'string dirname namestring ".lisp-expr"))))
  (defun read-lisp-expr-file (namestring)
    (with-open-file (s (lisp-expr-file-pathname namestring))
      (prog1 (read s)
        (unless (eq (read s nil s) s)
          (error "more than one expression in file ~S" namestring))))))

(eval-when (:compile-toplevel)
  (defun plist-to-alist (list)
    (loop for (key value) on list by #'cddr collect (cons key value))))
(sb-ext:defglobal *proplist-properties*
    (mapcar (lambda (x) (cons (car x) (coerce (cdr x) '(vector (unsigned-byte 32)))))
            '#.(plist-to-alist (read-lisp-expr-file "misc-properties"))))

(eval-when (:compile-toplevel)
  (defvar *phash-cache-file-pathname*
    (lisp-expr-file-pathname "tools-for-build/unicode-phash"))
  (defvar *phash-cache-file-contents* nil)
  (defun perfect-hash-lambda (keys comment &key (cache (> (length keys) 300)))
    (unless *phash-cache-file-contents*
      (let ((ht (make-hash-table :test 'equalp)))
        (setf *phash-cache-file-contents* ht)
        (with-open-file (stream *phash-cache-file-pathname* :if-does-not-exist nil)
          (when stream
            (let ((*package* #.(find-package :sb-c)))
              (loop (acond ((let ((*read-base* 16)) (read stream nil))
                            (setf (gethash it ht) (read stream)))
                           (t
                            (return)))))))))
    (or (gethash keys *phash-cache-file-contents*)
        (let ((start (get-internal-real-time))
              (answer (sb-c:make-perfect-hash-lambda keys)))
          (declare (ignorable start))
          #+nil
          (format *debug-io* "~&Computed perfect hash of ~D keys: ~F sec (~S)~%"
                  (length keys)
                  (/ (- (get-internal-real-time) start) internal-time-units-per-second)
                  comment)
          (when cache
          ;; If you want to recreate the whole cache file from scratch, you need to
          ;; initialize a 0-length file, because this won't write to a nonexistent file,
          ;; which avoids attempting to write into a read-only source tree.
          (with-open-file (stream *phash-cache-file-pathname*
                                  :direction :output
                                  :if-does-not-exist nil :if-exists :append)
            (let ((*print-readably* t) ; cause array to get its specialization written
                  (*package* #.(find-package :sb-c)) ; suppresses SB-C: prefixes
                  (*print-pretty* t) (*print-right-margin* 200)
                  (*print-lines* nil) (*print-length* nil))
              (when stream
                ;; N-FIXNUM-BITS is irrelevant at the moment. It's only a remark
                ;; and not part of the primary key to a cache entry.
                ;; Notice that NAME->CHAR uses PSXHASH which is affected by word size,
                ;; so we don't cache its perfect hash lambda.
                (format stream ";; ~A: ~D keys, n-fixnum-bits=~D~%~X~%~S~%"
                        comment (length keys) sb-vm:n-fixnum-bits
                        keys answer)))))
          answer))))

(defmacro find-in-perfect-hashmap (x filename value-type value-getter)
  (let ((pairs
         (remove-if (lambda (x) (>= (car x) char-code-limit))
                    (read-lisp-expr-file filename))))
    (unless (symbolp value-getter)
      (setq value-getter (compile nil value-getter)))
    (when (< (length pairs) 5)
      ;; Call the pair transformer to signal invalid char-code errors if #-sb-unicode.
      (let ((new (mapcar (lambda (x) (cons (car x) (funcall value-getter x))) pairs)))
        (return-from find-in-perfect-hashmap
          `(cdr (assoc (char-code ,x) ',new)))))
    (let* ((mapped-chars (coerce (mapcar 'car pairs) '(array (unsigned-byte 32) (*))))
           (lexpr (perfect-hash-lambda mapped-chars filename))
           ;; We need the lexpr at compile-time to build the key/value arrays
           ;; and run-time of course, where the expression is stuffed in as
           ;; a form headed by LAMBDA.
           (hasher (sb-c::compile-perfect-hash lexpr mapped-chars))
           (n (length mapped-chars))
           ;; This array is pasted in as though written literally in source,
           ;; therefore it gets relocated to read-only space in the core.
           (key-array (make-array n :element-type '(unsigned-byte 32)))
           (value-array (make-array n :element-type value-type)))
      (dolist (pair pairs)
        (let ((index (funcall hasher (car pair))))
          (aver (/= (car pair) 0)) ; a key can't be zero
          (aver (= (aref key-array index) 0)) ; confirm perfect hashing
          (setf (aref key-array index) (car pair)
                (aref value-array index) (funcall value-getter pair))))
      `(let* ((code (char-code ,x)) (hash (,lexpr code)))
         ;; Remember: even though the mapping is dense (range is 0..N-1)
         ;; a key which was not in the mapping as specified to the hash function
         ;; generator may cause it return any value outside the expected range.
         ;; So bounds check it and then confirm a hit.
         (when (and (< hash ,n) (= (aref ,key-array hash) code))
           (aref ,value-array hash))))))

(eval-when (:compile-toplevel)
  (defun call-with-name-db-entries (function file)
    (with-open-file (stream (lisp-expr-file-pathname file))
      (loop for code-point = (read stream nil nil)
            for char-name = (string-upcase (read stream nil nil))
            while (and code-point (< code-point char-code-limit))
            do (funcall function code-point (string-upcase char-name)))))
  (defun charname-tree-maker (&aux (names (make-hash-table :test 'equal)))
    (dolist (db '("ucd-names" "ucd1-names"))
      (call-with-name-db-entries (lambda (codepoint name)
                                   (declare (ignore codepoint))
                                   (setf (gethash name names) t))
                                 db))
    (make-huffman-tree (loop for k being each hash-key of names collect k))))
;; There's no reason not to encode some of the base char names, but we currently don't.
;; Very few share prefixes so I would not expect much compression, however
;; it would be nice to remove the KLUDGE explained below.
(defconstant-eqx +character-name-huffman-tree+ '#.(charname-tree-maker)
  #'equal)

(sb-ext:defglobal *base-char-name-alist*
  ;; Note: The *** markers here indicate character names which are
  ;; required by the ANSI specification of #'CHAR-NAME. For the others,
  ;; we prefer the ASCII standard name.
  ;; Note 2: names in parenthese are omitted from the special cases of NAME-CHAR
  ;; as the name is present in "ucd1-names.lisp-expr" and will be found via that.
  ;; The indicated names will need to be reinstated if we drop Unicode 1 names.
  '((#x00 "Nul" ("Null") "^@")
    (#x01 "Soh" "^a")
    (#x02 "Stx" "^b")
    (#x03 "Etx" "^c")
    (#x04 "Eot" "^d")
    (#x05 "Enq" "^e")
    (#x06 "Ack" "^f")
    ;; Don't alias to Bell, another Unicode character has that name.
    (#x07 "Bel" "^g")
    (#x08 ("Backspace") "^h" "Bs") ; *** See Note above
    (#x09 "Tab" "^i" "Ht") ; *** See Note above
    (#x0a "Newline" "Linefeed" "^j" "Lf" "Nl") ; *** See Note above
    (#x0b "Vt" "^k")
    (#x0c "Page" "^l" "Form" "Formfeed" "Ff" "Np") ; *** See Note above
    (#x0d "Return" "^m" "Cr") ; *** See Note above
    (#x0e "So" "^n")
    (#x0f "Si" "^o")
    (#x10 "Dle" "^p")
    (#x11 "Dc1" "^q")
    (#x12 "Dc2" "^r")
    (#x13 "Dc3" "^s")
    (#x14 "Dc4" "^t")
    (#x15 "Nak" "^u")
    (#x16 "Syn" "^v")
    (#x17 "Etb" "^w")
    (#x18 "Can" "^x")
    (#x19 "Em" "^y")
    (#x1a "Sub" "^z")
    (#x1b "Esc" ("Escape") "^[" "Altmode" "Alt")
    (#x1c "Fs" "^\\")
    (#x1d "Gs" "^]")
    (#x1e "Rs" "^^")
    (#x1f "Us" "^_")
    (#x20 ("Space") "Sp") ; *** See Note above
    (#x7f "Rubout" ("Delete") "Del") ; *** See Note above
    (#x82 "Break-Permitted")
    (#x83 "No-Break-Permitted")
    (#x85 "Next-Line")
    (#x86 "Start-Selected-Area")
    (#x87 "End-Selected-Area")
    (#x88 "Character-Tabulation-Set")
    (#x89 "Character-Tabulation-With-Justification")
    (#x8a "Line-Tabulation-Set")
    (#x8b "Partial-Line-Forward")
    (#x8c "Partial-Line-Backward")
    (#x8d "Reverse-Linefeed")
    (#x8e "Single-Shift-Two")
    (#x8f "Single-Shift-Three")
    (#x90 "Device-Control-String")
    (#x91 "Private-Use-One")
    (#x92 "Private-Use-Two")
    (#x93 "Set-Transmit-State")
    (#x94 "Cancel-Character")
    (#x95 "Message-Waiting")
    (#x96 "Start-Guarded-Area")
    (#x97 "End-Guarded-Area")
    (#x98 "Start-String")
    (#x9a "Single-Character-Introducer")
    (#x9b "Control-Sequence-Introducer")
    (#x9c "String-Terminator")
    (#x9d "Operating-System-Command")
    (#x9e "Privacy-Message")
    (#x9f "Application-Program-Command")))

;;; This macro contains an unsightly KLUDGE - possibly having to do with support of
;;; Unicode 1.0 char names but I'm not certain - and the fact that we don't Huffman-encode
;;; *BASE-CHAR-NAME-ALIST*. The uncertainty is that my failing example was from ucd1-names
;;; with a non-Unicode build, but I think it was a mere conincidence.
;;; The underlying bug was that the vector which should contain only Huffman encodings
;;; also contains strings. The resulting failure was as follows: you call NAME-CHAR on any
;;; string whose perturbed PSXHASH maps to a cell containing a string. We returned that
;;; string to NAME-CHAR where it expected an integer result from HUFFMAN-DECODE.
;;;
;;; I don't know why it never happened in #+sb-unicode, but I think it's simply that all
;;; inputs in both ucd-names files are legal and map to exactly what they should under
;;; the perfect hash. But by random luck under #-sb-unicode, some test string that should
;;; have made NAME-CHAR return NIL crashed.
;;; Specifically it was "LATIN_SMALL_LETTER_E_CIRCUMFLEX" from the ucd1 test file
;;; but there were probably other examples. I didn't go looking. Incidentally the new name
;;; of that is "LATIN_SMALL_LETTER_E_WITH_CIRCUMFLEX" but that's irrelevant.
;;;
;;; The temporary fix is that if a string buffer is provided, we have to make this macro
;;; act as though it _always_ Huffman-decoded something, which means returning a count
;;; of characters, and never just a string.
;;; The permanent fix is that the names of base chars should be stored Huffman-encoded.
;;;
;;; And speaking of that example cited above, you may be wondering why NAME-CHAR crashed
;;; if code point 234 exists regardless of +/- sb-unicode. That's simply because we look
;;; in the unicode-1 names only after the "good" names. Flipping the lookup order would
;;; not help the underlying problem that any bad input could randomly hash to a cell that
;;; didn't contain an integer, and therefore would similarly crash.
(macrolet
    ((char->name (database-name exceptions-alist-name direct-map-end)
       ;; DIRECT-MAP-END is an arbitrarily chosen codepoint below which we use char-code
       ;; as an array index. It is an exclusive upper bound.
       ;; Unused direct mappings waste memory.
       (let* ((small-alist (symbol-value exceptions-alist-name))
              (alist (mapcar (lambda (x &aux (name (second x)))
                               (cons (first x) (if (listp name) (car name) name)))
                             small-alist)))
         (collect ((more))
           (call-with-name-db-entries
            (lambda (codepoint name)
              (unless (assoc codepoint small-alist)
                (more (cons codepoint (huffman-encode name +character-name-huffman-tree+)))))
            database-name)
           (setf alist (nconc alist (more))))
         (binding*
             ((max-codepoint (reduce #'max alist :key #'car))
              (bits (make-array (- (1+ max-codepoint) direct-map-end)
                                :element-type 'bit :initial-element 0))
              (sparse-pairs
               (remove-if (lambda (pair) (< (car pair) direct-map-end)) alist))
              (hashes (map '(array (unsigned-byte 32) (*)) #'car sparse-pairs))
              (lexpr (perfect-hash-lambda hashes database-name))
              (hashfn (sb-c::compile-perfect-hash lexpr hashes))
              ((data xref)
               (pack-bit-strings (mapcan (lambda (pair)
                                           (if (integerp (cdr pair)) (list (cdr pair))))
                                         alist))))
           ;; Every integer that represents an h-code gets replaced by a different
           ;; integer representing an index into the densely packed h-codes.
           (loop with i = -1 for pair in alist
                 when (integerp (cdr pair))
                 do (rplacd pair (aref xref (incf i))))
           (let ((direct-map
                  (when (plusp direct-map-end)
                    (make-array direct-map-end :initial-element nil)))
                 (indirect-map (make-array (length sparse-pairs)
                                           :element-type '(unsigned-byte 32))))
             (dolist (pair alist)
               (let ((cp (car pair)))
                 (if (< cp direct-map-end)
                     (setf (svref direct-map cp) (cdr pair))
                     (let ((hash (funcall hashfn cp)))
                       (setf (aref indirect-map hash) (cdr pair)
                             (sbit bits (- cp direct-map-end)) 1)))))
             `(let* ((char-code (char-code character))
                     (bitstream-index
                      (cond ,@(when (plusp direct-map-end)
                                `(((< char-code ,direct-map-end)
                                   (svref ,direct-map char-code))))
                            ;; This discards the keys (the characters themselves).
                            ;; We ascertain that CHAR-CODE exists in the set via a bitmap.
                            ((and (<= char-code ,max-codepoint)
                                  (= 1 (sbit ,bits (- char-code ,direct-map-end))))
                             (aref ,indirect-map (,lexpr char-code))))))
                (cond ((integerp bitstream-index)
                       (let ((start (ldb (byte 23 9) bitstream-index))
                             (nbits (ldb (byte 9 0) bitstream-index)))
                         (huffman-decode ,data start nbits
                                         +character-name-huffman-tree+ result)))
                      ,@(when (plusp direct-map-end)
                          `(((and result (stringp bitstream-index))
                             ;; KLUDGE/FIXME - see comments at top
                             (replace result bitstream-index)
                             (length bitstream-index))))
                      (t
                       bitstream-index))))))))
(defun unicode-1-char->name (character result)
  (char->name "ucd1-names" nil 0))
(defun unicode-char->name (character result)
  (char->name "ucd-names" *base-char-name-alist* #xa0)))

(defun unicode-1-name (character)
  "Returns the name assigned to CHARACTER in Unicode 1.0 if it is distinct
from the name currently assigned to CHARACTER. Otherwise, returns NIL.
This property has been officially obsoleted by the Unicode standard, and
is only included for backwards compatibility."
  (unicode-1-char->name character nil))

(defun char-name (character)
  "Return the name (a STRING) for a CHARACTER object."
  (declare (notinline format)) ; will not be called on "reasonable" inputs
  (sb-ext:truly-the
   (or simple-base-string null)
   (or (unicode-char->name character nil)
       ;; spec says this can return NIL, so why don't we?
       (format nil "U~X" (char-code character)))))

;;; The NAME-CHAR function perfectly hashes the PSXHASH of name to an index
;;; in a table of characters. Unfortunately PSXHASH is not good enough to feed
;;; into the perfect hash generator.
;;; For 64-bit, it almost is - we just add a murmur3 final mix because there exists
;;; a 32-bit slice of the full hashes that are all distinct.
;;; For 32-bit it's far from adequate because the PSXHASH of some strings collide:
;;; * (eql (psxhash "HENTAIGANA_LETTER_SE-5") (psxhash "SHARADA_LETTER_VOCALIC_L")) => T
;;; * (eql (psxhash "TANGSA_LETTER_UEQ") (psxhash "BOPOMOFO_LETTER_SH")) => T
;;; but we can implement an ad-hoc final mix that makes the outputs differ
;;; just enough to resolve all collisions.
;;;
;;; The mechanism can be extended as follows if collisions are unavoidable:
;;; - take all names that do not have any collisions, and apply the fast logic
;;; - build a separate table of names where collisions occur; instead of those
;;;   table cells containing 1 character, they contain >1 to try inverting
;;;   via CHAR-NAME.
;;; Each lookup would have to search in both collection of characters,
;;; not to mention that we already have to look in 3 different tables.
;;;
;;; The main goal of all this was to reduce the memory usage. But it's also much
;;; faster as it does not call STRING-UPCASE or HUFFMAN-ENCODE. Core sizes:
;;;          64-bit    32-bit
;;;   old: 38114496  25629352
;;;   new: 37524432  25485476
;;;
;;; Speed Test:
#|
(defvar *names*
 (with-open-file (f "output/ucd/ucd-names.lisp-expr")
   (read-line f)
   (let (line) (loop while (setq line (read-line f nil))
                     collect (read-from-string line t nil
                              :start (position #\space line))))))
(defun timeit () (loop for name in *names* count (name-char name)))
|#
;;; * (time (timeit)) ; old
;;;   0.584 seconds of real time
;;;   161,194,464 bytes consed
;;; * (time (timeit)) ; new
;;;   0.108 seconds of real time
;;;   0 bytes consed
(eval-when (:compile-toplevel :execute)
(defmacro psxhash-to-name-hash (h str)
  (declare (ignorable str))
  #+64-bit `(ldb (byte 32 30) (sb-impl::murmur3-fmix-word (sb-ext:truly-the fixnum ,h)))
  #-64-bit `(word-mix (sb-impl::murmur3-fmix-word (sb-ext:truly-the fixnum ,h))
                      (let ((c (char-code (char ,str 0))))
                        (if (or (<= (char-code #\a) c (char-code #\z))
                                (<= (char-code #\A) c (char-code #\Z)))
                            (sb-impl::murmur3-fmix-word (logand c #b11111))
                            0))))
;; This actually doesn't rely critically on caching the lambda.
;; The compute times are quite tolerable:
;; - Computed perfect hash of 1978 keys: 0.024 sec
;; - Computed perfect hash of 45995 keys: 0.204 sec
;; - Computed perfect hash of 181 keys: 0.004 sec
;; The psxhash values differ by machine word size and I don't really
;; see the need to cache.
(defun ucd-name->char-expander (file charname-decoder temp-string)
  ;; Figure out whether any names incur hash collisions
  (let ((ht (make-hash-table))
        (any-collisions))
    (with-open-file (stream file)
      (read-line stream) ; skip comment line
      (loop
        (let ((line (read-line stream nil)))
          (unless line (return))
          (sb-int:binding* (((codepoint end) (read-from-string line))
                            (name (read-from-string line t nil :start end)))
            (when (< codepoint char-code-limit)
              (let ((name-hash (psxhash-to-name-hash (psxhash name) name)))
                (when (gethash name-hash ht)
                  (setf any-collisions t))
                (push (cons codepoint name) (gethash name-hash ht))))))))
    (when any-collisions
      (format *error-output* "~&Hash collisions:~%")
      (maphash (lambda (k v) (when (cdr v) (format t "~X = ~S~%" k v))) ht)
      (error "Can't proceed. Please find a better string hashing algorithm"))
    (let* ((hashes (make-array (hash-table-count ht)
                               :initial-contents
                               (loop for k being each hash-key of ht collect k)
                               :element-type '(unsigned-byte 32)))
           ;; DO NOT CACHE! I prefer not to maintain different cache entries
           ;; for 32 vs. 64 bit unless we absolutely have to.
           (lexpr (perfect-hash-lambda hashes file :cache nil))
           (hashfn (sb-c::compile-perfect-hash lexpr hashes))
           ;; this could be shrunk to a UB8 array with each codepoint taking 3 octets
           ;; but it would at best save only about 46kb
           (chars (make-array (length hashes) :element-type '(signed-byte 32))))
      (dohash ((k v) ht)
        (setf (aref chars (funcall hashfn k)) (caar v)))
      `(let ((index (,lexpr name-hash)))
         (when (< index ,(length hashes))
           (let* ((candidate (code-char (aref ,chars index)))
                  (length (,charname-decoder candidate ,temp-string)))
             (when (and (= length (length string))
                        (string-equal ,temp-string string :end1 length))
               candidate))))))))

(macrolet ((try-base-char ()
             (flet ((string-prehash (s) (ldb (byte 32 0) (psxhash s))))
               (let* ((alist (mapcar (lambda (line)
                                       (cons (car line)
                                             (remove-if-not #'stringp (cdr line))))
                                     *base-char-name-alist*))
                      (hashes (mapcan (lambda (x) (mapcar #'string-prehash x)) alist)))
                 (or (= (length (remove-duplicates hashes)) (length hashes))
                     (error "can't perfectly hash *base-char-name-alist*"))
                 (setq hashes (coerce hashes '(array (unsigned-byte 32) (*))))
                 (let* ((lexpr (perfect-hash-lambda hashes "base-char-name" :cache nil))
                        (hashfn (sb-c::compile-perfect-hash lexpr hashes))
                        (bins (make-array (length hashes) :initial-element nil)))
                   ;; This is essentially an optimizer for an expression resembling
                   ;;   (cdr (assoc x '(("nul" . #\nul) ...) :test 'string-equal)
                   ;; which is theoreticaly in the realm of what the ASSOC transform
                   ;; could do, if it could accept a :TEST of STRING= or STRING-EQUAL.
                   (dolist (list alist)
                     (dolist (name (cdr list))
                       (let ((index (funcall hashfn (string-prehash name))))
                         (aver (null (aref bins index)))
                         (setf (aref bins index) (cons name (code-char (car list)))))))
                   `(let ((index (,lexpr name-hash)))
                      (when (< index ,(length bins))
                        (let ((candidate (svref ,bins index)))
                          (when (string-equal (car candidate) string)
                            (cdr candidate)))))))))
           (try-unicode (file charname-decoder)
             (ucd-name->char-expander (lisp-expr-file-pathname file)
                                      charname-decoder 'name-buffer)))
(defun name-char (name)
  "Given an argument acceptable to STRING, NAME-CHAR returns a character whose
name is that string, if one exists. Otherwise, NIL is returned."
  ;; Avoid a hash computation if it looks like NAME is comprised of hex digits.
  ;; Does the Unicode Consortium promise never to name things
  ;; like "UBAD" ("accidental hex")? I sure as hell hope it can't happen.
  (let* ((string (string name))
         (len (length string)))
    (when (< len 2) ; there are no length 1 (or 0) names
      (return-from name-char nil))
    (when (char-equal (char string 0) #\U)
      (let ((start (if (and (>= len 2) (char= (char string 1) #\+)) 2 1)))
        ;; To prevent whitespace or +/- sign, just check DIGIT-CHAR-P on the next char.
        (when (and (> len start) (digit-char-p (char string start) 16))
          (multiple-value-bind (val end)
              (parse-integer string :start start :radix 16 :junk-allowed t)
            ;; It's not ok if PARSE-INTEGER did not consume all input.
            ;; If a character were officially named UFAAAAA don't fail on it.
            (when (and val (< val char-code-limit) (= (length name) end))
              (return-from name-char (code-char val)))))))
    (let ((psxhash (psxhash string)))
      ;; The base char name alist is short enough that PSXHASH's result
      ;; contains enough entropy to admit a perfect hash.
      ;; The unicode lists need a final mix with improved avalanche behavior.
      (or (let ((name-hash (ldb (byte 32 0) psxhash)))
            (try-base-char))
          (let ((name-hash (psxhash-to-name-hash psxhash string)))
            (with-name->char-buffer (name-buffer)
              ;; Look in ucd-names first, since there are overlaps with ucd1-names,
              ;; and we always want to return the new codepoint that a name finds,
              ;; not the old, in the case of a conflict.
              (or (try-unicode "ucd-names" unicode-char->name)
                  (try-unicode "ucd1-names" unicode-1-char->name)))))))))

#+sb-unicode
(macrolet ((lookup (arg)
             (let* ((data (read-lisp-expr-file "comp"))
                    (hashes (map '(array (unsigned-byte 32) (*))
                                 (lambda (x) (ldb (byte 32 0) (car x)))
                                 data))
                    (lexpr (perfect-hash-lambda hashes "comp"))
                    (phashfun (sb-c::compile-perfect-hash lexpr hashes))
                    (n (length hashes))
                    (domain (make-array n :element-type (or #+x86-64 'fixnum t)))
                    (range (make-array n :element-type '(unsigned-byte 32))))
               (dovector (pair data)
                 (let ((phash (funcall phashfun (ldb (byte 32 0) (car pair)))))
                   (aver (zerop (aref range phash)))
                   (setf (aref domain phash) (car pair)
                         (aref range phash) (cdr pair))))
               `(let* ((k ,arg) (phash (,lexpr (ldb (byte 32 0) k))))
                  (if (and (< phash ,n) (eql (aref ,domain phash) k))
                      (code-char (aref ,range phash)))))))
(defun primary-composition (char1 char2)
  (flet ((composition-hangul-syllable-type (cp)
           (cond
             ((and (<= #x1100 cp) (<= cp #x1112)) :l)
             ((and (<= #x1161 cp) (<= cp #x1175)) :v)
             ((and (<= #x11a8 cp) (<= cp #x11c2)) :t)
             ((and (<= #xac00 cp) (<= cp #.(+ #xac00 11171)))
              (if (= 0 (rem (- cp #xac00) 28)) :lv :lvt)))))
    (declare (inline composition-hangul-syllable-type))
    (let ((c1 (char-code char1))
          (c2 (char-code char2)))
       (cond
         ((lookup (dpb c1 (byte 21 21) c2)))
         ((and (eql (composition-hangul-syllable-type c1) :l)
               (eql (composition-hangul-syllable-type c2) :v))
          (let ((lindex (- c1 #x1100))
                (vindex (- c2 #x1161)))
            (code-char (+ #xac00 (* lindex 588) (* vindex 28)))))
         ((and (eql (composition-hangul-syllable-type c1) :lv)
               (eql (composition-hangul-syllable-type c2) :t))
          (code-char (+ c1 (- c2 #x11a7)))))))))

;;; Unicode property access
(defun ordered-ranges-member (item vector)
  (declare (type (simple-array (unsigned-byte 32) 1) vector)
           (%char-code item)
           (optimize speed))
  (labels ((recurse (start end)
             (declare (type index start end)
                      (optimize (safety 0)))
             (when (< start end)
               (let* ((i (+ start (truncate (the index (- end start)) 2)))
                      (index (* 2 i))
                      (elt1 (aref vector index))
                      (elt2 (aref vector (1+ index))))
                 (declare (type index i)
                          (fixnum elt1 elt2))
                 (cond ((< item elt1)
                        (recurse start i))
                       ((> item elt2)
                        (recurse (+ 1 i) end))
                       (t
                        item))))))
    (recurse 0 (truncate (length vector) 2))))

;; Returns which range `item` was found in or NIL
;; First range = 0, second range = 1 ...
(defun ordered-ranges-position (item vector)
  (declare (type (simple-array (unsigned-byte 32) (*)) vector)
           (type fixnum item))
  (labels ((recurse (start end)
             (declare (type index start end))
             (when (< start end)
               (let* ((i (+ start (truncate (- end start) 2)))
                      (index (* 2 i))
                      (elt1 (aref vector index))
                      (elt2 (aref vector (1+ index))))
                 (declare (type index i))
                 (cond ((< item elt1)
                        (recurse start i))
                       ((> item elt2)
                        (recurse (+ 1 i) end))
                       (t
                        i))))))
    (recurse 0 (truncate (length vector) 2))))

(defun proplist-p (character property)
  "Returns T if CHARACTER has the specified PROPERTY.
PROPERTY is a keyword representing one of the properties from PropList.txt,
with underscores replaced by dashes."
  (macrolet ((get-ub32-vector ()
               ;; This ECASE gets optimized into parallel arrays,
               ;; and does not depend on jump tables
               `(ecase property ,@(mapcar (lambda (x) (list (car x) (cdr x)))
                                          *proplist-properties*))))
    (ordered-ranges-member (char-code character) (get-ub32-vector))))

(define-compiler-macro proplist-p (&whole form character property)
  (if (keywordp property)
      `(ordered-ranges-member (char-code ,character)
                              ,(or (cdr (assoc property *proplist-properties*))
                                   (error "No such property ~S" property)))
      form))

(eval-when (:compile-toplevel)
  (defvar *slurped-random-constants*
    (read-lisp-expr-file "tools-for-build/more-ucd-consts"))
  (defun read-ucd-constant (symbol)
    (map 'vector
         (lambda (x) (keywordicate (substitute #\- #\_ (string-downcase x))))
         (or (cadr (assoc symbol *slurped-random-constants*))
             (error "Missing entry in more-ucd-consts for ~S" symbol)))))

(declaim (inline svref-or-null))
(defun svref-or-null (vector index)
  (and (< index (length vector))
       (svref vector index)))

(defun general-category (character)
  "Returns the general category of CHARACTER as it appears in UnicodeData.txt"
  (svref-or-null #.(read-ucd-constant '*general-categories*)
                 (sb-impl::ucd-general-category character)))

(defun bidi-class (character)
  "Returns the bidirectional class of CHARACTER"
  (if (and (eql (general-category character) :cn)
           (default-ignorable-p character))
      :bn
      (svref-or-null
       #.(read-ucd-constant '*bidi-classes*)
       (aref +character-misc-database+ (1+ (misc-index character))))))

(defun decimal-value (character)
  "Returns the decimal digit value associated with CHARACTER or NIL if
there is no such value.

The only characters in Unicode with a decimal digit value are those
that are part of a range of characters that encode the digits 0-9.
Because of this, `(decimal-digit c) <=> (digit-char-p c 10)` in
`#+sb-unicode` builds"
  (sb-impl::ucd-decimal-digit character))

(defun digit-value (character)
  "Returns the Unicode digit value of CHARACTER or NIL if it doesn't exist.

Digit values are guaranteed to be integers between 0 and 9 inclusive.
All characters with decimal digit values have the same digit value,
but there are characters (such as digits of number systems without a 0 value)
that have a digit value but no decimal digit value"
  (let ((%digit (clear-flag 6
                            (aref +character-misc-database+
                                  (+ 3 (misc-index character))))))
    (if (< %digit 10) %digit nil)))

(defun mirrored-p (character)
  "Returns T if CHARACTER needs to be mirrored in bidirectional text.
Otherwise, returns NIL."
  (logbitp 5 (aref +character-misc-database+
                    (+ 5 (misc-index character)))))

(defun east-asian-width (character)
  "Returns the East Asian Width property of CHARACTER as
one of the keywords :N (Narrow), :A (Ambiguous), :H (Halfwidth),
:W (Wide), :F (Fullwidth), or :NA (Not applicable)"
  (svref-or-null #.(read-ucd-constant '*east-asian-widths*)
                 (ldb (byte 3 0)
                      (aref +character-misc-database+
                            (+ 5 (misc-index character))))))

(defun script (character)
  "Returns the Script property of CHARACTER as a keyword.
If CHARACTER does not have a known script, returns :UNKNOWN"
  (svref-or-null #.(read-ucd-constant '*scripts*)
                 (aref +character-misc-database+ (+ 6 (misc-index character)))))

(defun char-block (character)
  "Returns the Unicode block in which CHARACTER resides as a keyword.
If CHARACTER does not have a known block, returns :NO-BLOCK"
  (let* ((code (char-code character))
         (block-index (ordered-ranges-position
                       code
                       #.(coerce (read-lisp-expr-file "block-ranges")
                                 '(vector (unsigned-byte 32))))))
    (if block-index
        (aref #.(read-lisp-expr-file "block-names") block-index)
        :no-block)))

(defun age (character)
  "Returns the version of Unicode in which CHARACTER was assigned as a pair
of values, both integers, representing the major and minor version respectively.
If CHARACTER is not assigned in Unicode, returns NIL for both values."
  (let* ((value (aref +character-misc-database+ (+ 8 (misc-index character))))
         (major (ash value -3))
         (minor (ldb (byte 3 0) value)))
    (if (zerop value) (values nil nil) (values major minor))))

(defun hangul-syllable-type (character)
  "Returns the Hangul syllable type of CHARACTER.
The syllable type can be one of :L, :V, :T, :LV, or :LVT.
If the character is not a Hangul syllable or Jamo, returns NIL"
  (let ((cp (char-code character)))
    (cond
      ((or
        (and (<= #x1100 cp) (<= cp #x115f))
        (and (<= #xa960 cp) (<= cp #xa97c))) :l)
      ((or
        (and (<= #x1160 cp) (<= cp #x11a7))
        (and (<= #xd7b0 cp) (<= cp #xd7c6))) :v)
      ((or
        (and (<= #x11a8 cp) (<= cp #x11ff))
        (and (<= #xd7cb cp) (<= cp #xd7fb))) :t)
      ((and (<= #xac00 cp) (<= cp #xd7a3))
       (if (= 0 (rem (- cp #xac00) 28)) :lv :lvt)))))

(defun line-break-class (character)
  "Returns the line breaking class of CHARACTER, as specified in the
Unicode character database."
  (let ((syllable-type (hangul-syllable-type character)))
    (if syllable-type
        (cdr (assoc syllable-type
                    '((:l . :jl) (:v . :jv) (:t . :jt) (:lv . :h2) (:lvt . :h3))))
        (svref-or-null #.(read-ucd-constant '*line-break-classes*)
                       (aref +character-misc-database+ (+ 7 (misc-index character)))))))

(defun uppercase-p (character)
  "Returns T if CHARACTER has the Unicode property Uppercase and NIL otherwise"
  (or (eql (general-category character) :lu) (proplist-p character :other-uppercase)))

(defun lowercase-p (character)
  "Returns T if CHARACTER has the Unicode property Lowercase and NIL otherwise"
  (or (eql (general-category character) :ll) (proplist-p character :other-lowercase)))

(defun cased-p (character)
  "Returns T if CHARACTER has a (Unicode) case, and NIL otherwise"
  (or (uppercase-p character) (lowercase-p character)
      (eql (general-category character) :lt)))

(defun case-ignorable-p (character)
  "Returns T if CHARACTER is Case Ignorable as defined in Unicode 6.3, Chapter
3"
  (or (member (general-category character)
              '(:mn :me :cf :lm :sk))
      (member (word-break-class character)
              '(:midletter :midnumlet :single-quote))))

(defun alphabetic-p (character)
  "Returns T if CHARACTER is Alphabetic according to the Unicode standard
and NIL otherwise"
  (or (member (general-category character) '(:lu :ll :lt :lm :lo :nl))
      (proplist-p character :other-alphabetic)))

(defun ideographic-p (character)
  "Returns T if CHARACTER has the Unicode property Ideographic,
which loosely corresponds to the set of \"Chinese characters\""
  (proplist-p character :ideographic))

(defun math-p (character)
  "Returns T if CHARACTER is a mathematical symbol according to Unicode and
NIL otherwise"
  (or (eql (general-category character) :sm) (proplist-p character :other-math)))

(defun whitespace-p (character)
  "Returns T if CHARACTER is whitespace according to Unicode
and NIL otherwise"
  (proplist-p character :white-space))

(defun hex-digit-p (character &key ascii)
  "Returns T if CHARACTER is a hexadecimal digit and NIL otherwise.
If :ASCII is non-NIL, fullwidth equivalents of the Latin letters A through F
are excluded."
  (proplist-p character (if ascii :ascii-hex-digit :hex-digit)))

(defun soft-dotted-p (character)
  "Returns T if CHARACTER has a soft dot (such as the dots on i and j) which
disappears when accents are placed on top of it. and NIL otherwise"
  (proplist-p character :soft-dotted))

(eval-when (:compile-toplevel)
  (defmacro coerce-to-ordered-ranges (array)
    (coerce array '(vector (unsigned-byte 32)))))

(defun default-ignorable-p (character)
  "Returns T if CHARACTER is a Default_Ignorable_Code_Point"
  (and
   (or (proplist-p character :other-default-ignorable-code-point)
       (eql (general-category character) :cf)
       (proplist-p character :variation-selector))
   (not
    (or (whitespace-p character)
        (ordered-ranges-member
         (char-code character)
         (coerce-to-ordered-ranges
          #(#x0600 #x0604 #x06dd #x06dd #x070f #x070f #xfff9 #xfffb
            #x110bd #x110bd)))))))

;;; Unicode case algorithms

(defun has-case-p (char)
  ;; Bit 6 is the Unicode case flag, as opposed to the Common Lisp one
  (logbitp 6 (aref +character-misc-database+ (+ 5 (misc-index char)))))

(defun char-uppercase (char)
  (if (has-case-p char)
      #-sb-unicode
      (list (char-upcase char))
      #+sb-unicode
      (let ((cp (char-case-info char)))
        (if (consp cp)
            (let ((cp (car cp)))
              (if (atom cp)
                  (list (code-char cp))
                  (mapcar #'code-char cp)))
            (list (code-char (ldb (byte 21 21) cp)))))
      (list char)))

(defun char-lowercase (char)
  (if (has-case-p char)
      #-sb-unicode
      (list (char-downcase char))
      #+sb-unicode
      (let ((cp (char-case-info char)))
        (if (consp cp)
            (let ((cp (cdr cp)))
              (if (atom cp)
                  (list (code-char cp))
                  (mapcar #'code-char cp)))
            (list (code-char (ldb (byte 21 0) cp)))))
      (list char)))

(defun char-titlecase (char)
  (unless (has-case-p char) (return-from char-titlecase (list char)))
  (or (find-in-perfect-hashmap char "titlecases" t
                               (lambda (x)  (mapcar #'code-char (ensure-list (cdr x)))))
      (char-uppercase char)))


#-sb-unicode
(defmacro find-in-abridged-casefold-map (arg file dummy1 dummy2)
  (declare (ignore dummy1 dummy2))
  (let ((filtered-pairs
         (mapcan (lambda (pair)
                   (let ((values (remove-if (lambda (x) (>= x char-code-limit))
                                            (ensure-list (cdr pair))))
                         (key (car pair)))
                     (when (and (< key char-code-limit) values)
                       (list (cons (code-char key) (mapcar 'code-char values))))))
                 (read-lisp-expr-file file))))
    `(cdr (assoc ,arg ',filtered-pairs))))

(defun char-foldcase (char)
  (unless (has-case-p char) (return-from char-foldcase (list char)))
  (or (#-sb-unicode find-in-abridged-casefold-map #+sb-unicode find-in-perfect-hashmap
                    char "foldcases" t
                    (lambda (x) (mapcar #'code-char (ensure-list (cdr x)))))
      (char-lowercase char)))

(defun string-somethingcase (fn string special-fn)
  (let (result (len (length string)))
    (loop for index from 0 below len
       for char = (char string index)
       for cased = (or (funcall special-fn char index len)
                       (funcall fn char))
       do (loop for c in (remove :none cased) do (push c result)))
    (setf result (nreverse result))
    (coerce result 'string)))

(defun get-user-locale ()
  (let ((raw-locale
         #+(or win32 unix) (or (sb-ext:posix-getenv "LC_ALL")
                               (sb-ext:posix-getenv "LANG"))
         #-(or win32 unix) nil))
    (when raw-locale
      (let ((lang-code (string-downcase
                        (subseq raw-locale 0 (position #\_ raw-locale)))))
        (when lang-code
          (intern lang-code :keyword))))))


(defun uppercase (string &key locale)
  "Returns the full uppercase of STRING according to the Unicode standard.
The result is not guaranteed to have the same length as the input. If :LOCALE
is NIL, no language-specific case transformations are applied. If :LOCALE is a
keyword representing a two-letter ISO country code, the case transforms of that
locale are used. If :LOCALE is T, the user's current locale is used (Unix and
Win32 only)."
  (when (eq locale t) (setf locale (get-user-locale)))
  (string-somethingcase
   #'char-uppercase string
   #-sb-unicode (constantly nil)
   #+sb-unicode ;; code-char with a constant > 255 breaks the build
   #'(lambda (char index len)
       (declare (ignore len))
       (cond
         ((and (eql locale :lt) (char= char (code-char #x0307))
                  (loop for i from (1- index) downto 0
                     for c = (char string i)
                     do (case (combining-class c)
                          (0 (return (soft-dotted-p c)))
                          (230 (return nil))
                          (t t))
                     finally (return nil)))
          '(:none))
         ((and (or (eql locale :tr) (eql locale :az))
               (char= char #\i))
          (list (code-char #x0130)))
         (t nil)))))

(defun lowercase (string &key locale)
  "Returns the full lowercase of STRING according to the Unicode standard.
The result is not guaranteed to have the same length as the input.
:LOCALE has the same semantics as the :LOCALE argument to UPPERCASE."
  (when (eq locale t) (setf locale (get-user-locale)))
  (string-somethingcase
   #'char-lowercase string
   #-sb-unicode (constantly nil)
   #+sb-unicode
   #'(lambda (char index len)
       (cond
         ((and (char= char (code-char #x03a3))
               (loop for i from (1- index) downto 0
                  for c = (char string i)
                  do (cond ((cased-p c) (return t))
                           ((case-ignorable-p c))
                           (t (return nil)))
                  finally (return nil))
               (loop for i from (1+ index) below len
                  for c = (char string i)
                  do (cond ((cased-p c) (return nil))
                           ((case-ignorable-p c))
                           (t (return t)))
                  finally (return t)))
          (list (code-char #x03c2)))
       ((eql locale :lt)
        (mapcar
         #'code-char
         (cdr (or
               (assoc (char-code char)
                      '((#x00cc . (#x0069 #x0307 #x0300))
                        (#x00cd . (#x0069 #x0307 #x0301))
                        (#x0128 . (#x0069 #x0307 #x0303))))
               (and (loop for i from (1+ index) below len
                       for c = (char string i)
                       do (case (combining-class c)
                            (230 (return t))
                            (0 (return nil))
                            (t t))
                       finally (return nil))
                    (assoc (char-code char)
                           '((#x0049 . (#x0069 #x0307))
                             (#x004a . (#x006a #x0307))
                             (#x012e . (#x012f #x0307)))))))))
       ((or (eql locale :tr) (eql locale :az))
        (cond
          ((char= char (code-char #x0130)) (list #\i))
          ((and (char= char (code-char #x0307))
                (loop for i from (1- index) downto 0
                   for c = (char string i)
                   do (case (combining-class c)
                        (0 (return (char= c #\I)))
                        (230 (return nil))
                        (t t))
                   finally (return nil)))
           '(:none))
          ((and (char= char #\I)
                (loop for i from (1+ index) below len
                   for c = (char string i)
                   do (case (combining-class c)
                        (0 (return t))
                        (230 (return (char/= c (code-char #x0307))))
                        (t t))
                   finally (return t)))
           (list (code-char #x0131)))
          (t nil)))
       (t nil)))))

(defun titlecase (string &key locale)
  "Returns the titlecase of STRING. The resulting string can
be longer than the input.
:LOCALE has the same semantics as the :LOCALE argument to UPPERCASE."
  (when (eq locale t) (setf locale (get-user-locale)))
  (let ((words (words string))
        (cased nil))
   (loop for word in words
      for first-cased = (or (position-if #'cased-p word) 0)
      for pre = (subseq word 0 first-cased)
      for initial = (char word first-cased)
      for rest = (subseq word (1+ first-cased))
      do (let ((up (char-titlecase initial)) (down (lowercase rest)))
           #+sb-unicode
           (when (and (or (eql locale :tr) (eql locale :az))
                      (eql initial #\i))
             (setf up (list (code-char #x0130))))
           #+sb-unicode
           (when (and (eql locale :lt)
                      (soft-dotted-p initial)
                      (eql (char down
                                 (position-if
                                  #'(lambda (c)
                                      (or (eql (combining-class c) 0)
                                          (eql (combining-class c) 230))) down))
                           (code-char #x0307)))
             (setf down (delete (code-char #x0307) down :count 1)))
           (push (concatenate 'string pre up down) cased)))
   (apply #'concatenate 'string (nreverse cased))))

(defun casefold (string)
  "Returns the full casefolding of STRING according to the Unicode standard.
Casefolding removes case information in a way that allows the results to be used
for case-insensitive comparisons.
The result is not guaranteed to have the same length as the input."
  (string-somethingcase #'char-foldcase string (constantly nil)))


;;; Unicode break algorithms
;;; In all the breaking methods:
;;; (brk) establishes a break between `first` and `second`
;;; (nobrk) prevents a break between `first` and `second`
;;; Setting flag=T/state=:nobrk-next prevents a break between `second` and `third`

(defun grapheme-break-class (character)
  "Returns the grapheme breaking class of CHARACTER, as specified in UAX #29."
  (let ((cp (when character (char-code character)))
        (gc (when character (general-category character)))
        (not-spacing-mark
         #(#x102b #x102c #x1038 #x1062 #x1063 #x1064 #x1067 #x1068 #x1069
           #x106a #x106b #x106c #x106d #x1083 #x1087 #x1088 #x1089 #x108a
           #x108b #x108c #x108f #x109a #x109b #x109c #x19b0 #x19b1 #x19b2
           #x19b3 #x19b4 #x19b8 #x19b9 #x19bb #x19bc #x19bd #x19be #x19bf
           #x19c0 #x19c8 #x19c9 #x1a61 #x1a63 #x1a64 #xaa7b #xaa7d #x11720
           #x11721)))
    (cond
      ((not character) nil)
      ((= cp 10) :lf)
      ((= cp 13) :cr)
      ((or (and (member gc '(:zl :zp :cc :cf))
                (not (proplist-p character :prepended-concatenation-mark))
                (not (<= #x200c cp #x200d))
                ;; not documented but in the normative file
                (not (<= #xe0020 cp #xe007f)))
           ;; From Cn and Default_Ignorable_Code_Point
           (eql cp #x2065) (eql cp #xe0000)
           (<= #xfff0 cp #xfff8)
           (<= #xe0002 cp #xe001f)
           (<= #xe0080 cp #xe00ff)
           (<= #xe01f0 cp #xe0fff)) :control)
      ((or (member gc '(:mn :me))
           (proplist-p character :other-grapheme-extend)
           (proplist-p character :emoji-modifier))
       :extend)
      ((= cp #x200d) :zwj)
      ((<= #x1f1e6 cp #x1f1ff) :regional-indicator)
      ((or
        ;; Consonant_Preceding_Repha
        (= cp #x0d4e) (= cp #x113d1) (= cp #x11941) (= cp #x11d46) (= cp #x11f02)
        ;; Consonant_Prefixed
        (<= #x111c2 cp #x111c3) (= cp #x1193f) (<= #x11a84 cp #x11a89)
        (proplist-p character :prepended-concatenation-mark))
       :prepend)
      ((and (or (eql gc :mc)
                (eql cp #x0e33) (eql cp #x0eb3))
            (not (binary-search cp not-spacing-mark))) :spacing-mark)
      ;; Kirat Rai vowels
      ((or (= cp #x16d63) (<= #x16d67 cp #x16d6a)) :v)
      ((hangul-syllable-type character)))))

(macrolet ((def (name extendedp)
             `(defun ,name (function string)
                (declare (dynamic-extent function))
                (do* ((length (length string))
                      (start 0)
                      (end 1 (1+ end))
                      (char1 nil)
                      (c1 nil)
                      (char2 (char string 0))
                      (c2 (and (> (length string) 0) (grapheme-break-class char2)))
                      (extended-pictographic-state nil)
                      (incb-state nil)
                      (nri (if (eql c2 :regional-indicator) 1 0)))
                     ((>= end length)
                      (if (= end length) (progn (funcall function string start end) nil)))
                  (flet ((brk () (funcall function string start end) (setf start end)))
                    (shiftf char1 char2 (char string end))
                    (shiftf c1 c2 (grapheme-break-class char2))
                    (if (eql c2 :regional-indicator) (incf nri) (setf nri 0))
                    (setf extended-pictographic-state
                          (cond
                            ((proplist-p char1 :extended-pictographic) :start)
                            ((and (member extended-pictographic-state '(:start :extend))
                                  (eql c1 :extend))
                             :extend)
                            ((and (member extended-pictographic-state '(:start :extend))
                                  (eql c1 :zwj))
                             :zwj)
                            (t nil)))
                    (setf incb-state
                          (cond
                            ((proplist-p char1 :indic-conjunct-break=linker) :linker)
                            ((and (eql incb-state :linker)
                                  (proplist-p char1 :indic-conjunct-break=extend))
                             :linker)
                            (t nil)))
                    (cond
                      ((and (eql c1 :cr) (eql c2 :lf)))
                      ((or (member c1 '(:control :cr :lf))
                           (member c2 '(:control :cr :lf)))
                       (brk))
                      ((or (and (eql c1 :l) (member c2 '(:l :v :lv :lvt)))
                           (and (or (eql c1 :v) (eql c1 :lv))
                                (or (eql c2 :v) (eql c2 :t)))
                           (and (eql c2 :t) (or (eql c1 :lvt) (eql c1 :t)))))
                      ((member c2 '(:extend :zwj)))
                      ,@(when extendedp
                          `(((or (eql c2 :spacing-mark) (eql c1 :prepend)))
                            ((and (eql incb-state :linker)
                                  (proplist-p char2 :indic-conjunct-break=consonant)))))
                      ((and (eql extended-pictographic-state :zwj)
                            (proplist-p char2 :extended-pictographic)))
                      ((and (eql c1 :regional-indicator) (eql c2 :regional-indicator) (evenp nri)))
                      (t (brk))))))))
  (def map-legacy-grapheme-boundaries nil)
  (def map-grapheme-boundaries t))

(macrolet ((def (name mapper)
             `(defun ,name (function string)
                (let ((array (make-array 0 :element-type (array-element-type string) :adjustable t :displaced-to string)))
                  (flet ((fun (string start end)
                           (declare (type string string))
                           (funcall function (adjust-array array (- end start) :displaced-to string :displaced-index-offset start))))
                    (declare (dynamic-extent #'fun))
                    (,mapper #'fun string))))))
  (def map-legacy-graphemes map-legacy-grapheme-boundaries)
  (def map-graphemes map-grapheme-boundaries))

(defun graphemes (string)
  "Breaks STRING into graphemes according to the default
grapheme breaking rules specified in UAX #29, returning a list of strings."
  (let (result)
    (map-graphemes (lambda (a) (push (subseq a 0) result)) string)
    (nreverse result)))

(defun word-break-class (character)
  "Returns the word breaking class of CHARACTER, as specified in UAX #29."
  ;; Words use graphemes as characters to deal with the ignore rule
  (when (listp character)
    (setf character (car character)))
  (let ((cp (when character (char-code character)))
        (gc (when character (general-category character)))
        (newlines
         (coerce-to-ordered-ranges #(#xb #xc #x0085 #x0085 #x2028 #x2029)))
        (also-katakana
         (coerce-to-ordered-ranges
          #(#x3031 #x3035 #x309b #x309c
            #x30a0 #x30a0 #x30fc #x30fc
            #xff70 #xff70)))
        (also-aletter
         #(#x00b8
           #x02c2 #x02c3 #x02c4 #x02c5 #x02d2 #x02d3 #x02d4 #x02d5 #x02d6 #x02d7
           #x02de #x02df
           #x02e5 #x02e6 #x02e7 #x02e8 #x02e9 #x02ea #x02eb
           #x02ed #x02ef #x02f0 #x02f1 #x02f2 #x02f3 #x02f4 #x02f5
           #x02f6 #x02f7 #x02f8 #x02f9 #x02fa #x02fb #x02fc #x02fd #x02fe #x02ff
           #x055a #x055b #x055c #x055e #x058a
           #x05f3 #x070f #xa708 #xa709 #xa70a #xa70b #xa70c #xa70d #xa70e #xa70f
           #xa710 #xa711 #xa712 #xa713 #xa714 #xa715 #xa716
           #xa720 #xa721 #xa789 #xa78a #xab5b))
        (midnumlet #(#x002e #x2018 #x2019 #x2024 #xfe52 #xff07 #xff0e))
        (midletter
         #(#x003a #x00b7 #x0387 #x055f #x05f4 #x2027 #xfe13 #xfe55 #xff1a))
        (midnum
         ;; Grepping of Line_Break = IS adjusted per UAX #29
         #(#x002c #x003b #x037e #x0589 #x060c #x060d #x066c #x07f8 #x2044
           #xfe50 #xfe54 #xff0c #xff1b))
        (zs-and-glue
         ;; Grepping of Line_Break = ";GL.*Zs"
         #(#x00a0 #x2007 #x202f)))
    (cond
      ((not character) nil)
      ((= cp 10) :lf)
      ((= cp 13) :cr)
      ((ordered-ranges-member cp newlines) :newline)
      ((or (eql (grapheme-break-class character) :extend)
           (and (eql gc :mc) (not (= cp #x200d)))) :extend)
      ((= cp #x200d) :zwj)
      ((<= #x1f1e6 cp #x1f1ff) :regional-indicator)
      ((and (eql gc :cf) (not (<= #x200b cp #x200d))
            (not (proplist-p character :prepended-concatenation-mark)))
       :format)
      ((or (eql (script character) :katakana)
           (ordered-ranges-member cp also-katakana)) :katakana)
      ((and (eql (script character) :hebrew) (eql gc :lo)) :hebrew-letter)
      ((and (or (alphabetic-p character) (binary-search cp also-aletter))
            (not (or (ideographic-p character)
                     (eql (line-break-class character) :sa)
                     (eql (script character) :hiragana)))) :aletter)
      ((= cp #x27) :single-quote)
      ((= cp #x22) :double-quote)
      ((binary-search cp midnumlet) :midnumlet)
      ((binary-search cp midletter) :midletter)
      ((binary-search cp midnum) :midnum)
      ((or (eql gc :nd) (eql (line-break-class character) :nu)) :numeric)
      ((or (eql gc :pc) (= cp #x202f)) :extendnumlet)
      ((and (eql gc :zs) (not (binary-search cp zs-and-glue))) :wsegspace)
      (t nil))))

(defmacro flatpush (thing list)
  (let ((%thing (gensym)) (%i (gensym)))
    `(let ((,%thing ,thing))
       (if (listp ,%thing)
           (dolist (,%i ,%thing)
             (push ,%i ,list))
           (push ,%thing ,list)))))

(defun words (string)
  "Breaks STRING into words according to the default
word breaking rules specified in UAX #29. Returns a list of strings"
  (let ((chars (coerce string 'list))
        words word flag)
    (flatpush (car chars) word)
    (do ((first (car chars) second)
         (tail (cdr chars) (cdr tail))
         (second (cadr chars) (cadr tail))
         (nri 0))
        ((not first) (nreverse (mapcar #'(lambda (l) (coerce l 'string)) words)))
      (flet ((extended-word-break-class (list)
               (loop for tail on list
                     for thing = (car tail)
                     for class = (word-break-class thing)
                     while thing
                     unless (or (eql class :format) (eql class :extend) (eql class :zwj))
                       return class))
             (brk () (push (nreverse word) words) (setf word nil) (flatpush second word))
             (nobrk () (flatpush second word)))
        (let ((c1 (word-break-class first))
              (c2 (word-break-class second))
              (c3 (extended-word-break-class (cdr tail))))
          (when (eql c1 :regional-indicator)
            (incf nri (if (atom first) 1 (count :regional-indicator first :key #'word-break-class))))
          (cond
            ;; handle multiple no-breaks
            (flag
             (nobrk)
             (unless (or (eql c2 :format) (eql c2 :extend) (eql c2 :zwj))
               (setf flag nil)))
            ((and (eql c1 :cr) (eql c2 :lf)) (nobrk))
            ;; CR+LF is handled in the line above
            ((or (eql c1 :newline) (eql c1 :cr) (eql c1 :lf)
                 (eql c2 :newline) (eql c2 :cr) (eql c2 :lf)) (brk))
            ((and (eql c1 :zwj) (and second (proplist-p second :extended-pictographic)))
             (nobrk))
            ((and (eql c1 :wsegspace) (eql c2 :wsegspace)) (nobrk))
            ((or (eql c2 :format) (eql c2 :extend) (eql c2 :zwj))
             ;; handle Any x (Format|Extend|ZWJ)
             (nobrk))
            (t
             (when (or (eql c1 :format) (eql c1 :extend) (eql c1 :zwj))
               ;; find the class of the non-ZWJ_FE character preceding in this word, if any
               (setf c1 (loop for char in word
                              for class = (word-break-class char)
                              unless (or (eql class :format) (eql class :extend) (eql class :zwj))
                              do (return class))))
             (cond
               ((and (or (eql c1 :aletter) (eql c1 :hebrew-letter))
                     (or (eql c2 :aletter) (eql c2 :hebrew-letter))) (nobrk))
               ((and (or (eql c1 :aletter) (eql c1 :hebrew-letter))
                     (member c2 '(:midletter :midnumlet :single-quote))
                     (or (eql c3 :aletter) (eql c3 :hebrew-letter)))
                (nobrk) (setf flag t)) ; Handle the multiple breaks from this rule
               ((and (eql c1 :hebrew-letter) (eql c2 :double-quote)
                     (eql c3 :hebrew-letter))
                (nobrk) (setf flag t))
               ((and (eql c1 :hebrew-letter) (eql c2 :single-quote)) (nobrk))
               ((or (and (eql c1 :numeric) (member c2 '(:numeric :aletter :hebrew-letter)))
                    (and (eql c2 :numeric) (member c1 '(:numeric :aletter :hebrew-letter))))
                (nobrk))
               ((and (eql c1 :numeric)
                     (member c2 '(:midnum :midnumlet :single-quote))
                     (eql c3 :numeric))
                (nobrk) (setf flag t))
               ((and (eql c1 :katakana) (eql c2 :katakana)) (nobrk))
               ((or (and (member c1
                                 '(:aletter :hebrew-letter :katakana
                                   :numeric :extendnumlet)) (eql c2 :extendnumlet))
                    (and (member c2
                                 '(:aletter :hebrew-letter :katakana
                                   :numeric :extendnumlet)) (eql c1 :extendnumlet)))
                (nobrk))
               ((and (eql c1 :regional-indicator) (eql c2 :regional-indicator) (oddp nri))
                (nobrk))
               (t (brk))))))))))

(defun sentence-break-class (character)
  "Returns the sentence breaking class of CHARACTER, as specified in UAX #29."
  (when (listp character)
    (setf character (car character)))
  (let ((cp (when character (char-code character)))
        (gc (when character (general-category character)))
        (aterms #(#x002e #x2024 #xfe52 #xff0e))
        (scontinues
         #(#x002c #x002d #x003a #x003b #x037e #x055d #x060c #x060d #x07f8 #x1802 #x1808
           #x2013 #x2014 #x3001 #xfe10 #xfe11 #xfe13 #xfe14 #xfe31 #xfe32 #xfe50
           #xfe51 #xfe54 #xfe55 #xfe58 #xfe63 #xff0c #xff0d #xff1a #xff1b #xff64)))
    (cond
      ((not character) nil)
      ((= cp 10) :lf)
      ((= cp 13) :cr)
      ((or (member gc '(:mn :me))
           (proplist-p character :other-grapheme-extend)
           (= cp #x200d)
           (eql gc :mc))
       :extend)
      ((or (eql cp #x0085) (<= #x2028 cp #x2029)) :sep)
      ((and (eql gc :cf) (not (<= #x200c cp #x200d))
            (not (eql (line-break-class character) :nu)))
       :format)
      ((whitespace-p character) :sp)
      ((and (lowercase-p character)
            (not (<= #x10d0 cp #x10fa))
            (not (<= #x10fd cp #x10ff)))
       :lower)
      ((or (eql gc :lt)
           (and (uppercase-p character)
                (not (<= #x1c90 cp #x1cba))
                (not (<= #x1cbd cp #x1cbf))))
       :upper)
      ((or (alphabetic-p character) (eql cp #x00a0) (eql cp #x05f3)) :oletter)
      ((or (eql gc :nd) (eql (line-break-class character) :nu)) :numeric)
      ((binary-search cp aterms) :aterm)
      ((binary-search cp scontinues) :scontinue)
      ((proplist-p character :sentence-terminal) :sterm)
      ((and (or (member gc '(:ps :pe))
                (eql (line-break-class character) :qu)))
       :close)
      (t nil))))

(defun sentence-prebreak (string)
  "Pre-combines some sequences of characters to make the sentence-break
algorithm simpler..
Specifically,
- Combines any character with the following extend of format characters
- Combines CR + LF into '(CR LF)
- Combines any run of :close* :sp* into one character"
  (let ((chars (coerce string 'list))
        cluster clusters last-seen sp-run)
    (labels ((flush () (if (cdr cluster) (push (nreverse cluster) clusters)
                           (if cluster (push (car cluster) clusters)))
                    (setf cluster nil))
             (brk (x)
               (flush) (push x clusters))
             (nobrk (x) (push x cluster)))
    (loop for ch in chars
       for type = (sentence-break-class ch)
       do (cond
            ((and (eql last-seen :cr) (eql type :lf)) (nobrk ch) (flush) (setf last-seen nil))
            ((eql type :sep) (brk ch) (setf last-seen nil))
            ((eql last-seen :cr) (flush) (nobrk ch) (setf last-seen type))
            ((eql type :cr) (flush) (nobrk ch) (setf last-seen :cr))
            ((eql type :lf) (brk ch) (setf last-seen nil))
            ((and last-seen (or (eql type :extend) (eql type :format)))
             (nobrk ch))
            ((eql type :close)
             (unless (eql last-seen :close) (flush))
             (nobrk ch) (setf last-seen :close sp-run nil))
            ((eql type :sp)
             (unless (or (and (not sp-run) (eql last-seen :close)) (eql last-seen :sp))
               (flush) (setf sp-run t))
             (nobrk ch) (setf last-seen :sp))
            (t (flush) (nobrk ch) (setf last-seen type sp-run nil))))
    (flush) (nreverse clusters))))

(defun sentences (string)
  "Breaks STRING into sentences according to the default
sentence breaking rules specified in UAX #29"
  (let ((special-handling '(:close :sp :sep :cr :lf :scontinue :sterm :aterm))
        (chars (sentence-prebreak string))
        sentence sentences state)
    (flatpush (car chars) sentence)
    (do ((first (car chars) second)
         (tail (cdr chars) (cdr tail))
         (second (cadr chars) (cadr tail))
         (third (caddr chars) (caddr tail)))
        ((not first)
         (progn
           ; Shake off last sentence
           (when sentence (push (nreverse sentence) sentences))
           (nreverse (mapcar #'(lambda (l) (coerce l 'string)) sentences))))
      (flet ((brk () (push (nreverse sentence) sentences)
                  (setf sentence nil) (flatpush second sentence))
             (nobrk () (flatpush second sentence)))
      (let ((c1 (sentence-break-class first))
            (c2 (sentence-break-class second))
            (c3 (sentence-break-class third)))
        (cond
          ((eql state :brk-next) (brk) (setf state nil))
          ((eql state :nobrk-next) (nobrk) (setf state nil))
          ((member c1 '(:sep :cr :lf)) (brk))
          ((and (eql c1 :aterm) (eql c2 :numeric)) (nobrk))
          ((and (member c1 '(:lower :upper)) (eql c2 :aterm)
                (eql c3 :upper)) (nobrk) (setf state :nobrk-next))
          ((or (and (member c1 '(:sterm :aterm)) (member c2 '(:close :sp))
                    (member c3 '(:scontinue :sterm :aterm)))
               (and (member c1 '(:sterm :aterm))
                    (member c2 '(:scontinue :sterm :aterm))))
           (nobrk) (when (member c2 '(:close :sp)) (setf state :nobrk-next)))
          ((and (member c1 '(:sterm :aterm)) (member c2 '(:close :sp))
                (member c3 '(:sep :cr :lf)))
           (nobrk) (setf state :nobrk-next)) ;; Let the linebreak call (brk)
          ((and (member c1 '(:sterm :aterm)) (member c2 '(:sep :cr :lf)))
           (nobrk)) ; Doesn't trigger rule 8
          ((eql c1 :sterm) ; Not ambiguous anymore, rule 8a already handled
           (if (member c2 '(:close :sp))
               (progn (nobrk) (setf state :brk-next))
               (brk)))
          ((and (eql c2 :sterm) third (not (member c3 special-handling)))
           (nobrk) (setf state :brk-next)) ; STerm followed by nothing important
          ((or (eql c1 :aterm)
               (and (eql c2 :aterm) third
                    (not (member c3 special-handling)) (not (eql c3 :numeric))))
           ; Finally handle rule 8
           (if (loop for c in
                    (if (and third (not (or (member c3 special-handling)
                                            (eql c3 :numeric))))
                        (cdr tail) tail)
                  for type = (sentence-break-class c) do
                    (when (member type '(:oletter :upper :sep :cr :lf
                                         :sterm :aterm))
                      (return nil))
                    (when (eql type :lower) (return t)) finally (return nil))
               ; Ambiguous case
               (progn (nobrk) (setf state :nobrk-next))
               ; Otherwise
               (if (member c2 '(:close :sp :aterm))
                   (progn (nobrk) (setf state :brk-next))
                   (brk))))
          (t (nobrk))))))))

;;; Handles the resolution of line breaking classes according to rule LB1
(defun lb1-line-break-class (character)
  (when (listp character) (setf character (car character)))
  (when (null character) (return-from lb1-line-break-class :nil))
  (let ((class (line-break-class character)))
    (case class
      (:ai :al)
      (:xx :al)
      (:sa (if (member (general-category character) '(:mn :mc)) :cm :al))
      (:cj :ns)
      (:sg (error "The character ~S is a surrogate, which should not
appear in an SBCL string. The line-breaking behavior of surrogates is undefined."
                  character))
      (t class))))

(defun line-prebreak (string)
  (let ((chars (coerce string 'list))
        cluster clusters last-seen)
    (loop for char in chars
       for type = (lb1-line-break-class char)
       do
         (when
             (and cluster
                  (or
                   (not (or (eql type :cm) (eql type :zwj)))
                   (and (or (eql type :cm) (eql type :zwj))
                        (member last-seen '(nil :bk :cr :lf :nl :sp :zw)))))
           (if (cdr cluster)
               (push (nreverse cluster) clusters)
               (push (car cluster) clusters))
           (setf cluster nil))
         (when (null cluster)
           (setf last-seen type))
         (push char cluster))
    (if (cdr cluster)
        (push (nreverse cluster) clusters)
        (push (car cluster) clusters))
    (nreverse clusters)))

(defun aksara-p (c class)
  (or (member class '(:ak :as))
      (and c (eql (char-code (if (consp c) (car c) c)) #x25cc))))

(defun ak-or-circle-p (c class)
  (or (eql class :ak)
      (and c (eql (char-code (if (consp c) (car c) c)) #x25cc))))

(defun lb10-east-asian-p (c)
  ;; LB10 demands not only that unattached CM (and ZWJ) be considered
  ;; to be of class AL for subsequent rules, but also that they be
  ;; considered to have no East Asian Width property, even if the
  ;; underlying character does have such a property.  This doesn't
  ;; matter in practice for ZWJ, but there are CMs whose
  ;; lb1-line-break-class is AL but which have an East Asian Width.
  ;; Exclude them here.
  (when c
    (let ((ch (if (consp c) (car c) c)))
      (and (not (eql (line-break-class ch) :cm))
           (member (east-asian-width ch) '(:h :w :f))))))

(defun line-break-annotate (string)
  (let ((chars (line-prebreak string))
        zeroth first second (t0 :sot) t1 t2 tail (ret (list :cant))
        state after-spaces nri lb25-state)
    (macrolet ((cmpush (thing)
                 (let ((gthing (gensym)))
                   `(let ((,gthing ,thing))
                      (if (listp ,gthing)
                          (loop for (c next) on ,gthing do
                               (push c ret)
                               (when next (push :cant ret)))
                          (push ,thing ret)))))
               (between (a b action)
                 (let ((atest (if (eql a :any) t
                                  (if (listp a)
                                      (if (eql (car a) 'not)
                                          `(not (member t1 ,(cadr a)))
                                          `(member t1 ,a))
                                      `(eql t1 ,a))))
                       (btest (if (eql b :any) t
                                  (if (listp b)
                                      `(member t2 ,b)
                                      `(eql t2 ,b)))))
                 `(when (and ,atest ,btest)
                    (cmpush ,action)
                    (cmpush second)
                    (go tail))))
               (after-spaces (a b action)
                 (let ((atest (if (eql a :any) t
                                  (if (listp a)
                                      `(member t1 ,a)
                                      `(eql t1 ,a))))
                       (btest (if (eql b :any) t
                                  (if (listp b)
                                      `(member type ,b)
                                      `(eql type ,b)))))
                   `(when
                        (and ,atest
                             (loop for c in tail
                                for type = (lb1-line-break-class c)
                                do
                                  (when (not (eql type :sp))
                                    (return ,btest))))
                      (if (eql t2 :sp)
                         (progn (cmpush :cant)
                                (cmpush second)
                                (setf state :eat-spaces)
                                (setf after-spaces ,action)
                                (go tail))
                         (progn (cmpush ,action)
                                (cmpush second)
                                (go tail)))))))

      (cmpush (car chars))
      (setf first (car chars))
      (setf tail (cdr chars))
      (setf second (car tail))
      (setf nri 0)
      (tagbody
       top
         (when (not first) (go end))
         (setf t1 (lb1-line-break-class first))
         (setf t2 (lb1-line-break-class second))
         (if (and (eql t1 :ri) (eql t2 :ri)) (incf nri) (setf nri 0))
         (setf lb25-state
               ;; For use in LB25:
               ;; - NU (SY | IS)* -> :NU
               ;; - NU (SY | IS)* (CL | CP) -> :CL
               (case t1
                 (:nu :nu)
                 ((:sy :is) (if (eql lb25-state :nu) :nu nil))
                 ((:cl :cp) (if (eql lb25-state :nu) :cl nil))
                 (t nil)))
         (between :any :nil :must)      ; LB3
         (when (and (eql state :eat-spaces) (eql t2 :sp))
           (cmpush :cant) (cmpush second) (go tail))
         (between :bk :any :must)                    ; LB4
         (between :cr :lf :cant)                     ; LB5
         (between '(:cr :lf :nl) :any :must)         ; LB5
         (between :any '(:zw :bk :cr :lf :nl) :cant) ; LB6, LB7
         (when after-spaces (cmpush after-spaces) (cmpush second)
               (setf state nil after-spaces nil) (go tail))
         (after-spaces :zw :any :can)                ; LB8
         (let ((tl (if (listp first) (lb1-line-break-class (car (last first))) t1)))
           (when (eql tl :zwj)                       ; LB8a
             (cmpush :cant) (cmpush second) (go tail)))
         ;; LB9 handled in LINE-PREBREAK
         (when (member t1 '(:zwj :cm)) (setf t1 :al))          ; LB10
         (when (member t2 '(:zwj :cm)) (setf t2 :al))          ; LB10
         (between :any :wj :cant)                    ; LB11
         (between :wj :any :cant)                    ; LB11
         (between :gl :any :cant)                    ; LB12
         (between (not '(:sp :hy :hh)) :gl :cant)    ; LB12a
         (between :any '(:cl :cp :ex :sy) :cant)     ; LB13
         (after-spaces :op :any :cant)               ; LB14
         (when (and (member t0 '(:sot :bk :cr :lf :nl :op :qu :gl :sp :zw))
                    (eql t1 :qu)
                    (eql (general-category (if (consp first) (car first) first)) :pi))
           (after-spaces :qu :any :cant))            ; LB15a
         (after-spaces '(:cl :cp) :ns :cant)         ; LB16
         (after-spaces :b2 :b2 :cant)                ; LB17
         (between :any :sp :cant) ; LB7, here after all AFTER-SPACES calls
         (when (and (eql t2 :qu)
                    (eql (general-category (if (consp second) (car second) second)) :pf)
                    (member (lb1-line-break-class (cadr tail))
                            '(:sp :gl :wj :cl :qu :cp :ex :is :sy :bk :cr :lf :nl :zw :nil)))
           (between :any :qu :cant)) ; LB15b
         (when (eql (lb1-line-break-class (cadr tail)) :nu)
           (between :sp :is :can))   ; LB15c
         (between :any :is :cant)    ; LB15d
         (between :sp :any :can)  ; LB18
         (unless (eql (general-category (if (consp second) (car second) second)) :pi)
           (between :any :qu :cant)) ; LB19
         (unless (eql (general-category (if (consp first) (car first) first)) :pf)
           (between :qu :any :cant)) ; LB19
         (unless (lb10-east-asian-p first)
           (between :any :qu :cant)) ; LB19a
         (unless (lb10-east-asian-p (cadr tail))
           (between :any :qu :cant)) ; LB19a
         (unless (lb10-east-asian-p second)
           (between :qu :any :cant)) ; LB19a
         (unless (lb10-east-asian-p zeroth)
           (between :qu :any :cant)) ; LB19a
         (between :any :cb :can)  ; LB20
         (between :cb :any :can)  ; LB20
         (when (member t0 '(:sot :bk :cr :lf :nl :sp :zw :cb :gl))
           (between '(:hy :hh) '(:al :hl) :cant)) ; LB20a
         (between :any '(:ba :hh :hy :ns) :cant) ; LB21
         (between :bb :any :cant)              ; LB21
         (when (and (eql t0 :hl) (not (eql t2 :hl)))
           (between '(:hy :hh) :any :cant)) ; LB21a
         (between :sy :hl :cant)               ; LB21b
         (between :any :in :cant) ; LB22
         (between '(:al :hl) :nu :cant)                         ; LB23
         (between :nu '(:al :hl) :cant)                         ; LB23
         (between :pr '(:id :eb :em) :cant)        ; LB23a
         (between '(:id :eb :em) :po :cant)        ; LB23a
         (between '(:pr :po) '(:al :hl) :cant)     ; LB24
         (between '(:al :hl) '(:pr :po) :cant)     ; LB24
         (when (eql lb25-state :cl)
           (between '(:cl :cp) '(:po :pr) :cant)) ; LB25, first four cases
         (when (eql lb25-state :nu)
           (between '(:nu :sy :is) '(:po :pr :nu) :cant)) ; LB25, three NU (SY | IS)* x ? cases
         (when (or (eql (lb1-line-break-class (cadr tail)) :nu)
                   (and (eql (lb1-line-break-class (cadr tail)) :is)
                        (eql (lb1-line-break-class (caddr tail)) :nu)))
           (between '(:po :pr) :op :cant)) ; LB25, four ? x OP (IS)? NU cases
         (between '(:po :pr :hy :is) :nu :cant) ; LB25, four ? x NU cases
         (between :jl '(:jl :jv :h2 :h3) :cant)         ; LB26
         (between '(:jv :h2) '(:jv :jt) :cant)          ; LB26
         (between '(:jt :h3) :jt :cant)                 ; LB26
         (between '(:jl :jv :jt :h2 :h3) :po :cant)        ; LB27
         (between :pr '(:jl :jv :jt :h2 :h3) :cant)        ; LB27
         (between '(:al :hl :is) '(:al :hl) :cant) ; LB28, LB29
         (when (aksara-p second t2)
           (between :ap :any :cant))               ; LB28a
         (when (aksara-p first t1)
           (between :any '(:vf :vi) :cant))        ; LB28a
         (when (and (aksara-p zeroth t0)
                    (ak-or-circle-p second t2))
           (between :vi :any :cant))               ; LB28a
         (when (and (aksara-p first t1)
                    (aksara-p second t2)
                    (eql (lb1-line-break-class (cadr tail)) :vf))
           (between :any :any :cant))              ; LB28a
         (unless (lb10-east-asian-p second)
           (between '(:al :hl :nu) :op :cant))        ; LB30
         (unless (lb10-east-asian-p first)
           (between :cp '(:al :hl :nu) :cant))        ; LB30
         (between :ri :ri (if (oddp nri) :cant :can)) ; LB30a
         (between :eb :em :cant)                      ; LB30b
         (let ((firstchar (if (consp first) (car first) first)))
           (when (and (eql (general-category firstchar) :cn)
                      (proplist-p firstchar :extended-pictographic))
             (between :any :em :cant)))               ; LB30b
         (between :any :any :can)       ; LB31
       tail
         (setf zeroth first t0 t1)
         (setf first second)
         (setf tail (cdr tail))
         (setf second (car tail))
         (go top)
       end)
      ;; LB3 satisfied by (:any :nil) -> :must
      (setf ret (nreverse ret))
      ret)))

(defun break-list-at (list n)
  (let ((tail list) (pre-tail nil))
    (loop repeat n do (setf pre-tail tail) (setf tail (cdr tail)))
    (setf (cdr pre-tail) nil)
    (values list tail)))

(defun lines (string &key (margin *print-right-margin*))
  "Breaks STRING into lines that are no wider than :MARGIN according to the
line breaking rules outlined in UAX #14. Combining marks will always be kept
together with their base characters, and spaces (but not other types of
whitespace) will be removed from the end of lines. If :MARGIN is unspecified,
it defaults to 80 characters"
  (when (string= string "") (return-from lines (list "")))
  (unless margin (setf margin 80))
  (do* ((chars (line-break-annotate string))
        line lines (filled 0) last-break-distance
        (break-type (car chars) (car tail))
        (char (cadr chars) (cadr tail))
        (tail (cddr chars) (cddr tail)))
       ((not break-type)
        (mapcar #'(lambda (s) (coerce s 'string)) (nreverse lines)))
    (ecase break-type
      (:cant
       (push char line)
       (unless (eql (line-break-class char) :cm)
         (incf filled))
       (when last-break-distance (incf last-break-distance)))
      (:can
       (push char line)
       (setf last-break-distance 1)
       (incf filled))
      (:must
       (push char line)
       (setf last-break-distance 1)
       (incf filled)
       (go break)))
    (if (> filled margin)
        (go break)
        (go next))
   break
    (when (not last-break-distance)
      ;; If we don't have any line breaks, remove the last thing we added that
      ;; takes up space, and all its combining marks
      (setf last-break-distance
            (1+ (loop for c in line while (eql (line-break-class c) :cm) summing 1))))
    (multiple-value-bind (next-line this-line) (break-list-at line last-break-distance)
      (loop while (eql (line-break-class (car this-line)) :sp)
         do (setf this-line (cdr this-line)))
      (push (nreverse this-line) lines)
      (setf line next-line)
      (setf filled (length line))
      (setf last-break-distance nil))
   next))


;;; Collation
(defun unpack-collation-key (key)
  (flet ((unpack (value)
           (list (ldb (byte 16 16) value)
                 (ldb (byte 11 5) value)
                 (ldb (byte 5 0) value))))
    (declare (inline unpack))
    (loop for i by 32 below (max (integer-length key) 1)
          collect (unpack (ldb (byte 32 i) key)))))

(declaim (inline variable-p))
(defun variable-p (x)
  (symbol-macrolet ((inclusive-bounds '#.(read-lisp-expr-file "other-collation-info")))
    (<= (car inclusive-bounds) x (cdr inclusive-bounds))))

;;; I wanted to check the the performance of a non-minimal perfect hash function.
;;; As expected, the simpler non-minimal formula is faster, but it uses 2^16
;;; cells for the key and value vectors which is either less or more wasteful
;;; than a hash-table depending on machine word size.
;;;
;;; Core file sizes:
;;;     32-bit      64-bit
;;;   ----------  ----------
;;;    26125916    38770040    hash-table
;;;    25982340    38868336    non-minimal perfect hash
;;;    25736204    38376736    minimal perfect hash

(macrolet
    ((lookup-collation-key (key-expr)
       (let*
          ((data (let ((*read-base* 16)) (read-lisp-expr-file "collation")))
           (key-type (or #+64-bit 'fixnum t))
           ;; The hash values that are passed to the perfect hash generator
           ;; are derived from MIX-EXPR on the key, because taking a slice
           ;; of 32 bits anywhere within the keys as they are yields duplicates.
           ;; The function at the bottom of this file can find the shift amounts
           ;; that work.
           (mix-expr '(ldb (byte 32 0) (logxor (ash k -25) k)))
           (mixfun (compile nil `(lambda (x &aux (k (the ,key-type (car x))))
                                   ,mix-expr)))
           (hash-array (map '(array (unsigned-byte 32) (*)) mixfun data))
           (lexpr (perfect-hash-lambda hash-array "collation"))
           (phashfun (sb-c::compile-perfect-hash lexpr hash-array))
           ;; N will just be (LENGTH DATA) when the hash is minimal-perfect
           (n (1+ (loop for pair across data
                        maximize (funcall phashfun (funcall mixfun pair)))))
           (domain (make-array n :element-type key-type
                               :initial-element (if (eq key-type 'fixnum) -1)))
           ;; One of the elements is a 574-bit integer- Look at the line whose
           ;; CAR is #xFDFA (I have absolutely no idea how this table works)
           (range (make-array n :initial-element nil)))
         (dovector (pair data)
           (let ((phash (funcall phashfun (funcall mixfun pair))))
             (aver (null (aref range phash)))
             (setf (aref domain phash) (car pair) (aref range phash) (cdr pair))))
         `(let* ((k ,key-expr) (phash (,lexpr ,mix-expr)))
            (if (and (< phash ,n) (eql (aref ,domain phash) k))
                (svref ,range phash))))))

(declaim (inline pack-3-codepoints))
(eval-when (:compile-toplevel :load-toplevel :execute)
  (defun pack-3-codepoints (first &optional (second 0) (third 0))
    (declare (type (unsigned-byte 21) first second third))
    (sb-c::mask-signed-field 63 (logior first (ash second 21) (ash third 42)))))

(defun collation-key (string start end)
  (let (char1
        (char2 (code-char 0))
        (char3 (code-char 0)))
    (case (- end start)
      (1 (setf char1 (char string start)))
      (2 (setf char1 (char string start)
               char2 (char string (+ start 1))))
      (3 (setf char1 (char string start)
               char2 (char string (+ start 1))
               char3 (char string (+ start 2))))
      (t
       ;; There are never more than three characters in a contraction, right?
       (return-from collation-key nil)))
    (let* ((code1 (char-code char1))
           (packed-key (lookup-collation-key
                        (pack-3-codepoints code1 (char-code char2) (char-code char3)))))
      (if packed-key
          (unpack-collation-key packed-key)
          (when (char= (code-char 0) char2 char3)
            (let* ((unified-ideograph-p (proplist-p char1 :unified-ideograph))
                   (tangut-p (or (<= #x17000 code1 #x187ff)
                                 (<= #x18d00 code1 #x18d7f)))
                   (tangut-components-p (or (<= #x18800 code1 #x18aff)
                                            (<= #x18d80 code1 #x18dff)))
                   (nushu-p (<= #x1b170 code1 #x1b2ff))
                   (khitan-small-p (<= #x18b00 code1 #x18cff))
                   (jurchen-p (<= #x18e00 code1 #x191df))
                   (seal-p (<= #x3d000 code1 #x3fc3f))
                   (siniform-p (or tangut-p tangut-components-p nushu-p
                                   khitan-small-p jurchen-p seal-p))
                   (boffset 0)
                   (base
                     (cond ((and unified-ideograph-p
                                 (or (<= #x4e00 code1 #x9fff) (<= #xf900 code1 #xfaff)))
                            #xfb40)
                           (unified-ideograph-p #xfb80)
                           (tangut-p (setq boffset #x17000) #xfb00)
                           (tangut-components-p (setq boffset #x18800) #xfb01)
                           (nushu-p (setq boffset #x1b170) #xfb02)
                           (khitan-small-p (setq boffset #x18b00) #xfb03)
                           (jurchen-p (setq boffset #x18e00) #xfb04)
                           (seal-p (setq boffset #x3d000) #xfb05)
                           (t #xfbc0)))
                   (a (+ base (if siniform-p 0 (ash code1 -15))))
                   (b (logior #x8000 (if siniform-p (- code1 boffset) (logand code1 #x7fff)))))
              (list (list a #x20 #x2) (list b 0 0)))))))))

(defun sort-key (string)
  (let* ((str (normalize-string string :nfd))
         (i 0) (len (length str)) max-match new-i
         sort-key
         after-variable)
    (loop while (< i len)
          do
          (loop for offset from 1 to 3
                for index = (+ i offset)
                while (<= index len)
                do
                (let ((key (collation-key str i index)))
                  (when key
                    (setf max-match key
                          new-i index))))
          (loop for index from new-i below len
                for char = (char str index)
                for combining-class = (combining-class char)
                until (eql combining-class 0)
                unless (and (>= (- index new-i) 1)
                            ;; Combiners are sorted, we only have to look back
                            ;; one step (see canonically-compose)
                            (>= (combining-class (char str (1- index)))
                                combining-class))
                do
                (rotatef (char str new-i) (char str index))
                (let ((key (collation-key str i (1+ new-i))))
                  (if key
                      (setf max-match key
                            new-i (1+ new-i))
                      (rotatef (char str new-i) (char str index)))))
          (loop for key in max-match do (push key sort-key))
          (setf i new-i))
    (macrolet ((push-non-zero (obj place)
                 `(when (/= ,obj 0)
                    (push ,obj ,place))))
      (let (primary secondary tertiary quatenary)
        (loop for (k1 k2 k3) in (nreverse sort-key)
              do
              (cond
                ((= k1 k2 k3 0))
                ((variable-p k1)
                 (setf after-variable t)
                 (push k1 quatenary))
                ((/= k1 0)
                 (setf after-variable nil)
                 (push k1 primary)
                 (push-non-zero k2 secondary)
                 (push-non-zero k3 tertiary)
                 ;; 1 is arbitrary but matches the UCA test files
                 (push (if (= k1 #x0200) 1 #xffff) quatenary))
                ((/= k3 0)
                 (unless after-variable
                   (push-non-zero k2 secondary)
                   (push k3 tertiary)
                   (push #xffff quatenary)))))
        (concatenate 'vector
                     (nreverse primary) #(0) (nreverse secondary) #(0)
                     (nreverse tertiary) #(0) (nreverse quatenary))))))

(defun vector< (vector1 vector2)
  (loop for i across vector1
        for j across vector2
        do
        (cond ((< i j) (return-from vector< t))
              ((> i j) (return-from vector< nil))))
  ;; If there's no differences, shortest vector wins
  (< (length vector1) (length vector2)))

;;; TODO: unify with VECTOR< if we can avoid paying costs for the generality
(defun uts10-string< (string1 string2)
  (flet ((uts10-code (char)
           (let ((code (char-code char)))
             ;; this is a little bit laconic in UTS#10, but here's
             ;; what I understand: U+FFFE (a non-character) is treated
             ;; as a "field separator" and as such should sort before
             ;; all characters.  There is no analogous treatment of
             ;; U+FFFF (another non-character) to make it sort after
             ;; all characters because it is only defined at the very
             ;; end of a string (as an upper bound) and therefore we
             ;; will never get to this tiebreaker to compare a U+FFFF
             ;; with a non-U+FFFF.  -- CSR, 2026-10-07
             (if (= code #xfffe) -1 code))))
    (loop for c1 across string1
          for c2 across string2
          for code1 = (uts10-code c1)
          for code2 = (uts10-code c2)
          do
          (cond ((< code1 code2) (return-from uts10-string< t))
                ((> code1 code2) (return-from uts10-string< nil))))
    (< (length string1) (length string2))))

(defun unicode= (string1 string2 &key (start1 0) end1 (start2 0) end2 (strict t))
  "Determines whether STRING1 and STRING2 are canonically equivalent according
to Unicode. The START and END arguments behave like the arguments to STRING=.
If :STRICT is NIL, UNICODE= tests compatibility equivalence instead."
  (let ((str1 (normalize-string (subseq string1 start1 end1) (if strict :nfd :nfkd)))
        (str2 (normalize-string (subseq string2 start2 end2) (if strict :nfd :nfkd))))
    (string= str1 str2)))

(defun unicode-equal (string1 string2 &key (start1 0) end1 (start2 0) end2 (strict t))
  "Determines whether STRING1 and STRING2 are canonically equivalent after
casefolding (that is, ignoring case differences) according to Unicode. The
START and END arguments behave like the arguments to STRING=. If :STRICT is
NIL, UNICODE= tests compatibility equivalence instead."
  (let ((str1 (normalize-string (subseq string1 start1 end1) (if strict :nfd :nfkd)))
        (str2 (normalize-string (subseq string2 start2 end2) (if strict :nfd :nfkd))))
    (string=
     (normalize-string (casefold str1) (if strict :nfd :nfkd))
     (normalize-string (casefold str2) (if strict :nfd :nfkd)))))

(defun unicode< (string1 string2 &key (start1 0) end1 (start2 0) end2)
  "Determines whether STRING1 sorts before STRING2 using the Unicode Collation
Algorithm. The function uses an untailored Default Unicode Collation Element Table
to produce the sort keys. The function uses the Shifted method for dealing
with variable-weight characters, as described in UTS #10"
  (let* ((s1 (subseq string1 start1 end1))
         (s2 (subseq string2 start2 end2))
         (k1 (sort-key s1)) (k2 (sort-key s2)))
    (if (equalp k1 k2)
        (uts10-string< (normalize-string s1 :nfd) (normalize-string s2 :nfd))
        (vector< k1 k2))))

(defun unicode<= (string1 string2 &key (start1 0) end1 (start2 0) end2)
  "Tests if STRING1 and STRING2 are either UNICODE< or UNICODE="
  (or
   (unicode= string1 string2 :start1 start1 :end1 end1
             :start2 start2 :end2 end2)
   (unicode< string1 string2 :start1 start1 :end1 end1
             :start2 start2 :end2 end2)))

(defun unicode> (string1 string2 &key (start1 0) end1 (start2 0) end2)
  "Tests if STRING2 is UNICODE< STRING1."
   (unicode< string2 string1 :start1 start2 :end1 end2
             :start2 start1 :end2 end1))

(defun unicode>= (string1 string2 &key (start1 0) end1 (start2 0) end2)
  "Tests if STRING1 and STRING2 are either UNICODE= or UNICODE>"
  (or
   (unicode= string1 string2 :start1 start1 :end1 end1
             :start2 start2 :end2 end2)
   (unicode> string1 string2 :start1 start1 :end1 end1
             :start2 start2 :end2 end2)))

;;;;

;;; This macro produces a lookup table that uses half the storage of a hash-table
;;; and achieves around double the performance on this test:
;;;
;;; * (time (loop for i below char-code-limit count (numeric-value (code-char i))))
;;;
;;; x86-64-based mac:
;;; Old
;;; ===
;;;    0.029 seconds of real time
;;;    0.029656 seconds of total run time (0.029644 user, 0.000012 system)
;;;    103.45% CPU
;;;    71,169,208 processor cycles
;;; New
;;; ===
;;;    0.012 seconds of real time
;;;    0.012075 seconds of total run time (0.012061 user, 0.000014 system)
;;;    100.00% CPU
;;;    29,034,292 processor cycles
;;;
;;; arm-based mac:
;;; Old
;;; ===
;;;    0.051 seconds of real time
;;;    0.050890 seconds of total run time (0.050709 user, 0.000181 system)
;;;    100.00% CPU
;;; New
;;; ===
;;;    0.033 seconds of real time
;;;    0.033195 seconds of total run time (0.033104 user, 0.000091 system)
;;;    100.00% CPU

(defun numeric-value (character)
  "Returns the numeric value of CHARACTER or NIL if there is no such value.
Numeric value is the most general of the Unicode numeric properties.
The only constraint on the numeric value is that it be a rational number."
  (or (find-in-perfect-hashmap character "numerics" t cdr)
      (digit-value character)))

;;; FIXME: why does #-sb-unicode want or need this?
;;; (Indeed the regression test for it is *disabled* so I reiterate - WHY?)
(defun bidi-mirroring-glyph (character)
  "Returns the mirror image of CHARACTER if it exists.
Otherwise, returns NIL."
  ;; This used to call MIRRORED-P before table lookup, but it's not faster to do so
  #+sb-unicode
  (find-in-perfect-hashmap character "bidi-mirrors"
                           character (lambda (x) (code-char (second x))))
  #-sb-unicode
  (macrolet ((direct-map (&aux (a (make-array char-code-limit :element-type 'character)))
               (dolist (pair (read-lisp-expr-file "bidi-mirrors") a)
                 (let ((key (car pair)))
                   (when (< key char-code-limit)
                     (setf (char a key) (code-char (second pair))))))))
    (let ((answer (char (direct-map) (char-code character))))
      (unless (char= answer (code-char 0)) answer))))

;;; Confusable detection

;;; hash-table:
;;;   * (time (loop for i below char-code-limit count (gethash (code-char i) **confusables**)))
;;;     0.020 seconds of real time
;;; perfect hash:
;;;   * (time (loop for i below char-code-limit count (lookup (code-char i))))
;;;     0.008 seconds of real time
(defun canonically-deconfuse (string)
  (declare (string string))
  ;; BUG: filtering by (CAR pair) is inadequate for #-sb-unicode when reading confusables,
  ;; and it always was. An error could be observed by calling canonically-deconfuse
  ;; on any key of this alist:
  ;; ((175 713) (240 8706 821) (162 99 824) (231 99 806) (199 67 806) (208 68 821)
  ;;   (248 111 824) (216 79 824) (37 186 47 8320) (165 89 821) (181 956) (246 1577))
  ;; which would call CODE-CHAR on illegal inputs. The list came from:
  ;; (remove-if (lambda (x) (or (> (car x) 255) (< (reduce #'max (cdr x)) 256)))
  ;;            (with-open-file (f "output/ucd/confusables.lisp-expr") (read f)))
  ;; Maybe we should filter CDR pair here, though it would leave extra keys in the map
  ;; which seems to cause no immediate harm.
  (flet ((unpack-3-codepoints (codepoints)
           (declare (type (signed-byte 63) codepoints))
           (cond ((< codepoints (ash 1 21))
                  (list (code-char codepoints)))
                 ((< codepoints (ash 1 (* 21 2)))
                  (list (code-char (ldb (byte 21 0) codepoints))
                        (code-char (ldb (byte 21 21) codepoints))))
                 (t
                  (list (code-char (ldb (byte 21 0) codepoints))
                        (code-char (ldb (byte 21 21) codepoints))
                        (code-char (ldb (byte 21 (* 21 2)) codepoints))))))
         (lookup (character)
           (find-in-perfect-hashmap
            character "confusables" t
            (lambda (pair &aux (x (cdr pair)))
              (case (length x)
                (1 (elt x 0))
                (2 (pack-3-codepoints (elt x 0) (elt x 1)))
                (3 (pack-3-codepoints (elt x 0) (elt x 1) (elt x 2)))
                (t (logically-readonlyize
                    (possibly-base-stringize (map 'string #'code-char x)))))))))
    (let (result)
      (loop for char across string
            for deconfused = (lookup char)
            do (cond ((not deconfused)
                      (push (string char) result))
                     ((integerp deconfused)
                      (push (unpack-3-codepoints deconfused) result))
                     (t
                      (push deconfused result))))
      (apply #'concatenate 'string (nreverse result)))))

;;; This function is weird! It reports that every string is confusable with itself
;;; even if it contains no confusable characters at all.
;;; e.g. (lookup-confusable #\W) => NIL but (confusable-p "W" "W") => T
(defun confusable-p (string1 string2 &key (start1 0) end1 (start2 0) end2)
  "Determines whether STRING1 and STRING2 could be visually confusable
according to the IDNA confusableSummary.txt table"
    (let* ((form #+sb-unicode :nfd #-sb-unicode :nfc)
           (str1 (normalize-string (subseq string1 start1 end1) form))
           (str2 (normalize-string (subseq string2 start2 end2) form))
           (skeleton1 (normalize-string (canonically-deconfuse str1) form))
           (skeleton2 (normalize-string (canonically-deconfuse str2) form)))
      (string= skeleton1 skeleton2)))

(clear-info :function :compiler-macro-function 'proplist-p)

;;; Given the surprisingly large number of places the integers #xD800 and #xDFFF
;;; are expressed as literals I would have thought by now someone would have abstracted
;;; it out into surrogate-p or similar.  Maybe I'm just blind and we do have it?
;;; Anyway this is the opposite of a hypothetical surrogate-p predicate.
;;; Note that scalars -include- the characters which are NONCHARACTER but not surrogates.
(defun scalar-p (c) (or (< c #xd800) (and (>= c #xe000) (<= c #x10ffff))))

;;; A branch-free table to decide how long a utf8-encoded codepoint is in octets
;;; given its first octet. Because the 32-bit codegen requires untagged words here,
;;; it amusingly produces better assembly code than 64-bit which excessively shifts.
(declaim (inline utf8-encoded-len-from-leading-byte))
(defun utf8-encoded-len-from-leading-byte (octet)
  (declare (type (unsigned-byte 8) octet)
           (optimize (safety 0)))
  (macrolet ((magic (&aux (result 0))
               (dotimes (i 16 result)
                 (let ((bits (1- (aref #(1 1 1 1 1 1 1 1 1 1 1 1 2 2 3 4) i))))
                   (setq result (logior result (ash bits (* i 2))))))))
    (let ((high4 (ash octet -4)))
      (1+ (logand (ash (magic) (- (ash high4 1))) #b11)))))

;;; To decode a 0-terminated UTF8 array of unknown length returning a Lisp string
;;; with maximal speed, preferring a result type of BASE-STRING when possible,
;;; and requiring there to be no decoding errors, this is the the way to do it.
;;; When processing data from external sources it wouldn't be the worst thing to use
;;; OCTETS-TO-STRING for its error checking, but when dealing with C APIs within
;;; your system, checking for decoding errors at each function call can
;;; cause a lot of unnecessary CPU cycles to be burnt.
;;; I didn't see an efficient technique to construct anything exactly equivalent
;;; to this function using other pre-existing functions.
(labels
    ((copy-to-char-string (sap length-in-octets nchars)
       (declare (sb-sys:system-area-pointer sap) (index length-in-octets nchars))
       ;; It is generally quicker to call a foreign function to decode utf8,
       ;; with the possible exception of strings shorter than a few characters.
       (let* ((string (make-array nchars :element-type 'character))
              (result
               (sb-sys:with-pinned-objects (string)
                 (sb-alien:alien-funcall
                  (sb-alien:extern-alien "utf8_into_simple_character_string"
                   (function sb-alien:unsigned
                             sb-sys:system-area-pointer sb-alien:unsigned
                             sb-alien:system-area-pointer))
                  sap length-in-octets (sb-sys:vector-sap string)))))
         (sb-int:aver (= result nchars))
         string))
     (copy-to-base-string (sap nchars)
       (if (= nchars 0)
           #.(coerce "" 'simple-base-string)
           (let ((string (make-array nchars :element-type 'base-char)))
             (sb-sys:with-pinned-objects (string)
               (sb-impl::memcpy (sb-sys:vector-sap string) sap nchars))
             string)))
     (any-extended-char-p (sap limit)
       ;; TODO: instead of looping over bytes, this should read exactly one word
       ;; and mask off the irrelevant bytes. Then compare to the mask of high bits.
       ;; To be pedantic there is the question of whether it is legal to read
       ;; the entire word preceding SAP and entire word following LIMIT.
       ;; The way to do it strictly observing the specified bounds is to purposely
       ;; do an unaligned read so that you gather a word of octets not to exceed
       ;; the stated bounds, as long as the CPU has no unaligned penalty. e.g.
       ;;  b | b | b | b | b | b | b | b | b | b
       ;;        |
       ;;        ^ aligned word boundary
       ;;    ^ specified start byte
       ;; An unaligned load which gathers up a word at the specified start is ok
       ;; provided that the specified end accomodates the entire word.
       ;; Looping takes less brain power to get right, so let's just do that.
       (declare (sb-sys:system-area-pointer sap limit))
       (loop
        (when (sb-sys:sap>= sap limit) (return nil))
        (when (logtest (sb-sys:sap-ref-8 sap 0) #x80) (return t))
        (setf sap (sb-sys:sap+ sap 1))))
     (any-extended-char-p/word (sap limit)
       (declare (sb-sys:system-area-pointer sap limit))
       (loop
        (when (sb-sys:sap>= sap limit) (return nil))
        (when (logtest (sb-sys:sap-ref-word sap 0)
                       #+64-bit #x8080808080808080 #-64-bit #x80808080)
          (return t))
        (setf sap (sb-sys:sap+ sap sb-vm:n-word-bytes))))
     (scan-between (sap limit &aux (length-in-chars 0) (start sap))
       (declare (sb-sys:system-area-pointer sap limit) (index length-in-chars))
       ;; Decode octets starting at SAP up to LIMIT. If an encoding sequence does not end
       ;; exactly at LIMIT, this is an error on the part of the caller. The returned string
       ;; will not contain the character involved in the overrun in that case.
       ;; But first, do a quick pass to test for presence of any non-BASE-CHAR.
       (flet ((sap-align-down (x)
                (sb-sys:int-sap (logandc2 (sb-sys:sap-int x) (1- sb-vm:n-word-bytes)))))
         (declare (inline sap-align-down))
         ;; When trying to use SB-INT:ALIGN-UP here, the compiler doesn't know that
         ;; the expression (+ value mask) should be treated modularly, and so it inserts
         ;; possible bignum arithmetic. Performing SAP+ avoids that.
         (let ((aligned-start (sap-align-down (sb-sys:sap+ sap (1- sb-vm:n-word-bytes))))
               (aligned-end (sap-align-down limit)))
           (unless (or (any-extended-char-p/word aligned-start aligned-end)
                       (any-extended-char-p sap aligned-start)
                       (any-extended-char-p aligned-end limit))
             (return-from scan-between
               (copy-to-base-string sap (sb-sys:sap- limit sap))))))
       (loop
        (let* ((n (utf8-encoded-len-from-leading-byte (sb-sys:sap-ref-8 sap 0)))
               (next (sb-sys:sap+ sap n)))
          (when (sb-sys:sap>= next limit)
            (when (sb-sys:sap= next limit) (incf length-in-chars) (setq sap next))
            (return))
          (incf length-in-chars)
          (setq sap next)))
       (copy-to-char-string start (sb-sys:sap- sap start) length-in-chars)))

  (defun utf8-decode-from-sap (sap &optional (count nil count-supplied)
                               &aux (length-in-chars 0) (start sap))
    (declare (sb-sys:system-area-pointer sap) (index length-in-chars))
    (if count-supplied
        ;; The counted mode of operation allows embedded #\nul
        (if (zerop (the index count))
            #.(coerce "" 'simple-base-string)
            (scan-between sap (sb-sys:sap+ sap count)))
        ;; The uncounted mode of operation decodes until reaching a #\nul
        (loop
         (let ((octet (sb-sys:sap-ref-8 sap 0)))
           (when (= octet 0)
             (let ((bytes (sb-sys:sap- sap start)))
               (return (if (> bytes length-in-chars)
                           (copy-to-char-string start bytes length-in-chars)
                           (copy-to-base-string start length-in-chars)))))
           (setq sap (sb-sys:sap+ sap (utf8-encoded-len-from-leading-byte octet)))
           (incf length-in-chars)))))

  (defun utf8-decode-from-octets (ub8-vector)
    ;; possibly use with-array-data here to allow non-simple array?
    (declare ((simple-array (unsigned-byte 8) 1) ub8-vector))
    (sb-sys:with-pinned-objects (ub8-vector)
      (let ((sap (sb-sys:vector-sap ub8-vector)))
        (scan-between sap (sb-sys:sap+ sap (length ub8-vector)))))))

;; Compare UTF8-ENCODED-LEN-FROM-LEADING-BYTE to SB-IMPL::BYTES-FOR-CHAR/UTF-8/LF
;; the former one getting shaken out of the resulting core file.
#+sb-unicode
(let ((s (make-string 1))
      (replacement #.(coerce '(0) '(simple-array (unsigned-byte 8) (*)))))
  (dotimes (c char-code-limit)
    ;; An octet array of just 1 null looks to utf8-decode-from-sap like the empty string,
    ;; as it should. It would need to be a counted octet string to decode as codepoint 0.
    (when (and (scalar-p c) (> c 0))
      (setf (char s 0) (code-char c))
      (let* ((result (sb-impl::string->utf8 s 0 1 0 replacement))
             (firstbyte (aref result 0))
             (octet-len-expected (sb-impl::bytes-for-char/utf-8/lf (code-char c)))
             (octet-len (utf8-encoded-len-from-leading-byte firstbyte)))
        (when (or (/= octet-len octet-len-expected) (/= octet-len (length result)))
          (error "~S is messed up at ~x" 'utf8-encoded-len-from-leading-byte c))
        (let ((terminated-result (sb-impl::string->utf8 s 0 1 1 replacement)))
          (aver (= (length terminated-result) (1+ octet-len)))
          (let ((decoded (sb-sys:with-pinned-objects (terminated-result)
                           (utf8-decode-from-sap (sb-sys:vector-sap terminated-result)))))
            (aver (string= decoded s))
            (when (< c 128) (aver (sb-kernel:simple-base-string-p decoded)))))))))

#|
;;; For offline use.
;;; This could insert a call to MIX if it found nothing that worked.
(defun find-good-32-bit-hash-mixdown ()
  (flet ((validp (input)
           (let ((xset (alloc-xset)))
             (dolist (elt input t)
               (when (xset-member-p elt xset)
                 (return-from validp nil))
               (add-to-xset elt xset)))))
    (let ((keys
           (map 'list #'car
                (with-open-file (f "output/ucd/collation.lisp-expr")
                  (let ((*read-base* 16)) (read f))))))
      (print (length keys))
      (loop for right-shift from 1 to 30
            do
            (let ((32-bit-keys
                   (mapcar (lambda (x)
                             (ldb (byte 32 0)
                                  (logxor (ash x (- right-shift)) x)))
                           keys)))
              (when (validp 32-bit-keys)
                (format t "~&Valid: shr ~d, extract @ ~d~%"
                        right-shift 0)))))))
|#
