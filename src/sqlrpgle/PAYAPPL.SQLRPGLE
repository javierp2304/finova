      *================================================================
      * PAYAPPL  -  Payment Application
      *
      * Synthetic application payment-allocation rule:
      *   1. Fees
      *   2. Accrued interest
      *   3. Principal
      *
      * Inputs:  PAYID    Packed(10,0)
      *          LOANID   Packed(10,0)
      *          PAYAMT   Packed(15,2)
      *          PAYDT    Char(10)   ISO YYYY-MM-DD
      * Output:  RETCD    Char(1)
      *================================================================
     H OPTION(*NODEBUGIO)
      *
      *-- Program interface
     D PAYID           S             10P 0
     D LOANID          S             10P 0
     D PAYAMT          S             15P 2
     D PAYDT           S             10A
     D RETCD           S              1A
      *
      *-- Loan fields read from LOANPF
     D WKBALANC        S             15P 2
     D WKFEEDUE        S             15P 2
     D WKINTDUE        S             15P 2
     D WKSTATUS        S              1A
      *
      *-- Allocation work variables
     D REMAIN          S             15P 2
     D FEEAM           S             15P 2
     D INTAM           S             15P 2
     D PRIAM           S             15P 2
     D ACCRUED         S             15P 2
      *
      *-- SQL host variables
     D HV_LOANID       S             10P 0
     D HV_PAYID        S             10P 0
     D HV_PAYDT        S             10A
      *
      *-- Prototype for external program INTCALC
     D INTCALC         PR                          EXTPGM('INTCALC')
     D  PR_LOANID                    10P 0   CONST
     D  PR_CALCDATE                  10A     CONST
     D  PR_ACCRUED                   15P 2
      *
     C     *ENTRY        PLIST
     C                   PARM                    PAYID
     C                   PARM                    LOANID
     C                   PARM                    PAYAMT
     C                   PARM                    PAYDT
     C                   PARM                    RETCD
      *
      /free
       RETCD = '0';
       HV_LOANID = LOANID;
       HV_PAYID  = PAYID;
       HV_PAYDT  = PAYDT;

       //  Read current loan data
       EXEC SQL
         SELECT BALANC, FEEDUE, INTDUE, STATUS
           INTO :WKBALANC, :WKFEEDUE, :WKINTDUE, :WKSTATUS
           FROM LOANPF
          WHERE LOANID = :HV_LOANID;

       IF SQLCODE <> 0;
         RETCD = 'E';
         *INLR = *ON;
         RETURN;
       ENDIF;

       IF WKSTATUS <> 'A';
         RETCD = 'S';
         *INLR = *ON;
         RETURN;
       ENDIF;

       //  Call INTCALC to get current accrued interest
       CALLP INTCALC(LOANID : PAYDT : ACCRUED);

       //  Override INTDUE with freshly calculated accrual
       WKINTDUE = ACCRUED;

       // -------------------------------------------------------
       //  Waterfall: fees -> interest -> principal
       // -------------------------------------------------------
       REMAIN = PAYAMT;

       //  Step 1: Allocate to outstanding fees
       IF REMAIN >= WKFEEDUE;
         FEEAM    = WKFEEDUE;
         REMAIN   = REMAIN - WKFEEDUE;
         WKFEEDUE = 0;
       ELSE;
         FEEAM    = REMAIN;
         WKFEEDUE = WKFEEDUE - REMAIN;
         REMAIN   = 0;
       ENDIF;

       //  Step 2: Allocate remaining to accrued interest
       IF REMAIN >= WKINTDUE;
         INTAM    = WKINTDUE;
         REMAIN   = REMAIN - WKINTDUE;
         WKINTDUE = 0;
       ELSE;
         INTAM    = REMAIN;
         WKINTDUE = WKINTDUE - REMAIN;
         REMAIN   = 0;
       ENDIF;

       //  Step 3: Allocate remaining to principal (not beyond current balance)
       IF REMAIN > WKBALANC;
         PRIAM    = WKBALANC;
         WKBALANC = 0;
       ELSE;
         PRIAM    = REMAIN;
         WKBALANC = WKBALANC - REMAIN;
       ENDIF;

       //  Update loan record with new balances
       EXEC SQL
         UPDATE LOANPF
            SET BALANC = :WKBALANC,
                FEEDUE = :WKFEEDUE,
                INTDUE = :WKINTDUE,
                ACCRDT = DATE(:HV_PAYDT)
          WHERE LOANID = :HV_LOANID;

       IF SQLCODE <> 0;
         EXEC SQL ROLLBACK;
         RETCD = 'E';
         *INLR = *ON;
         RETURN;
       ENDIF;

       //  Write payment history record
       EXEC SQL
         INSERT INTO PAYMTPF
                (PAYID, LOANID, PAYDT, PAYAMT, FEEAM, INTAM, PRIAM)
         VALUES (:HV_PAYID, :HV_LOANID, DATE(:HV_PAYDT),
                 :PAYAMT, :FEEAM, :INTAM, :PRIAM);

       //  Mark loan as paid off if balance is now zero
       IF WKBALANC = 0;
         EXEC SQL
           UPDATE LOANPF
              SET STATUS = 'P'
            WHERE LOANID = :HV_LOANID;
         IF SQLCODE <> 0;
           EXEC SQL ROLLBACK;
           RETCD = 'E';
           *INLR = *ON;
           RETURN;
         ENDIF;
       ENDIF;

       //  Commit the unit of work
       EXEC SQL COMMIT;

       RETCD = '0';
       *INLR = *ON;
      /end-free
