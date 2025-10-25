;; Lease Execution Manager
(define-constant contract-owner tx-sender)
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-data-var lease-nonce uint u0)
(define-constant status-active u1)

(define-map leases { lease-id: uint }
    { landlord: principal, tenant: principal, property-id: (string-ascii 100),
      monthly-rent: uint, deposit: uint, start-date: uint, end-date: uint, status: uint })

(define-map rent-payments { lease-id: uint, payment-period: uint }
    { amount: uint, paid-at: uint })

(define-public (create-lease (tenant principal) (property-id (string-ascii 100)) 
    (monthly-rent uint) (deposit uint) (duration uint))
    (let ((lease-id (var-get lease-nonce)))
        (map-set leases { lease-id: lease-id }
            { landlord: tx-sender, tenant: tenant, property-id: property-id,
              monthly-rent: monthly-rent, deposit: deposit, start-date: block-height,
              end-date: (+ block-height duration), status: status-active })
        (var-set lease-nonce (+ lease-id u1))
        (ok lease-id)))

(define-public (pay-rent (lease-id uint) (period uint))
    (let ((lease (unwrap! (map-get? leases { lease-id: lease-id }) err-not-found)))
        (asserts! (is-eq tx-sender (get tenant lease)) err-unauthorized)
        (try! (stx-transfer? (get monthly-rent lease) tx-sender (get landlord lease)))
        (ok (map-set rent-payments { lease-id: lease-id, payment-period: period }
            { amount: (get monthly-rent lease), paid-at: block-height }))))

(define-read-only (get-lease (lease-id uint))
    (map-get? leases { lease-id: lease-id }))

(define-read-only (get-payment (lease-id uint) (period uint))
    (map-get? rent-payments { lease-id: lease-id, payment-period: period }))
