" BEGIN: Cursor Generated Code
*&---------------------------------------------------------------------*
*& Function Module : ZSCM_STOCKTYPDETERMINE
*&---------------------------------------------------------------------*
*& Purpose         : Determine BinBlocked (BB) stock type category
*&                   from a given warehouse number and input stock type.
*&
*&                   Step 1 – Read /SCWM/TCAT with (LGNUM + CAT) → AVLGRP
*&                   Step 2 – Read /SCWM/TCAT with (LGNUM + AVLGRP)
*&                            where CATLOCN = 'BB' → CAT (BinBlock type)
*&
*& Input           : IM_LGNUM – Warehouse number (/SCWM/LGNUM)
*&                   IM_CAT   – Input stock type category (/SCWM/DE_CAT)
*& Output          : EX_CAT   – Resolved BinBlocked stock type (/SCWM/DE_CAT)
*&
*& FS Reference    : Binblock FS.md
*& Author          : [Author]
*& Date            : 18.03.2026
*& Change History  :
*&   Date        User     Description
*&   18.03.2026  [User]   Initial creation – Binblock FS
*&---------------------------------------------------------------------*
FUNCTION zscm_stocktypdetermine.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     REFERENCE(IM_LGNUM) TYPE  /SCWM/LGNUM
*"     REFERENCE(IM_CAT)   TYPE  /SCWM/DE_CAT
*"  EXPORTING
*"     REFERENCE(EX_CAT)   TYPE  /SCWM/DE_CAT
*"----------------------------------------------------------------------

*--------------------------------------------------------------------*
*  Type Definitions – each structure matches SELECT field list exactly
*--------------------------------------------------------------------*
  TYPES: BEGIN OF lty_tcat_avlgrp,
           avlgrp TYPE /scwm/de_avlgrp,       " Matches: SELECT avlgrp
         END OF lty_tcat_avlgrp.

  TYPES: BEGIN OF lty_tcat_cat,
           cat TYPE /scwm/de_cat,              " Matches: SELECT cat
         END OF lty_tcat_cat.

*--------------------------------------------------------------------*
*  Data Declarations – all upfront (NW 7.31: no inline declarations)
*--------------------------------------------------------------------*
  DATA: lw_tcat_avlgrp TYPE lty_tcat_avlgrp,
        lw_tcat_cat    TYPE lty_tcat_cat,
        lv_avlgrp      TYPE /scwm/de_avlgrp.

  CLEAR EX_CAT.

*--------------------------------------------------------------------*
*  Input Validation
*--------------------------------------------------------------------*
  IF IM_LGNUM IS INITIAL OR IM_CAT IS INITIAL.
    RETURN.
  ENDIF.

*--------------------------------------------------------------------*
*  Step 1: Fetch AVLGRP from /SCWM/TCAT using LGNUM + CAT
*          Primary keys supplied → SELECT SINGLE is appropriate
*--------------------------------------------------------------------*
  SELECT SINGLE avlgrp
    FROM /scwm/tcat
    INTO lw_tcat_avlgrp
    WHERE lgnum = IM_LGNUM
      AND cat   = IM_CAT.

  IF sy-subrc <> 0 OR lw_tcat_avlgrp-avlgrp IS INITIAL.
    RETURN.                                    " No availability group – exit
  ENDIF.

  lv_avlgrp = lw_tcat_avlgrp-avlgrp.

*--------------------------------------------------------------------*
*  Step 2: Fetch BinBlocked CAT from /SCWM/TCAT
*          Using LGNUM + AVLGRP + CATLOCN = 'BB'
*          CATLOCN is not a primary key → UP TO 1 ROWS (not SELECT SINGLE)
*--------------------------------------------------------------------*
  SELECT cat
    FROM /scwm/tcat
    UP TO 1 ROWS
    INTO lw_tcat_cat
    WHERE lgnum   = IM_LGNUM
      AND avlgrp  = lv_avlgrp
      AND catlocn = 'BB'.

  IF sy-subrc = 0.
    EX_CAT = lw_tcat_cat-cat.                 " Return BinBlocked stock type
  ENDIF.

ENDFUNCTION.
" END: Cursor Generated Code


