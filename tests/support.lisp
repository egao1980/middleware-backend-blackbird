;;;; Test support: a fake Clack responder, promise helpers, the M-CONTEXT layer
;;;; and a test condition (from middleware-protocol 0.2.0 tests/support.lisp and
;;;; tests/request-test.lisp).

(in-package #:middleware-backend-blackbird/tests)

;;; A fake Clack server side

(defun run-streaming (response)
  "Call the Clack streaming RESPONSE like a server would.
→ (values head chunks closed writer): the list given to the responder, the body
chunks written through the writer, whether the writer was closed, and the writer
the responder returned (NIL when the head carried a body)."
  (let ((head nil) (chunks '()) (closed nil) (writer nil))
    (funcall response
             (lambda (list)
               (setf head list)
               (if (cddr list)
                   nil
                   (setf writer
                         (lambda (data &key start end close)
                           (declare (ignore start end))
                           (push data chunks)
                           (when close (setf closed t))
                           nil)))))
    (values head (reverse chunks) closed writer)))

(defun streaming-app-response (head &rest chunks)
  "A Clack streaming response that sends HEAD (status headers) then CHUNKS."
  (lambda (responder)
    (let ((writer (funcall responder head)))
      (loop for (chunk . more) on chunks
            do (funcall writer chunk :close (null more))))))

;;; Promises (blackbird runs callbacks when a promise settles, in that thread)

(defun pending-promise ()
  "→ (values promise resolve reject): an unsettled promise and its two functions."
  (let (resolve reject)
    (let ((promise (bb:with-promise (res rej :resolve-fn resolve-fn :reject-fn reject-fn)
                     (setf resolve resolve-fn
                           reject reject-fn))))
      (values promise resolve reject))))

(defun settle (promise)
  "→ (values state value): :PENDING NIL, :RESOLVED and the first value, or
:REJECTED and the condition."
  (let ((state :pending) (value nil))
    (bb:catcher (bb:attach promise
                           (lambda (&rest values)
                             (setf state :resolved
                                   value (first values))))
                (condition (c)
                  (setf state :rejected
                        value c)))
    (values state value)))

(defun resolved-promise (value)
  (multiple-value-bind (promise resolve) (pending-promise)
    (funcall resolve value)
    promise))

;;; Visibility: M-CONTEXT sets :FROM-OUTER before the primary and records what
;;; the inner layers left in :FROM-INNER when the response is finished.
(defvar *observed* nil)

(defclass m-context (handler) ())

(defmethod prepare-request ((handler m-context) (request request))
  (setf (request-property request :from-outer) :outer-value)
  (call-next-method))

(defmethod finish-response ((handler m-context) (request request) response)
  (push (request-property request :from-inner :absent) *observed*)
  (call-next-method))

;;; Conditions used by the tests

(define-condition test-error (error)
  ((tag :initarg :tag :initform nil :reader test-error-tag)))

(define-condition other-test-error (error) ())

(defun %rejected-promise (condition)
  (multiple-value-bind (promise resolve reject) (pending-promise)
    (declare (ignore resolve))
    (funcall reject condition)
    promise))

;;; A layer whose FINISH-RESPONSE fails, for errors raised in a promise callback.
(defclass m-fail-finish (handler) ())

(defmethod finish-response ((handler m-fail-finish) request response)
  (declare (ignore request response))
  (error 'test-error :tag :in-finish))
