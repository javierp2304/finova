      *================================================================
      * LOANMST  - Loan Master Maintenance
      *            Add / Update / Inquiry  -  LOANPF
      *================================================================
     H
      *
     FLOANPF    UF A E           K DISK
     FCUSTPF    IF   E           K DISK
      *
      *-- Program parameters
     C     *ENTRY        PLIST
     C                   PARM                    LOANID           10 0
     C                   PARM                    ACTION            1
      *
      *-- Work variables
     D CALCDT          S             10A
     D ACCRUED         S             15P 2
     D TODAY           S               D   DATFMT(*ISO)
     D WKDAYS          S              5P 0
     D WKCUST          S              7P 0
      *
      *-- Main dispatch
     C                   SELECT
     C                   WHEN      ACTION = 'A'
     C                   EXSR      SR_ADD
     C                   WHEN      ACTION = 'U'
     C                   EXSR      SR_UPD
     C                   WHEN      ACTION = 'I'
     C                   EXSR      SR_INQ
     C                   OTHER
     C                   EVAL      *IN90 = *ON
     C                   ENDSL
      *
     C                   EVAL      *INLR = *ON
     C                   RETURN
      *----------------------------------------------------------------
     C     SR_INQ        BEGSR
     C                   EVAL      *IN01 = *OFF
     C     LOANID        CHAIN     LOANREC                            01
     C                   IF        *IN01
      * Loan record not found
     C                   EVAL      *IN90 = *ON
     C                   ENDIF
     C                   ENDSR
      *----------------------------------------------------------------
     C     SR_ADD        BEGSR
      *-- Validate customer exists
     C                   EVAL      *IN90 = *OFF
     C                   MOVE      CUSTID        WKCUST
     C     WKCUST        CHAIN     CUSTREC                            90
     C                   IF        *IN90
      * Customer not found - cannot add loan
     C                   RETURN
     C                   ENDIF
      *
      * Check for duplicate loan
     C     LOANID        CHAIN     LOANREC                            01
     C                   IF        NOT *IN01
     C                   EVAL      *IN90 = *ON
     C                   RETURN
     C                   ENDIF
      *
      *-- Initialize loan fields
     C                   EVAL      STATUS = 'A'
     C                   EVAL      BALANC = PRINAM
     C                   EVAL      FEEDUE = 0
     C                   EVAL      INTDUE = 0
     C                   EVAL      ORIGDT = %DATE()
     C                   EVAL      ACCRDT = %DATE()
      *
      /free
       // Build ISO calculation date for INTCALC call
       TODAY    = %DATE();
       CALCDT   = %CHAR(Today:*ISO);
      /end-free
      *
     C                   WRITE     LOANREC
      *
      *-- Call interest calculation for initial accrual check
     C                   CALL      'INTCALC'
     C                   PARM                    LOANID
     C                   PARM                    CALCDT
     C                   PARM                    ACCRUED
      *
     C                   IF        ACCRUED > 0
     C                   EVAL      INTDUE = ACCRUED
     C                   EVAL      ACCRDT = %DATE()
     C                   UPDATE    LOANREC
     C                   ENDIF
      *
     C                   ENDSR
      *----------------------------------------------------------------
     C     SR_UPD        BEGSR
     C                   EVAL      *IN01 = *OFF
     C     LOANID        CHAIN     LOANREC                            01
     C                   IF        *IN01
     C                   EVAL      *IN90 = *ON
     C                   RETURN
     C                   ENDIF
      *
      /free
       Today  = %DATE();
       CALCDT = %CHAR(Today:*ISO);
      /end-free
      *
      *-- Recalculate accrued interest before updating balance
     C                   CALL      'INTCALC'
     C                   PARM                    LOANID
     C                   PARM                    CALCDT
     C                   PARM                    ACCRUED
      *
     C                   EVAL      INTDUE = ACCRUED
     C                   EVAL      ACCRDT = %DATE()
      *
      *-- Update current balance in LOANPF
     C                   UPDATE    LOANREC
      *
     C                   ENDSR
