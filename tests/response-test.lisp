;;;; MAP-RESPONSE on blackbird promises (blackbird.lisp, D7). The Clack adapter
;;;; is loaded for the promise of a streaming response.

(in-package #:middleware-backend-blackbird/tests)

(defun %add-x (response)
  "The transformation under test: adds :X \"y\" to a Clack-style list."
  (destructuring-bind (status headers &rest rest) response
    (list* status (append headers (list :x "y")) rest)))

(defun %shape (id)
  "A response of shape ID whose immediate form is (200 (:a \"1\") …)."
  (ecase id
    (:promise (resolved-promise (list 200 (list :a "1") (list "body"))))
    (:promise-of-streaming (resolved-promise
                            (streaming-app-response (list 200 (list :a "1")) "b1" "b2")))))

(defun %realize (response)
  "→ (values head chunks): RESPONSE as a server would end up sending it."
  (typecase response
    (bb:promise (multiple-value-bind (state value) (settle response)
                  (assert (eq state :resolved))
                  (%realize value)))
    (function (multiple-value-bind (head chunks) (run-streaming response)
                (values head chunks)))
    (t (values response nil))))

(deftest-parametrize map-response-shapes
    ((shape expected-head expected-chunks)
     :ids ("promise" "promise-of-streaming")
     (:promise '(200 (:a "1" :x "y") ("body")) '())
     (:promise-of-streaming '(200 (:a "1" :x "y")) '("b1" "b2")))
  (multiple-value-bind (head chunks) (%realize (map-response (%shape shape) #'%add-x))
    (ok (equal expected-head head))
    (ok (equal expected-chunks chunks))))

(deftest map-response-promise-waits-for-resolution
  (multiple-value-bind (promise resolve) (pending-promise)
    (let* ((calls 0)
           (original (list 200 '() '("x")))
           (mapped (map-response promise (lambda (r) (incf calls) (list :mapped r)))))
      (ok (typep mapped 'bb:promise))
      (ok (not (eq promise mapped)) "a new promise")
      (ok (eq :pending (settle mapped)))
      (ok (= 0 calls))
      (funcall resolve original)
      (ok (= 1 calls))
      (multiple-value-bind (state value) (settle mapped)
        (ok (eq :resolved state))
        (ok (equal (list :mapped original) value)))
      (multiple-value-bind (state value) (settle promise)
        (ok (eq :resolved state))
        (ok (eq original value) "the original promise is unchanged")))))

(deftest map-response-rejected-promise
  (multiple-value-bind (promise resolve reject) (pending-promise)
    (declare (ignore resolve))
    (let* ((calls 0)
           (condition (make-condition 'test-error :tag :rejected))
           (mapped (map-response promise (lambda (r) (incf calls) r))))
      (funcall reject condition)
      (multiple-value-bind (state value) (settle mapped)
        (ok (eq :rejected state))
        (ok (eq condition value) "the same condition"))
      (ok (= 0 calls)))))

(deftest map-response-promise-function-error-rejects
  (let ((mapped (map-response (resolved-promise :v)
                              (lambda (r) (error 'test-error :tag r)))))
    (multiple-value-bind (state value) (settle mapped)
      (ok (eq :rejected state))
      (ok (typep value 'test-error))
      (ok (eq :v (test-error-tag value))))))

