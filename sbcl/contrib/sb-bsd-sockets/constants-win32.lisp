;;; -*- Lisp -*-

;;; This isn't really lisp, but it's definitely a source file.  we
;;; name it thus to avoid having to mess with the clc lpn translations

;;; first, the headers necessary to find definitions of everything
("winsock2.h" "errno.h")

;;; then the stuff we're looking for
((:function ioctl ("ioctlsocket" int
                   (socket int)
                   (cmd int)
                   (argp (unsigned 32) :in-out)))

 (:function wsa-socket ("WSASocketA" int
                        (af int)
                        (type int)
                        (protocol int)
                        (lpprotocolinfo (* t))
                        (g int)
                        (flags int)))

 (:structure wsa-data ("struct WSAData"
                       (integer version "u_int16_t" "wVersion")
                       (integer high-version "u_int16_t" "wHighVersion")
                       (c-string description "char" "szDescription")
                       (c-string system-status "char" "szSystemStatus")
                       (integer max-sockets "unsigned short" "iMaxSockets")
                       (integer max-udp-dg "unsigned short" "iMaxUdpDg")
                       (c-string-pointer vendor-info "char *" "lpVendorInfo")))

 (:function wsa-startup ("WSAStartup" int
                        (wversionrequested (unsigned 16))
                        (lpwsadata wsa-data :out)))

 (:function wsa-get-last-error ("WSAGetLastError" int))

 (:integer fionbio "FIONBIO")

 (:integer shut_rd "SD_RECEIVE")
 (:integer shut_wr "SD_SEND")
 (:integer shut_rdwr "SD_BOTH")

 (:integer eaddrinuse "WSAEADDRINUSE")
 (:integer eagain "WSAEWOULDBLOCK")
 (:integer ebadf "WSAEBADF")
 (:integer econnrefused "WSAECONNREFUSED")
 (:integer etimedout "WSAETIMEDOUT")
 (:integer eintr "WSAEINTR")
 (:integer einval "WSAEINVAL")
 (:integer enobufs "WSAENOBUFS")
 (:integer enomem "WSAENOBUFS")
 (:integer eopnotsupp "WSAEOPNOTSUPP")
 (:integer eperm "WSAENETDOWN")
 (:integer eprotonosupport "WSAEPROTONOSUPPORT")
 (:integer esocktnosupport "WSAESOCKTNOSUPPORT")
 (:integer enetunreach "WSAENETUNREACH")
 (:integer enotconn "WSAENOTCONN")
 (:integer eafnosupport "WSAEAFNOSUPPORT")
 (:integer einprogress "WSAEINPROGRESS"))
