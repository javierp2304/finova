      *================================================================
      * STMTGEN  -  Monthly Customer Loan Statement Generator
      *
      * Inputs:  CUSTID      Packed(7,0)
      *          STMTMONTH   Char(7)    YYYY-MM
      *          FILTERTXT   Char(60)
      *================================================================
     H OPTION(*NODEBUGIO)
      *
     FSTMTPRT   O    E             PRINTER OFLIND(*IN01)
      *
      *-- Program interface
     D CUSTID          S              7P 0
     D STMTMONTH       S              7A
     D FILTERTXT       S             60A
      *
      *-- SQL host variables
     D HV_CUSTID       S              7P 0
     D HV_MONTH        S              7A
      *
      *-- Statement output work fields
     D WKCUSTNM        S             40A
     D WKCUSTAD        S             60A
     D WKLOANID        S             10P 0
     D WKBALANC        S             15P 2
     D WKPAYAMT        S             15P 2
     D WKPAYDT         S             10A
     D WKINTAMT        S             15P 2
     D WKPRIAM         S             15P 2
     D WKFEEAM         S             15P 2
      *
      *-- Dynamic SQL
     D DYNSTMT         S            512A
     D DYNBASE         S            400A
     D HDLSQL          S              5I 0
      *
     C     *ENTRY        PLIST
     C                   PARM                    CUSTID
     C                   PARM                    STMTMONTH
     C                   PARM                    FILTERTXT
      *
      /free
       HV_CUSTID = CUSTID;
       HV_MONTH  = STMTMONTH;

       //  Retrieve customer header
       EXEC SQL
         SELECT CUSTNM, CUSTAD
           INTO :WKCUSTNM, :WKCUSTAD
           FROM CUSTPF
          WHERE CUSTID = :HV_CUSTID;

       IF SQLCODE <> 0;
         *INLR = *ON;
         RETURN;
       ENDIF;

       //  Print statement header
       EXCEPT  HDRREC;

       //  Build dynamic statement query joining loans and payments
       //  FILTERTXT allows caller-supplied additional filtering criteria
       DYNBASE = 'SELECT L.LOANID, L.BALANC, ' +
                 '       P.PAYDT, P.PAYAMT, P.INTAM, P.PRIAM, P.FEEAM ' +
                 '  FROM LOANPF L ' +
                 '  JOIN PAYMTPF P ON P.LOANID = L.LOANID ' +
                 ' WHERE L.CUSTID = ? ' +
                 '   AND CHAR(YEAR(P.PAYDT)) CONCAT ''-'' ' +
                 '       CONCAT DIGITS(DECIMAL(MONTH(P.PAYDT),2,0)) ' +
                 '       LIKE ? ';

       DYNSTMT = %TRIMR(DYNBASE) + ' AND ' + %TRIMR(FILTERTXT) +
                 ' ORDER BY P.PAYDT';

       EXEC SQL PREPARE STMTSTMT FROM :DYNSTMT;

       IF SQLCODE <> 0;
         *INLR = *ON;
         RETURN;
       ENDIF;

       EXEC SQL DECLARE STMTCSR CURSOR FOR STMTSTMT;

       EXEC SQL OPEN STMTCSR USING :HV_CUSTID, :HV_MONTH;

       IF SQLCODE <> 0;
         *INLR = *ON;
         RETURN;
       ENDIF;

       EXEC SQL FETCH STMTCSR
                INTO :WKLOANID, :WKBALANC,
                     :WKPAYDT,  :WKPAYAMT,
                     :WKINTAMT, :WKPRIAM, :WKFEEAM;

       DOW SQLCODE = 0;
         EXCEPT DTLREC;
         EXEC SQL FETCH STMTCSR
                  INTO :WKLOANID, :WKBALANC,
                       :WKPAYDT,  :WKPAYAMT,
                       :WKINTAMT, :WKPRIAM, :WKFEEAM;
       ENDDO;

       EXEC SQL CLOSE STMTCSR;

       IF SQLCODE <> 0;
         // Non-fatal: cursor already processed
       ENDIF;

       EXCEPT FTRREC;

       *INLR = *ON;
      /end-free
      *----------------------------------------------------------------
      * Output specifications
      *----------------------------------------------------------------
     OSTMTPRT   E            HDRREC
     O                                              'LOAN STATEMENT'
     O                       WKCUSTNM        60
     O                       WKCUSTAD        60
      *
     OSTMTPRT   E            DTLREC
     O                       WKLOANID        10
     O                       WKPAYDT         20
     O                       WKPAYAMT  L     36
     O                       WKFEEAM   L     50
     O                       WKINTAMT  L     64
     O                       WKPRIAM   L     78
     O                       WKBALANC  L     92
      *
     OSTMTPRT   E            FTRREC
     O                                              '*** END OF STATEMENT ***'
