("sys/socket.h" "errno.h" "fcntl.h")

((:integer af-local
           #+(or sunos solaris) "AF_UNIX"
           #-(or sunos solaris) "AF_LOCAL"
           "Local to host (pipes and file-domain).")

 (:integer ifnamsiz "IFNAMSIZ")

;; socket shutdown flags
 (:integer shut_rd "SHUT_RD")
 (:integer shut_wr "SHUT_WR")
 (:integer shut_rdwr "SHUT_RDWR")

 (:integer o-nonblock "O_NONBLOCK")
 (:integer f-getfl "F_GETFL")
 (:integer f-setfl "F_SETFL")

 (:integer msg-trunc "MSG_TRUNC")
 (:integer msg-waitall "MSG_WAITALL")
 (:integer msg-eor "MSG_EOR")
 (:integer msg-dontwait "MSG_DONTWAIT")
 #+linux (:integer msg-nosignal "MSG_NOSIGNAL")
 #+linux (:integer msg-confirm "MSG_CONFIRM")
 #+linux (:integer msg-more "MSG_MORE")

 (:integer eaddrinuse "EADDRINUSE")
 (:integer eagain "EAGAIN")
 (:integer ebadf "EBADF")
 (:integer econnrefused "ECONNREFUSED")
 (:integer etimedout "ETIMEDOUT")
 (:integer eintr "EINTR")
 (:integer einval "EINVAL")
 (:integer enobufs "ENOBUFS")
 (:integer enomem "ENOMEM")
 (:integer eopnotsupp "EOPNOTSUPP")
 (:integer eperm "EPERM")
 (:integer eprotonosupport "EPROTONOSUPPORT")
 (:integer erange "ERANGE")
 #-haiku (:integer esocktnosupport "ESOCKTNOSUPPORT")
 (:integer enetunreach "ENETUNREACH")
 (:integer enotconn "ENOTCONN")
 (:integer eafnosupport "EAFNOSUPPORT")
 (:integer einprogress "EINPROGRESS"))
