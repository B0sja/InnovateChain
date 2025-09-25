;; InnovateChain - R&D innovation tracking and patent reward platform
(define-data-var research-director principal tx-sender)
(define-data-var total-innovation-credits uint u0)
(define-data-var patent-bonus uint u60) ;; patent bonus per innovation milestone
(define-data-var last-patent-review uint u0)

(define-map innovation-progress principal uint)
(define-map research-domains principal (string-utf8 64))
(define-map certified-domains (string-utf8 64) bool)

;; Error codes
(define-constant err-unauthorized-director (err u6100))
(define-constant err-director-already-appointed (err u6101))
(define-constant err-invalid-innovation-credits (err u6102))
(define-constant err-no-patent-rewards (err u6103))
(define-constant err-no-innovation-progress (err u6104))
(define-constant err-invalid-research-domain (err u6105))
(define-constant err-domain-not-certified (err u6106))

;; Verify director authorization
(define-private (is-research-director (caller principal))
  (begin
    (asserts! (is-eq caller (var-get research-director)) err-unauthorized-director)
    (ok true)))

;; Initialize innovation tracking program
(define-public (establish-innovation-program (director principal))
  (begin
    (asserts! (is-none (map-get? innovation-progress director)) err-director-already-appointed)
    (var-set research-director director)
    (ok "InnovateChain R&D innovation program established")))

;; Certify research domain for tracking
(define-public (certify-research-domain (domain (string-utf8 64)))
  (begin
    (try! (is-research-director tx-sender))
    (asserts! (> (len domain) u0) err-invalid-research-domain)
    (map-set certified-domains domain true)
    (ok "Research domain certified for innovation tracking")))

;; Record innovation progress
(define-public (record-innovation-progress (innovation-credits uint) (research-domain (string-utf8 64)))
  (begin
    (asserts! (> innovation-credits u0) err-invalid-innovation-credits)
    (asserts! (default-to false (map-get? certified-domains research-domain)) err-domain-not-certified)
    
    (let ((current-progress (default-to u0 (map-get? innovation-progress tx-sender))))
      (map-set innovation-progress tx-sender (+ current-progress innovation-credits))
      (map-set research-domains tx-sender research-domain)
      (var-set total-innovation-credits (+ (var-get total-innovation-credits) innovation-credits))
      (ok (+ current-progress innovation-credits)))))

;; Review patent rewards
(define-public (review-patent-rewards)
  (begin
    (try! (is-research-director tx-sender))
    (let ((current-review (+ (var-get last-patent-review) u1))
          (total-credits (var-get total-innovation-credits)))
      (asserts! (> total-credits (var-get last-patent-review)) err-no-patent-rewards)
      
      (let ((patent-reward-pool (* (var-get patent-bonus) total-credits)))
        (var-set last-patent-review current-review)
        (ok patent-reward-pool)))))

;; Complete innovation certification and claim rewards
(define-public (complete-innovation-certification)
  (begin
    (let ((progress-credits (default-to u0 (map-get? innovation-progress tx-sender))))
      (asserts! (> progress-credits u0) err-no-innovation-progress)
      
      (let ((total-credits (var-get total-innovation-credits))
            (base-patent-rewards (* (var-get patent-bonus) progress-credits))
            (progress-ratio (/ (* progress-credits u100000) total-credits)))
        
        (let ((final-patent-rewards (/ (* progress-ratio base-patent-rewards) u100000)))
          (map-delete innovation-progress tx-sender)
          (map-delete research-domains tx-sender)
          (var-set total-innovation-credits (- (var-get total-innovation-credits) progress-credits))
          (ok (+ progress-credits final-patent-rewards)))))))

;; Read-only functions
(define-read-only (get-innovation-progress (researcher principal))
  (default-to u0 (map-get? innovation-progress researcher)))

(define-read-only (get-research-domain (researcher principal))
  (map-get? research-domains researcher))

(define-read-only (get-total-innovation-credits)
  (var-get total-innovation-credits))

(define-read-only (is-domain-certified (domain (string-utf8 64)))
  (default-to false (map-get? certified-domains domain)))
