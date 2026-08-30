      *----------------------------------------------------------------
      * CUSTMNT  - Customer Master Maintenance
      * Supports: Add / Inquiry / Update / Delete against CUSTPF
      *----------------------------------------------------------------
     H OPTION(*NODEBUGIO)
      *
     FCUSTPF    UF A E           K DISK
     FCUSTDF    CF   E             WORKSTN
      *
      * Work fields
     D WKCUST          S              7P 0
     D WKSTAT          S              1A
     D WKMODE          S              1A
     D ERRMSG          S             78A
     D WKNM            S             40A
     D WKAD            S             60A
     D WKPH            S             15A
      *
     C     *ENTRY        PLIST
     C                   PARM                    WKMODE            1
     C                   PARM                    WKCUST            7 0
      *
      *----------------------------------------------------------------
     C                   EXFMT     MAINSCN
     C                   DOW       NOT *IN03
      *
     C                   IF        WKMODE = 'A'
     C                   EXSR      SR_VAL
     C                   IF        NOT *IN90
     C                   EXSR      SR_ADD
     C                   ENDIF
     C                   ELSEIF    WKMODE = 'U'
     C                   EXSR      SR_VAL
     C                   IF        NOT *IN90
     C                   EXSR      SR_UPD
     C                   ENDIF
     C                   ELSEIF    WKMODE = 'D'
     C                   EXSR      SR_DLT
     C                   ELSEIF    WKMODE = 'I'
     C                   EXSR      SR_INQ
     C                   ENDIF
      *
     C                   EXFMT     MAINSCN
     C                   ENDDO
      *
     C                   EVAL      *INLR = *ON
     C                   RETURN
      *----------------------------------------------------------------
      /free
       // Validate customer fields before write
      /end-free
      *
     C     SR_VAL        BEGSR
     C                   EVAL      *IN90 = *OFF
     C                   EVAL      ERRMSG = *BLANKS
      *
     C                   IF        CUSTNM = *BLANKS
     C                   EVAL      *IN90 = *ON
     C                   EVAL      ERRMSG = 'Customer name is required'
     C                   RETURN
     C                   ENDIF
      *
     C                   IF        CUSTST <> 'A' AND CUSTST <> 'I'
     C                   EVAL      *IN90 = *ON
     C                   EVAL      ERRMSG = 'Status must be A or I'
     C                   ENDIF
     C                   ENDSR
      *----------------------------------------------------------------
     C     SR_INQ        BEGSR
     C                   EVAL      *IN01 = *OFF
     C     WKCUST        CHAIN     CUSTREC                            01
     C                   IF        *IN01
     C                   EVAL      ERRMSG = 'Customer not found'
     C                   ENDIF
     C                   ENDSR
      *----------------------------------------------------------------
     C     SR_ADD        BEGSR
      * Check for duplicate before adding
     C     CUSTID        CHAIN     CUSTREC                            90
     C                   IF        NOT *IN90
     C                   EVAL      ERRMSG = 'Customer ID already exists'
     C                   RETURN
     C                   ENDIF
      *
     C                   EVAL      CUSTID = WKCUST
     C                   MOVEL     CUSTNM        WKNM
     C                   EVAL      CUSTST = 'A'
     C                   EVAL      CUSTDT = %DATE()
     C                   WRITE     CUSTREC
     C                   ENDSR
      *----------------------------------------------------------------
     C     SR_UPD        BEGSR
     C     WKCUST        CHAIN     CUSTREC                            90
     C                   IF        *IN90
     C                   EVAL      ERRMSG = 'Customer not found for update'
     C                   RETURN
     C                   ENDIF
      *
      * Preserve fields not changed on screen
     C                   Z-ADD     WKCUST        CUSTID
     C                   UPDATE    CUSTREC
     C                   ENDSR
      *----------------------------------------------------------------
     C     SR_DLT        BEGSR
     C     WKCUST        CHAIN     CUSTREC                            90
     C                   IF        *IN90
     C                   EVAL      ERRMSG = 'Customer not found'
     C                   RETURN
     C                   ENDIF
      *
     C                   IF        CUSTST = 'A'
     C                   EVAL      ERRMSG = 'Cannot delete active customer'
     C                   RETURN
     C                   ENDIF
      *
     C                   DELETE    CUSTREC
     C                   ENDSR
