      *================================================================
      * INTCALC  -  Accrued Interest Calculator
      *
      * Interest calculation: simple interest, daily accrual, Actual/365
      *
      * Inputs:  LOANID   Packed(10,0)
      *          CALCDATE Char(10)   ISO format YYYY-MM-DD
      * Output:  ACCRUED  Packed(15,2)
      *================================================================
     H OPTION(*NODEBUGIO)
      *
      *-- Program interface
     D LOANID          S             10P 0
     D CALCDATE        S             10A
     D ACCRUED         S             15P 2
      *
      *-- Local work fields
     D WKBALANC        S             15P 2
     D WKINTRAT        S              7P 4
     D WKINTDUE        S             15P 2
     D WKACCRDT        S               D   DATFMT(*ISO)
     D WKCALCDT        S               D   DATFMT(*ISO)
     D WKDAYS          S              7P 0
     D WKSTATUS        S              1A
     D WKNEWINT        S             15P 2
      *
      *-- SQL host variables
     D HV_LOANID       S             10P 0
     D HV_CALCDT       S             10A
     D HV_SQLCOD       S              5I 0
      *
     C     *ENTRY        PLIST
     C                   PARM                    LOANID
     C                   PARM                    CALCDATE
     C                   PARM                    ACCRUED
      *
      *-- Initialize output
     C                   EVAL      ACCRUED = 0
      *
      /free
       HV_LOANID = LOANID;
       HV_CALCDT = CALCDATE;

       //  Retrieve loan data from LOANPF
       EXEC SQL
         SELECT BALANC, INTRAT, INTDUE, ACCRDT, STATUS
           INTO :WKBALANC, :WKINTRAT, :WKINTDUE, :WKACCRDT, :WKSTATUS
           FROM LOANPF
          WHERE LOANID = :HV_LOANID;

       IF SQLCODE <> 0;
         // Loan not found or error - return zero
         ACCRUED = 0;
         *INLR = *ON;
         RETURN;
       ENDIF;

       //  Only accrue on active loans
       IF WKSTATUS <> 'A';
         ACCRUED = WKINTDUE;
         *INLR = *ON;
         RETURN;
       ENDIF;

       //  Convert CALCDATE character to date value
       EXEC SQL
         SET :WKCALCDT = DATE(:HV_CALCDT);

       IF SQLCODE <> 0;
         ACCRUED = WKINTDUE;
         *INLR = *ON;
         RETURN;
       ENDIF;

       //  Days elapsed since last accrual date (Actual/365)
       EXEC SQL
         SET :WKDAYS = DAYS(:WKCALCDT) - DAYS(:WKACCRDT);

       IF SQLCODE <> 0 OR WKDAYS < 0;
         WKDAYS = 0;
       ENDIF;

       //  Interest calculation: simple interest, daily accrual, Actual/365
       //    new_interest = balance * (annual_rate / 365) * days_elapsed
       //  Rate stored as decimal fraction: 0.1200 = 12.00%
       IF WKDAYS > 0 AND WKBALANC > 0 AND WKINTRAT > 0;
         WKNEWINT = WKBALANC * (WKINTRAT / 365) * WKDAYS;
       ELSE;
         WKNEWINT = 0;
       ENDIF;

       //  Return total outstanding interest including prior INTDUE
       ACCRUED = WKINTDUE + WKNEWINT;

       *INLR = *ON;
      /end-free
