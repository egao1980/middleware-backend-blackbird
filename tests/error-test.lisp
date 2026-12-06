;;;; Errors in promise responses: MAP-RESPONSE-ERRORS on BLACKBIRD:PROMISE and
;;;; ERROR-HANDLER (blackbird.lisp, middleware-protocol 0.4.0 M2).

(in-package #:middleware-backend-blackbird/tests)

(defun %promise-handler (promise &rest initargs)
  (apply #'make-handler '(error-handler function-handler)
         :function (constantly promise)
         initargs))

(deftest rejected-promise-is-mapped
  (multiple-value-bind (promise resolve reject) (pending-promise)
    (declare (ignore resolve))
    (let* ((condition (make-condition 'test-error :tag :rejected))
           (seen nil)
           (handler (%promise-handler promise
                                      :error-function (lambda (request c)
                                                        (setf seen (list request c))
                                                        '(500 () ("failed")))))
           (response (handle handler :req)))
      (ok (typep response 'bb:promise))
      (ok (eq :pending (settle response)))
      (funcall reject condition)
      (ok (equal '(:resolved (500 () ("failed"))) (multiple-value-list (settle response))))
      (ok (equal (list :req condition) seen)))))

(deftest-parametrize rejected-promise-not-handled
    ((other-type-p) :ids ("no-error-function" "other-type")
     (nil)
     (t))
  (let* ((condition (make-condition 'test-error))
         (handler (if other-type-p
                      (%promise-handler (%rejected-promise condition)
                                        :error-type 'other-test-error
                                        :error-function (constantly :mapped))
                      (%promise-handler (%rejected-promise condition))))
         (response (handle handler :r)))
    (ok (equal (list :rejected condition) (multiple-value-list (settle response)))
        "rejected with the same condition")))

(deftest error-in-a-callback-is-mapped
  ;; An inner layer's FINISH-RESPONSE fails on the resolved value: the promise
  ;; is rejected, and the ERROR-HANDLER outside maps it.
  (let ((handler (make-handler '(error-handler m-fail-finish function-handler)
                               :function (constantly (resolved-promise '(200 () ())))
                               :error-function (lambda (request c)
                                                 (declare (ignore request))
                                                 (list :mapped (test-error-tag c))))))
    (ok (equal '(:resolved (:mapped :in-finish)) (multiple-value-list (settle (handle handler :r)))))))

(deftest promise-replacement-is-followed
  (let ((handler (%promise-handler (%rejected-promise (make-condition 'test-error))
                                   :error-function (constantly (resolved-promise :later)))))
    (ok (equal '(:resolved :later) (multiple-value-list (settle (handle handler :r)))))))

(deftest error-in-handle-error-rejects
  (let* ((second (make-condition 'other-test-error))
         (calls 0)
         (handler (%promise-handler (%rejected-promise (make-condition 'test-error))
                                    :error-function (lambda (request c)
                                                      (declare (ignore request c))
                                                      (incf calls)
                                                      (error second)))))
    (ok (equal (list :rejected second) (multiple-value-list (settle (handle handler :r)))))
    (ok (= 1 calls))))

(deftest promise-of-streaming-error-before-head-is-mapped
  (let* ((handler (%promise-handler (resolved-promise (lambda (responder)
                                                        (declare (ignore responder))
                                                        (error 'test-error :tag :stream)))
                                    :error-function (lambda (request c)
                                                      (declare (ignore request))
                                                      (list 500 '() (list (test-error-tag c))))))
         (response (handle handler :r)))
    (multiple-value-bind (state stream) (settle response)
      (ok (eq :resolved state))
      (ok (functionp stream))
      (ok (equal '(500 () (:stream)) (run-streaming stream))))))
