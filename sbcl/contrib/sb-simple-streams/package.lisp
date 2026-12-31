;;; This code is in the public domain.

;;; The cmucl implementation of simple-streams was done by Paul Foley,
;;; who placed the code in the public domain.  Sbcl port by Rudi
;;; Schlatte.


(defpackage sb-simple-streams
  (:use #:common-lisp)
  (:import-from #:sb-kernel #:ansi-stream #:charpos #:line-length)
  (:import-from #:sb-gray #:fundamental-stream)
  (:import-from #:sb-impl
                #:in-stream-from-designator #:out-stream-from-designator)
  ;; FIXME: Using deffoo! or equivalent might be nicer.
  (:implement #:common-lisp #:sb-impl)
  (:export ;; Stream classes
   #:stream
   #:simple-stream
   #:probe-simple-stream
   #:single-channel-simple-stream
   #:direct-simple-stream
   #:buffer-input-simple-stream
   #:buffer-output-simple-stream
   #:null-simple-stream
   #:file-simple-stream
   #:mapped-file-simple-stream
   #:dual-channel-simple-stream
   #:terminal-simple-stream
   #:socket-simple-stream
   #:socket-base-simple-stream
   #:hiper-socket-simple-stream
   #:string-simple-stream
   #:composing-stream
   #:string-input-simple-stream
   #:string-output-simple-stream
   #:fill-pointer-output-simple-stream
   #:limited-string-output-simple-stream
   #:xp-simple-stream
   #:annotation-output-simple-stream
   ;; Streams
   #:*standard-input* #:*standard-output* #:*error-output*
   #:*query-io* #:*debug-io* #:*trace-output* #:*terminal-io*
   ;; Slot accessors
   #:stream-input-handle #:stream-output-handle
   #:stream-plist
   ;; Device-level functions
   #:device-open #:device-close #:device-buffer-length
   #:device-file-position #:device-file-length #:device-read
   #:device-clear-input #:device-write #:device-clear-output
   #:device-extend #:device-finish-record
   ;; Implementation functions/macros
   #:with-stream-class #:sm #:funcall-stm-handler
   #:funcall-stm-handler-2 #:add-stream-instance-flags
   #:remove-stream-instance-flags
   ;; User-level functions (mostly reexported from COMMON-LISP)
   #:parse-filespec #:define-filespec #:default-open-class #:open
   #:close #:read-byte #:read-char #:read-char-no-hang #:unread-char
   #:peek-char #:listen #:read-line #:read-sequence #:clear-input
   #:write-byte #:write-char #:write-string #:write-sequence #:terpri
   #:fresh-line #:finish-output #:force-output #:clear-output
   #:file-position #:file-length #:line-length #:charpos
   #:stream-element-type #:stream-external-format #:streamp
   #:open-stream-p #:input-stream-p #:output-stream-p
   #:interactive-stream-p #:read-vector #:write-vector #:read-octets
   #:write-octets #:def-stream-class #:wait-for-input-available
   ;; higher level things (reexported from COMMON-LISP)
   #:with-open-file #:with-open-stream #:format #:pprint #:prin1
   #:prin1-to-string #:princ #:princ-to-string #:print #:read
   #:read-delimited-list #:read-from-string #:write #:write-line
   #:write-to-string #:read-preserving-whitespace))
(eval-when (:compile-toplevel :load-toplevel :execute)
  (setf (sb-int:system-package-p (find-package "sb-simple-streams")) t))

#||
(in-package "SB-EXT")
(defgeneric stream-file-position (stream &optional position))
(defgeneric stream-file-length (stream))
(export '(stream-file-position stream-file-length))
||#
