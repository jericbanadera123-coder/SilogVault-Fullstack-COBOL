       IDENTIFICATION DIVISION.
       PROGRAM-ID. SNEAKER-ORDER.

       DATA DIVISION.
       WORKING-STORAGE SECTION.
       01 ARG-LINE          PIC X(512).
       01 TOK-ITEM          PIC X(64)  VALUE "SILOG".
       01 TOK-PRICE         PIC X(20)  VALUE "0".
       01 TOK-STOCK         PIC X(20)  VALUE "0".
       01 TOK-QTY           PIC X(20)  VALUE "1".
       01 TOK-PROMO         PIC X(8)   VALUE "N".

       01 UNIT-PRICE-CENTS  PIC 9(9)   VALUE 0.
       01 STOCK-IN          PIC 9(6)   VALUE 0.
       01 QTY-IN            PIC 9(6)   VALUE 0.
       01 SUBTOTAL-CENTS    PIC 9(11)  VALUE 0.
       01 DISCOUNT-CENTS    PIC 9(11)  VALUE 0.
       01 TOTAL-CENTS       PIC 9(11)  VALUE 0.
       01 STOCK-LEFT        PIC 9(6)   VALUE 0.

       01 DISP-SUBTOTAL     PIC Z(10)9.
       01 DISP-DISCOUNT     PIC Z(10)9.
       01 DISP-TOTAL        PIC Z(10)9.
       01 DISP-STOCK        PIC Z(5)9.
       01 DISP-QTY          PIC Z(5)9.

       PROCEDURE DIVISION.
       MAIN-LOGIC.
           ACCEPT ARG-LINE FROM COMMAND-LINE.
           IF FUNCTION TRIM(ARG-LINE) NOT = SPACES
              UNSTRING ARG-LINE DELIMITED BY "|"
                 INTO TOK-ITEM
                      TOK-PRICE
                      TOK-STOCK
                      TOK-QTY
                      TOK-PROMO
              END-UNSTRING
           END-IF.

           MOVE FUNCTION TRIM(TOK-ITEM) TO TOK-ITEM.
           IF TOK-ITEM = SPACES
              MOVE "SILOG" TO TOK-ITEM
           END-IF.

           COMPUTE UNIT-PRICE-CENTS =
               FUNCTION NUMVAL(FUNCTION TRIM(TOK-PRICE)).
           COMPUTE STOCK-IN =
               FUNCTION NUMVAL(FUNCTION TRIM(TOK-STOCK)).
           COMPUTE QTY-IN =
               FUNCTION NUMVAL(FUNCTION TRIM(TOK-QTY)).
           MOVE FUNCTION UPPER-CASE(FUNCTION TRIM(TOK-PROMO))
               TO TOK-PROMO.

           IF QTY-IN = 0
              DISPLAY "STATUS=ERR|MESSAGE=Quantity must be at least 1."
              STOP RUN
           END-IF.

           IF QTY-IN > STOCK-IN
              DISPLAY "STATUS=ERR|MESSAGE=Not enough stock available."
              STOP RUN
           END-IF.

           COMPUTE SUBTOTAL-CENTS = UNIT-PRICE-CENTS * QTY-IN.

           IF TOK-PROMO = "Y" AND QTY-IN >= 2
              COMPUTE DISCOUNT-CENTS = (SUBTOTAL-CENTS * 10) / 100
           ELSE
              MOVE 0 TO DISCOUNT-CENTS
           END-IF.

           COMPUTE TOTAL-CENTS = SUBTOTAL-CENTS - DISCOUNT-CENTS.
           COMPUTE STOCK-LEFT  = STOCK-IN - QTY-IN.

           MOVE SUBTOTAL-CENTS TO DISP-SUBTOTAL.
           MOVE DISCOUNT-CENTS TO DISP-DISCOUNT.
           MOVE TOTAL-CENTS    TO DISP-TOTAL.
           MOVE STOCK-LEFT     TO DISP-STOCK.
           MOVE QTY-IN         TO DISP-QTY.

           DISPLAY "STATUS=OK|ITEM=" FUNCTION TRIM(TOK-ITEM)
                   "|QTY=" FUNCTION TRIM(DISP-QTY)
                   "|SUBTOTAL_CENTS=" FUNCTION TRIM(DISP-SUBTOTAL)
                   "|DISCOUNT_CENTS=" FUNCTION TRIM(DISP-DISCOUNT)
                   "|TOTAL_CENTS=" FUNCTION TRIM(DISP-TOTAL)
                   "|STOCK_LEFT=" FUNCTION TRIM(DISP-STOCK).

           STOP RUN.