*&=====================================================================*
*&  MODIFICATION SNIPPET FOR: ZLOG_BLKUNBLK_PALLET_STOCK
*&  Location : Near item / line 238 (online processing block)
*&
*&  Instructions to developer:
*&    1. Locate line 238 in ZLOG_BLKUNBLK_PALLET_STOCK.
*&    2. Replace <lv_lgnum> with the actual warehouse-number variable
*&       used in the program at that point (e.g. lv_lgnum, lw_task-lgnum).
*&    3. Ensure DATA declarations below are added to the TOP include
*&       (or local DATA block) of the form/method containing line 238.
*&    4. The ELSE branch intentionally left empty – existing logic
*&       beyond this block remains untouched.
*&=====================================================================*

" BEGIN: Cursor Generated Code
*----------------------------------------------------------------------*
*  Binblock Enhancement – Param-controlled stock type replacement
*  Replaces lw_p_cat+1(1) with BinBlocked category when the program's
*  active warehouse matches the value configured in ZSCM_BLOCKUNBLOCK_WH.
*----------------------------------------------------------------------*

*--------------------------------------------------------------------*
*  Type Definition – matches SELECT fields from ZLOG_EXEC_VAR exactly
*--------------------------------------------------------------------*
  TYPES: BEGIN OF lty_exec_var_wh,
           remarks TYPE char100,               " Matches: SELECT remarks
         END OF lty_exec_var_wh.

*--------------------------------------------------------------------*
*  Data Declarations – add to DATA block of the surrounding routine
*  (NW 7.31: no inline declarations)
*--------------------------------------------------------------------*
  DATA: lt_exec_var_wh TYPE STANDARD TABLE OF lty_exec_var_wh WITH DEFAULT KEY,
        lw_exec_var_wh TYPE lty_exec_var_wh,
        lv_bb_lgnum    TYPE char100,
        lv_bb_cat      TYPE /scwm/de_cat,
        lv_lgnum_match TYPE abap_bool.

  CLEAR: lt_exec_var_wh, lw_exec_var_wh,
         lv_bb_lgnum, lv_bb_cat, lv_lgnum_match.

*--------------------------------------------------------------------*
*  Step 4: Read configured warehouse number from parameter table
*          PARAM = 'ZSCM_BLOCKUNBLOCK_WH', value is in field REMARKS
*--------------------------------------------------------------------*
  SELECT remarks
    FROM ZSCM_EXEC_VAR
    INTO TABLE lt_exec_var_wh
    WHERE param = 'ZSCM_BLOCKUNBLOCK_WH'.

  IF sy-subrc = 0 AND lt_exec_var_wh IS NOT INITIAL.
    READ TABLE lt_exec_var_wh INTO lw_exec_var_wh INDEX 1.
    IF sy-subrc = 0.
      lv_bb_lgnum = lw_exec_var_wh-LGNUM.
    ENDIF.
  ENDIF.

*--------------------------------------------------------------------*
*  Step 5: Compare PARAM warehouse with the program's active LGNUM
*          Replace <lv_lgnum> with the actual LGNUM variable in scope
*--------------------------------------------------------------------*
  IF lv_bb_lgnum IS NOT INITIAL.
    IF lv_bb_lgnum = <lv_lgnum>.              " <<< replace <lv_lgnum> >>>
      lv_lgnum_match = abap_true.
    ENDIF.
  ENDIF.

*--------------------------------------------------------------------*
*  Step 6: If warehouse matches – call FM and replace lw_p_cat+1(1)
*          Otherwise – existing program logic runs unchanged (ELSE branch)
*--------------------------------------------------------------------*
  IF lv_lgnum_match = abap_true.

    CALL FUNCTION 'ZSCM_STOCKTYPDETERMINE'
      EXPORTING
        im_lgnum = <lv_lgnum>                 " <<< replace <lv_lgnum> >>>
        im_cat   = lw_p_cat-cat               " Input stock type from work area
      IMPORTING
        ex_cat   = lv_bb_cat.

    IF sy-subrc = 0 AND lv_bb_cat IS NOT INITIAL.
*     Replace the BinBlock offset position in lw_p_cat with the
*     determined BinBlocked category returned by ZSCM_STOCKTYPDETERMINE.
      lw_p_cat+1(1) = lv_bb_cat.
    ENDIF.

  ELSE.
*   PARAM warehouse does not match active LGNUM – run existing logic as-is
  ENDIF.

" END: Cursor Generated Code
