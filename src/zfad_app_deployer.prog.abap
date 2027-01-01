REPORT zfad_app_deployer.
*&---------------------------------------------------------------------*
*& ABAP Fiori Deployer
*& https://github.com/brandeis-consulting/abap-fiori-deployer
*& Copyright (c) 2026 Brandeis Consulting GmbH - MIT License, see LICENSE
*& SPDX-License-Identifier: MIT
*&
*& Deploys one Fiori app (OData V4 service binding) or application job
*& catalog to the launchpad of an ABAP system with SAP's own APIs: what
*& abapGit cannot deliver, and what the role administration usually
*& does by hand. A stand-alone tool for the development system (pull
*& it with abapGit into a local package such as $ZFAD, or copy it into
*& $TMP; nothing depends on it) - e.g. in a sandbox or trial system
*& where the developer is the administrator as well.
*&
*& Three steps, chosen by check box (one per run, one after the other,
*& or all in one run). Each step has its own block of input fields; only
*& the fields of the chosen steps are required:
*&  1 Developer  technical launchpad catalog (UIAC, created if missing
*&               with P_NEWCAT), launchpad app (UIAD: target mapping and
*&               tile of semantic object, action, UI5 app, BSP, tile
*&               texts) and SU24 default values (S_START) of the
*&               service binding or job catalog. Package P_FACNAC
*&               (Standard ABAP), recorded in request P_TRKORR.
*&  2 Basis      PFCG role P_ROLE (created if missing with P_NEWROL) with
*&               the business catalog P_BCAT in the menu (without P_BCAT:
*&               the technical catalog; never both - every app would
*&               show twice), authorizations from
*&               SU24, generated profile. The job catalogs of the input
*&               that exist in the system go into the menu as well (R3TR
*&               SAJC: S_START and their SU24 values) - recorded in the
*&               customizing
*&               request P_RLTRK (roles have no package). Business
*&               catalog P_BCAT (created if missing with P_NEWBCT) with
*&               references to the tiles and target mappings of the
*&               technical catalog - customizing of this client: no
*&               package, no request, repeat in every client.
*&  3 User       P_ROLE assigned to P_USER (default: yourself) incl. user
*&               comparison.
*& Uninstall (P_UNINST) reverses the chosen steps (User, Basis,
*& Developer in this order). Test run (P_TEST, default) first: it only
*& lists what is missing and what would be done. Existing content is
*& not overwritten: SU24 values the application lacks are added
*& (SU24_UPDATE), existing roles are extended. Shared fields: service binding or job catalog and
*& the technical catalog (Developer and Basis need it).
*&
*& Authorizations: when the screen is shown, the report checks for every
*& step the authorizations that SAP's APIs check (read from their
*& source). A step without them stays visible, but its check box and
*& fields are locked and a line in its block names what is missing. The
*& APIs check again at run time: their errors are ERROR results (row
*& field FAILED, set explicitly - callers never read the text).
*&  Developer  S_DEVELOP object type UIAC and UIAD in package P_FACNAC,
*&             activity 01 (uninstall: 06) - CL_SUI_TM_CAT_WRITER,
*&             CL_SUI_TM_APP_WRITER / _MODIFIER via
*&             /UI2/CL_AUTH_UTILS; S_DEVELOP object type SUSK, activity
*&             02 (uninstall: 06) - CL_SU2X_API (CL_SU2X_GEN=>
*&             SU2X_AUTHORITY_FOR_APPL). Apps (with a semantic object,
*&             JSON input, uninstall): S_WDR_ADM activity 02 or S_DEVELOP
*&             WDCC 02 - the app writer checks it when it deletes an app.
*&  Basis      S_USER_AGR role P_ROLE, activity 02 (change) and 64
*&             (generate), 01 if the role is created, 21 with P_RLTRK,
*&             uninstall 06 (P_PART: 02, 64) - PRGN_RFC_CREATE_AGR_MULTIPLE,
*&             CL_PFCG_MENU_MODIFY (CL_SPCG_TOOLS=>AUTH_CHECK_SINGLE),
*&             PRGN_AUTO_GENERATE_PROFILE_NEW, PRGN_ACTIVITY_GROUP_DELETE,
*&             PRGN_ACTIVITY_GROUP_TRANSPORT.
*&             Business catalog P_BCAT: S_WDR_ADM activity 02 and 03, or
*&             S_DEVELOP WDCC activity 02 and 03 - the check SAP's launchpad
*&             tools make for client-specific changes; the page builder
*&             API itself has no AUTHORITY-CHECK.
*&             Not checked in advance: S_USER_STA / S_USER_VAL for the
*&             menu applications and values (checked per value by
*&             PFCG).
*&  User       S_USER_SAS role P_ROLE activity 22, S_TCODE PFUD (user
*&             comparison), S_USER_AGR role P_ROLE, activity 22 (assign) and
*&             S_USER_GRP user group of P_USER, activity 22 or 02 (by
*&             customizing) - PRGN_RFC_ADD_USERS /
*&             PRGN_USER_ASSIGNMENT_CHANGE (CL_PRGN_TOOLS)
*&
*& Findings (category - what happens; the details below the list say
*& more):
*&  Developer
*&  LP_CATALOG    technical catalog missing: created (CL_SUI_TM_CAT_WRITER)
*&                in P_FACNAC, recorded in P_TRKORR
*&  CAT_MISSING   technical catalog missing and P_NEWCAT off: not created
*&  LP_BROKEN_REF hint: business catalogs reference apps of the catalog
*&                that no longer exist
*&  LP_APP        launchpad app missing: created (CL_SUI_TM_APP_WRITER) in
*&                P_FACNAC with stable IDs (MD5 of catalog, semantic
*&                object, action), recorded in P_TRKORR; UI5 app index
*&                of the BSP recalculated afterwards
*&  LP_APP_WAITING hint: the BSP of the app is not in the system (yet),
*&                so the app is not created (deploy it, then run again)
*&  SU24_WAITING  hint: the application has no USOBHASH yet (activate the
*&                service binding first)
*&  SU24_MISSING  no SU24 values yet: written (CL_SU2X_API), recorded in
*&                P_TRKORR
*&  SU24_UPDATE   SU24 lacks objects or values of the input: added;
*&                nothing is removed or replaced. Also: the values are in
*&                no request (written by a version before 0.3): recorded
*&  SU24_DIFFERS  hint: values in SU24 the input does not propose, or
*&                another check indicator: stays as it is
*&  Basis
*&  ROLE_UPDATE   role missing or incomplete (catalog, job catalog,
*&                profile, open field with an SU24 value now, SU24 object
*&                or value of an application in the role menu not covered
*&                by the role, technical catalog next to
*&                P_BCAT - removed, apps of its catalogs changed after
*&                the menu was calculated): created / extended (PFCG
*&                APIs) - also a role of other origin -, authorizations
*&                from SU24 merged (no *), profile generated, recorded in
*&                P_RLTRK
*&  ROLE_OPEN     hint: fields without a default value stay open (no *);
*&                no profile is generated until they are maintained
*&  ROLE_SURPLUS  hint: the role holds values SU24 no longer proposes
*&                (no merge for this reason alone)
*&  ROLE_STALE    hint: the active profile does not match the role
*&                (saved in PFCG without generating)
*&  ROLE_MISSING  role missing and P_NEWROL off: not created
*&  ROLE_WAITING  hint: the technical catalog (without one: the job
*&                catalog) does not exist yet
*&  ROLE_FOREIGN  hint: P_ROLE is an SAP role (SAP_*) - never changed
*&  BCAT_UPDATE   business catalog missing or incomplete: references
*&                added (page builder API, local customizing)
*&  BCAT_MISSING  business catalog missing and P_NEWBCT off: not created
*&  BCAT_FOREIGN  hint: business catalog is cross-client - not changed
*&  User
*&  USER_ASSIGN   P_ROLE not assigned to P_USER (or no user comparison):
*&                assigned (PRGN_RFC_ADD_USERS), user comparison
*&  USER_WAITING  hint: the role does not exist yet (step Basis)
*&  Uninstall
*&  UNINST_USER   assignment of P_ROLE to P_USER removed
*&  UNINST_ROLE   role deleted (only if this report created it)
*&  UNINST_MENU   role of other origin: catalogs (technical, P_BCAT)
*&                and job catalogs of the input removed from its menu,
*&                authorizations merged; the role stays. P_PART: any
*&                role, P_BCAT stays in it and is calculated again
*&  UNINST_BCAT   references of the apps removed from P_BCAT
*&  UNINST_APP    launchpad app deleted (launchpad API)
*&  UNINST_SU24   SU24 values deleted (SU24 API)
*&  UNINST_CAT    technical catalog deleted (launchpad API)
*&  General
*&  NO_AUTH       a chosen step lacks authorizations: skipped
*&  LP_CACHE      after a launchpad change: all launchpad caches cleared
*&                (/UI2/INVALIDATE_GLOBAL_CACHES); without authorization
*&                only those of P_USER and the own user, with a hint
*&  CONTENT_ERROR the input is incomplete (e.g. an app in a catalog that
*&                is neither given nor in the system)
*&
*& A program can call the report via SUBMIT with the content as JSON
*& (P_JSON, several apps and catalogs) and read the findings from
*& memory ID ZFAD_APP_DEPLOYER (P_NODISP, P_ITEM: see below). A caller that
*& runs several findings one by one sets P_NOCACH on each call and clears
*& the launchpad caches once at the end with P_CACHE (only the LP_CACHE
*& step, no detection): each global invalidation makes the next launchpad
*& start of every user slower. A caller that uninstalls only a part of a
*& project sets P_PART: the role P_ROLE and its users stay, also if this
*& report created it (UNINST_MENU instead of UNINST_ROLE, no UNINST_USER).
*&---------------------------------------------------------------------*

TABLES sscrfields.

" which steps run; a step without authorization is locked (see header)
SELECTION-SCREEN BEGIN OF BLOCK stp WITH FRAME TITLE t_stp.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_sdev AS CHECKBOX DEFAULT 'X' USER-COMMAND stp MODIF ID dev.
    SELECTION-SCREEN COMMENT 3(70) c_sdev FOR FIELD p_sdev.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_sbas AS CHECKBOX USER-COMMAND stp MODIF ID bas.
    SELECTION-SCREEN COMMENT 3(70) c_sbas FOR FIELD p_sbas.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_susr AS CHECKBOX USER-COMMAND stp MODIF ID usr.
    SELECTION-SCREEN COMMENT 3(70) c_susr FOR FIELD p_susr.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK stp.

" shared by the steps: the object
SELECTION-SCREEN BEGIN OF BLOCK obj WITH FRAME TITLE t_obj.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_srvb FOR FIELD p_srvb.
    PARAMETERS p_srvb TYPE sobj_name.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_jobc FOR FIELD p_jobc.
    PARAMETERS p_jobc TYPE sobj_name.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK obj.

" step 1: launchpad app and SU24 values (package and request: where the content is created)
SELECTION-SCREEN BEGIN OF BLOCK dev WITH FRAME TITLE t_dev.
  SELECTION-SCREEN COMMENT /1(79) c_ndev MODIF ID nd1.
  SELECTION-SCREEN COMMENT /1(79) c_hdev.
  " the technical catalog: created here, step Basis puts it (or its business catalog) into the role
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_cat FOR FIELD p_cat.
    PARAMETERS p_cat TYPE c LENGTH 60 VISIBLE LENGTH 40.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_newcat AS CHECKBOX DEFAULT 'X' MODIF ID dev.
    SELECTION-SCREEN COMMENT 3(60) c_newcat FOR FIELD p_newcat.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_cattl FOR FIELD p_cattl.
    PARAMETERS p_cattl TYPE c LENGTH 60 VISIBLE LENGTH 40 LOWER CASE MODIF ID dev.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_semobj FOR FIELD p_semobj.
    PARAMETERS p_semobj TYPE c LENGTH 30 LOWER CASE MODIF ID dev.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_action FOR FIELD p_action.
    PARAMETERS p_action TYPE c LENGTH 60 VISIBLE LENGTH 40 LOWER CASE MODIF ID dev.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_ui5id FOR FIELD p_ui5id.
    PARAMETERS p_ui5id TYPE c LENGTH 70 VISIBLE LENGTH 40 LOWER CASE MODIF ID dev.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_bsp FOR FIELD p_bsp.
    PARAMETERS p_bsp TYPE c LENGTH 30 MODIF ID dev.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_title FOR FIELD p_title.
    PARAMETERS p_title TYPE c LENGTH 60 VISIBLE LENGTH 40 LOWER CASE MODIF ID dev.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_subtl FOR FIELD p_subtl.
    PARAMETERS p_subtl TYPE c LENGTH 60 VISIBLE LENGTH 40 LOWER CASE MODIF ID dev.
  SELECTION-SCREEN END OF LINE.
  " package and request stay open: the authorization check depends on the package
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_facnac FOR FIELD p_facnac.
    PARAMETERS p_facnac TYPE devclass.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_trkorr FOR FIELD p_trkorr.
    PARAMETERS p_trkorr TYPE trkorr.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK dev.

" step 2: role and business catalog (role administration); roles have no package, the business
" catalog is client customizing without request
SELECTION-SCREEN BEGIN OF BLOCK bas WITH FRAME TITLE t_bas.
  SELECTION-SCREEN COMMENT /1(79) c_nbas MODIF ID nd2.
  SELECTION-SCREEN COMMENT /1(79) c_hbas.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_role FOR FIELD p_role.
    PARAMETERS p_role TYPE agr_name.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_newrol AS CHECKBOX DEFAULT 'X' MODIF ID bas.
    SELECTION-SCREEN COMMENT 3(60) c_newrol FOR FIELD p_newrol.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_rolds FOR FIELD p_rolds.
    PARAMETERS p_rolds TYPE c LENGTH 80 VISIBLE LENGTH 40 LOWER CASE MODIF ID bas.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_rltrk FOR FIELD p_rltrk.
    PARAMETERS p_rltrk TYPE trkorr.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_bcat FOR FIELD p_bcat.
    PARAMETERS p_bcat TYPE c LENGTH 35 MODIF ID bas.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_newbct AS CHECKBOX DEFAULT 'X' MODIF ID bas.
    SELECTION-SCREEN COMMENT 3(60) c_newbct FOR FIELD p_newbct.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK bas.

" step 3: the role for a user (default: yourself)
SELECTION-SCREEN BEGIN OF BLOCK usr WITH FRAME TITLE t_usr.
  SELECTION-SCREEN COMMENT /1(79) c_nusr MODIF ID nd3.
  SELECTION-SCREEN BEGIN OF LINE.
    SELECTION-SCREEN COMMENT 1(31) c_user FOR FIELD p_user.
    PARAMETERS p_user TYPE xubname DEFAULT sy-uname.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK usr.

SELECTION-SCREEN BEGIN OF BLOCK run WITH FRAME TITLE t_run.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_uninst AS CHECKBOX USER-COMMAND stp.
    SELECTION-SCREEN COMMENT 3(60) c_uninst FOR FIELD p_uninst.
  SELECTION-SCREEN END OF LINE.
  SELECTION-SCREEN BEGIN OF LINE.
    PARAMETERS p_test AS CHECKBOX DEFAULT 'X'.
    SELECTION-SCREEN COMMENT 3(60) c_test FOR FIELD p_test.
  SELECTION-SCREEN END OF LINE.
SELECTION-SCREEN END OF BLOCK run.

" SUBMIT only: content as JSON instead of the fields of the object and Developer blocks -
" {"catalogs":[{"id","titles":[{"langu","title"}]}],
"  "apps":[{"catalog","semanticObject","action","ui5AppId","bsp","texts":[{"langu","title","subtitle"}]}],
"  "su24":[{"object","name","authorizations":[{"object","okflag","fields":[{"field","values":[]}]}]}]}
PARAMETERS p_json TYPE string NO-DISPLAY.
" SU24 default values S_START of the service binding or job catalog: always (without them the app
" does not start); a parameter only for callers that set it
PARAMETERS p_start TYPE abap_bool DEFAULT abap_true NO-DISPLAY.
" SUBMIT only: execute only the finding '<category> <object> <name>'
PARAMETERS p_item TYPE string NO-DISPLAY.
" SUBMIT only: no list, findings in memory ID ZFAD_APP_DEPLOYER
PARAMETERS p_nodisp TYPE abap_bool NO-DISPLAY.
" SUBMIT only: no launchpad cache step in this run (the caller clears once with P_CACHE)
PARAMETERS p_nocach TYPE abap_bool NO-DISPLAY.
" SUBMIT only: only the launchpad cache step (LP_CACHE), without detection; P_TEST: preview row
PARAMETERS p_cache TYPE abap_bool NO-DISPLAY.
" SUBMIT only, with P_UNINST: the content is a part, other content of the same project stays installed -
" the role stays, only the entries of the part leave it
PARAMETERS p_part TYPE abap_bool NO-DISPLAY.

" result in the dialog: the list above, the complete texts of the chosen row below. The screen is only
" the frame for the two controls (LCL_GUI)
SELECTION-SCREEN BEGIN OF SCREEN 2000 TITLE t_list.
  SELECTION-SCREEN COMMENT /1(1) t_dummy.
SELECTION-SCREEN END OF SCREEN 2000.


" the unit test classes implement it and so reach the private methods
INTERFACE lif_test.
ENDINTERFACE.


" SAP's own functions behind interfaces: the unit tests put doubles in their place
INTERFACE lif_auth DEFERRED.
INTERFACE lif_gui DEFERRED.
INTERFACE lif_su24 DEFERRED.
INTERFACE lif_launchpad DEFERRED.
INTERFACE lif_role DEFERRED.


CLASS lcl_deployer DEFINITION FINAL FRIENDS lif_test.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_text,
             langu    TYPE string,
             title    TYPE string,
             subtitle TYPE string,
           END OF ty_text,
           tt_text TYPE STANDARD TABLE OF ty_text WITH EMPTY KEY,
           BEGIN OF ty_catalog,
             id     TYPE string,
             titles TYPE tt_text,
           END OF ty_catalog,
           BEGIN OF ty_app,
             catalog         TYPE string,
             semantic_object TYPE string,
             action          TYPE string,
             ui5_app_id      TYPE string,
             bsp             TYPE string,
             texts           TYPE tt_text,
           END OF ty_app,
           BEGIN OF ty_field,
             field  TYPE string,
             values TYPE string_table,
           END OF ty_field,
           BEGIN OF ty_auth,
             object TYPE string,
             okflag TYPE string,
             fields TYPE STANDARD TABLE OF ty_field WITH EMPTY KEY,
           END OF ty_auth,
           BEGIN OF ty_su24,
             object         TYPE string,
             name           TYPE string,
             authorizations TYPE STANDARD TABLE OF ty_auth WITH EMPTY KEY,
           END OF ty_su24,
           BEGIN OF ty_content,
             catalogs TYPE STANDARD TABLE OF ty_catalog WITH EMPTY KEY,
             apps     TYPE STANDARD TABLE OF ty_app WITH EMPTY KEY,
             su24     TYPE STANDARD TABLE OF ty_su24 WITH EMPTY KEY,
           END OF ty_content,
           " one finding; the same structure is read by callers (memory ID ZFAD_APP_DEPLOYER)
           BEGIN OF ty_row,
             category TYPE c LENGTH 14,
             object   TYPE trobjtype,
             obj_name TYPE sobj_name,
             info     TYPE string,
             action   TYPE string,      " empty = hint only
             follow   TYPE abap_bool,   " follow-up (not part of the content itself)
             result   TYPE string,
             failed   TYPE abap_bool,   " the action failed (explicit, not read from RESULT)
             step     TYPE c LENGTH 3,  " DEV, BAS, USR: step of the finding (empty: before the steps)
           END OF ty_row,
           tt_row TYPE STANDARD TABLE OF ty_row WITH EMPTY KEY,
           " job catalog of the content with its SU24 application (USOBHASH)
           BEGIN OF ty_job,
             name TYPE sobj_name,
             hash TYPE usobhash-name,
           END OF ty_job,
           tt_job TYPE STANDARD TABLE OF ty_job WITH EMPTY KEY.

    CONSTANTS: c_memory_id TYPE c LENGTH 17 VALUE 'ZFAD_APP_DEPLOYER',
               c_dev       TYPE string VALUE `Developer`,
               c_bas       TYPE string VALUE `Basis`,
               c_usr       TYPE string VALUE `User`,
               " comment line 1 of a role this report creates; only such a role is changed or deleted
               c_role_mark TYPE agr_title VALUE 'Created by report ZFAD_APP_DEPLOYER (abap-fiori-deployer, Basis step)'.

    METHODS constructor.
    METHODS run.
    " authorizations a step lacks (empty = all there), from the values on the screen
    METHODS missing_auth IMPORTING i_step TYPE string RETURNING VALUE(r) TYPE string.
    " selection screen: texts, locked steps, first missing input (empty = complete)
    CLASS-METHODS screen_texts.
    METHODS lock_steps IMPORTING i_dialog TYPE abap_bool.
    CLASS-METHODS lock_field CHANGING cs_screen TYPE screen.
    CLASS-METHODS input_error RETURNING VALUE(r) TYPE string.
    " columns of the list; one without width takes the width ALV gives its texts
    TYPES: BEGIN OF ty_column,
             name   TYPE lvc_fname,
             title  TYPE string,
             width  TYPE i,
             hidden TYPE abap_bool,   " can be added with the layout
           END OF ty_column,
           tt_column TYPE STANDARD TABLE OF ty_column WITH EMPTY KEY.
    " the complete texts of the row below the list
    METHODS on_double_click FOR EVENT double_click OF cl_salv_events_table IMPORTING row.
    " the same; on the object name of a SU24 finding: transaction SU24
    METHODS on_link_click FOR EVENT link_click OF cl_salv_events_table IMPORTING row column.
    CLASS-METHODS explain IMPORTING i_category TYPE csequence RETURNING VALUE(r) TYPE string.

  PRIVATE SECTION.
    DATA mi_auth      TYPE REF TO lif_auth.
    DATA mi_gui       TYPE REF TO lif_gui.
    DATA mi_su24      TYPE REF TO lif_su24.
    DATA mi_launchpad TYPE REF TO lif_launchpad.
    DATA mi_role      TYPE REF TO lif_role.
    DATA ms_content TYPE ty_content.
    DATA mt_rows    TYPE tt_row.
    DATA mv_error   TYPE string.
    DATA mv_failed  TYPE abap_bool.   " an action of the running EXECUTE( ) failed (set by FAIL( ))
    DATA mv_step    TYPE c LENGTH 3.  " the running step (field STEP of its findings)
    CONSTANTS: BEGIN OF c_status,
                 planned TYPE string VALUE `Planned`,   " test run: would run
                 done    TYPE string VALUE `Done`,
                 failed  TYPE string VALUE `Error`,
                 warning TYPE string VALUE `Warning`,   " something is missing until the user acts
                 info    TYPE string VALUE `Info`,
               END OF c_status.
    TYPES: BEGIN OF ty_out,
             status   TYPE c LENGTH 30,          " icon and text
             category TYPE c LENGTH 14,
             object   TYPE trobjtype,
             obj_name TYPE sobj_name,
             info     TYPE string,
             action   TYPE string,
             result   TYPE string,
             explain  TYPE string,
             celltype TYPE salv_t_int4_column,   " cells to click
             t_color  TYPE lvc_t_scol,
           END OF ty_out.
    DATA mt_out TYPE STANDARD TABLE OF ty_out WITH EMPTY KEY. " rows of the list (sorted by the user)

    CLASS-METHODS status_of IMPORTING is_row TYPE ty_row RETURNING VALUE(r) TYPE string.
    " what the run did, in one sentence of up to 70 characters
    METHODS headline RETURNING VALUE(r) TYPE string.
    " texts name the fields as the screen does, not as parameters
    CLASS-METHODS with_labels IMPORTING i_text TYPE csequence RETURNING VALUE(r) TYPE string.
    METHODS list_columns IMPORTING i_background TYPE abap_bool RETURNING VALUE(rt) TYPE tt_column.
    " the texts of one row as HTML
    METHODS details IMPORTING is_out TYPE ty_out RETURNING VALUE(r) TYPE string.
    " false: the application is not known to SU24
    METHODS open_su24 IMPORTING is_out TYPE ty_out RETURNING VALUE(r) TYPE abap_bool.
    METHODS read_input.
    " text of the error if P_JSON is no complete JSON object, empty if it is one
    CLASS-METHODS json_error IMPORTING i_json TYPE string RETURNING VALUE(r) TYPE string.
    METHODS step IMPORTING i_step TYPE string i_selected TYPE abap_bool.
    METHODS detect.
    METHODS detect_uninstall.
    METHODS detect_basis.
    METHODS detect_role.
    METHODS detect_bcat.
    METHODS detect_user.
    METHODS detect_uninstall_basis.
    METHODS detect_uninstall_role.
    METHODS detect_uninstall_bcat.
    METHODS detect_uninstall_user.
    METHODS execute IMPORTING i_test TYPE abap_bool CHANGING cs_row TYPE ty_row.
    METHODS add IMPORTING i_category TYPE csequence
                          i_object   TYPE trobjtype
                          i_name     TYPE csequence
                          i_info     TYPE csequence
                          i_action   TYPE csequence OPTIONAL
                          i_follow   TYPE abap_bool DEFAULT abap_false.
    METHODS create_catalog IMPORTING i_name TYPE csequence i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS create_lp_app  IMPORTING i_name TYPE csequence i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS create_su24    IMPORTING i_object TYPE trobjtype i_name TYPE csequence i_test TYPE abap_bool
                           RETURNING VALUE(r) TYPE string.
    METHODS delete_app     IMPORTING i_name TYPE csequence i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS delete_su24    IMPORTING i_object TYPE trobjtype i_name TYPE csequence i_test TYPE abap_bool
                           RETURNING VALUE(r) TYPE string.
    METHODS delete_catalog IMPORTING i_name TYPE csequence i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS create_role    IMPORTING i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS delete_role    IMPORTING i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS remove_menu    IMPORTING i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS generate_role  EXPORTING e_rc TYPE i et_return TYPE bapirettab.
    METHODS fill_bcat      IMPORTING i_test TYPE abap_bool i_uninst TYPE abap_bool DEFAULT abap_false
                           RETURNING VALUE(r) TYPE string.
    METHODS assign_role    IMPORTING i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS unassign_role  IMPORTING i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    METHODS role_exists RETURNING VALUE(r) TYPE abap_bool.
    METHODS role_by_deployer RETURNING VALUE(r) TYPE abap_bool.
    METHODS sap_role RETURNING VALUE(r) TYPE abap_bool.
    " SU24 of the application (USOBX_C, USOBT_C) plus what the input has and SU24 lacks. ET_ADD names the
    " additions, ET_HINT differences that stay as they are; nothing is removed or replaced
    METHODS su24_merge IMPORTING is_su24 TYPE ty_su24 i_name TYPE usobhash-name i_type TYPE usobhash-type
                       EXPORTING et_x    TYPE cl_su2x_api=>tt_usobx_c
                                 et_t    TYPE cl_su2x_api=>tt_usobt_c
                                 et_add  TYPE string_table
                                 et_hint TYPE string_table.
    " a stored value (*, single value, pattern or interval) covers the value
    CLASS-METHODS covers IMPORTING i_low TYPE csequence i_high TYPE csequence i_value TYPE csequence
                         RETURNING VALUE(r) TYPE abap_bool.
    " SU24 values travel as R3TR SUSK (hash and type, no package of its own). CL_SU2X_API records them only
    " when it runs as transaction SU24, and given a request instead of a task it creates a new request. So
    " they are recorded here with the CTS API that class calls, and read back. Returns the text for the row
    METHODS su24_record IMPORTING i_object TYPE trobjtype i_name TYPE csequence i_susk TYPE csequence
                                  i_test TYPE abap_bool
                        EXPORTING e_failed TYPE abap_bool
                        RETURNING VALUE(r) TYPE string.
    METHODS su24_in_request IMPORTING i_susk TYPE csequence RETURNING VALUE(r) TYPE abap_bool.
    " the values are in no open request, and changed after the last release that contained them
    METHODS su24_unrecorded IMPORTING i_object TYPE trobjtype i_name TYPE csequence
                                      i_hash TYPE usobhash-name i_type TYPE usobhash-type
                            RETURNING VALUE(r) TYPE abap_bool.
    " package of the SU24 values if it records no changes (then they are not recorded either)
    METHODS su24_local IMPORTING i_object TYPE trobjtype i_name TYPE csequence i_susk TYPE csequence
                       RETURNING VALUE(r) TYPE devclass.
    " SU24 of the application proposes the authorization object (check indicator Y)
    " values of P_ROLE that SU24 no longer proposes: the next merge drops them. I_INPUT_ONLY: only
    " authorization objects the input names
    METHODS lost_values IMPORTING i_input_only TYPE abap_bool DEFAULT abap_false
                        RETURNING VALUE(rt) TYPE string_table.
    " standard values (from SU24, not changed in PFCG) of P_ROLE as object-field=value
    METHODS standard_values RETURNING VALUE(rt) TYPE string_table.
    " differences between the active profile of P_ROLE and its authorization data; empty = none
    METHODS profile_differs RETURNING VALUE(r) TYPE string.
    METHODS su24_proposes IMPORTING i_name TYPE usobhash-name i_object TYPE csequence
                          RETURNING VALUE(r) TYPE abap_bool.
    METHODS menu_nodes IMPORTING it_catalogs TYPE string_table RETURNING VALUE(rt) TYPE string_table.
    METHODS bcat_nodes RETURNING VALUE(rt) TYPE string_table.
    METHODS use_bcat RETURNING VALUE(r) TYPE abap_bool.
    METHODS content_catalogs IMPORTING i_with_bcat TYPE abap_bool DEFAULT abap_false
                             RETURNING VALUE(rt) TYPE string_table.
    METHODS menu_catalogs RETURNING VALUE(rt) TYPE string_table.
    METHODS duplicate_nodes RETURNING VALUE(rt) TYPE string_table.
    " tiles and target mappings of a technical catalog a cross-client P_BCAT does not reference
    METHODS bcat_lacks IMPORTING i_catalog TYPE csequence RETURNING VALUE(rt) TYPE string_table.
    " technical catalogs that stay in the menu next to a cross-client P_BCAT
    METHODS kept_catalogs RETURNING VALUE(rt) TYPE string_table.
    METHODS menu_outdated RETURNING VALUE(r) TYPE string.
    " with open fields (no new profile, so no time stamp): services the catalog nodes gained or lost
    METHODS menu_differs RETURNING VALUE(r) TYPE string.
    METHODS open_fields RETURNING VALUE(rt) TYPE string_table.
    METHODS fillable_fields IMPORTING it_open TYPE string_table RETURNING VALUE(rt) TYPE string_table.
    METHODS value_held IMPORTING i_object TYPE csequence i_field TYPE csequence i_value TYPE csequence
                       RETURNING VALUE(r) TYPE abap_bool.
    " job catalogs of the content that exist in the system (I_GONE: also those deleted meanwhile)
    METHODS content_jobs IMPORTING i_gone TYPE abap_bool DEFAULT abap_false RETURNING VALUE(rt) TYPE tt_job.
    METHODS missing_jobs RETURNING VALUE(rt) TYPE tt_job.
    METHODS job_names IMPORTING it_jobs TYPE tt_job RETURNING VALUE(r) TYPE string.
    METHODS job_nodes RETURNING VALUE(rt) TYPE string_table.
    " job catalogs in the menu of a role this report created that no longer exist in the system
    METHODS dead_jobs RETURNING VALUE(rt) TYPE tt_job.
    " menu nodes of a job catalog, without those below a catalog node (they go with the catalog)
    METHODS own_nodes IMPORTING i_hash TYPE usobhash-name RETURNING VALUE(rt) TYPE string_table.
    METHODS delete_jobs RETURNING VALUE(r) TYPE string.
    METHODS service_nodes IMPORTING i_hash TYPE usobhash-name RETURNING VALUE(rt) TYPE string_table.
    METHODS in_menu IMPORTING i_object TYPE csequence i_name TYPE csequence RETURNING VALUE(r) TYPE abap_bool.
    " generated profile of P_ROLE (USR10), empty = none; AGR_1016 holds the name also before
    METHODS active_profile RETURNING VALUE(r) TYPE string.
    METHODS profile_state RETURNING VALUE(r) TYPE string.
    METHODS role_lacks RETURNING VALUE(rt) TYPE string_table.
    METHODS role_missing_catalogs RETURNING VALUE(rt) TYPE string_table.
    METHODS app_chips RETURNING VALUE(rt) TYPE string_table.
    METHODS user RETURNING VALUE(r) TYPE xubname.
    METHODS clear_lp_cache
      IMPORTING i_always TYPE abap_bool DEFAULT abap_false.
    METHODS return_errors IMPORTING it_return TYPE bapirettab RETURNING VALUE(r) TYPE string.
    METHODS app_of IMPORTING i_name TYPE csequence RETURNING VALUE(rs) TYPE ty_app.
    METHODS catalog_references IMPORTING i_catalog TYPE csequence i_broken TYPE abap_bool
                               RETURNING VALUE(r) TYPE string.
    METHODS app_index IMPORTING i_bsp TYPE csequence RETURNING VALUE(r) TYPE string.
    METHODS stable_id IMPORTING i_key TYPE string RETURNING VALUE(r) TYPE string.
    METHODS exception_text IMPORTING ix TYPE REF TO cx_root RETURNING VALUE(r) TYPE string.
    METHODS fail IMPORTING i_text TYPE csequence RETURNING VALUE(r) TYPE string.
    " recording of role P_ROLE in P_RLTRK: planned (test run) or read back from the request
    METHODS role_rec IMPORTING i_test TYPE abap_bool RETURNING VALUE(r) TYPE string.
    " true: P_RLTRK is filled and the client allows transports - then the role has to get into the request
    METHODS role_recordable RETURNING VALUE(r) TYPE abap_bool.
    " why P_RLTRK takes no role; empty: it does, or nothing is to be recorded
    METHODS role_request_error RETURNING VALUE(r) TYPE string.
    " request that holds role P_ROLE: P_RLTRK, else another open one; empty: none
    METHODS role_request RETURNING VALUE(r) TYPE trkorr.
    " records role P_ROLE in P_RLTRK unless PFCG did it already; the reason if that fails
    METHODS record_role RETURNING VALUE(r) TYPE string.
    " result of a role change that could not be recorded: failed, with the reason
    METHODS unrecorded IMPORTING i_result TYPE string i_reason TYPE string RETURNING VALUE(r) TYPE string.
    METHODS rec IMPORTING i_object TYPE trobjtype i_name TYPE csequence i_default TYPE csequence OPTIONAL
                          i_test TYPE abap_bool DEFAULT abap_false RETURNING VALUE(r) TYPE string.
    " package of the object (or the one it will get) if it records no changes, else empty
    METHODS local_package IMPORTING i_object TYPE trobjtype i_name TYPE csequence i_default TYPE csequence OPTIONAL
                          RETURNING VALUE(r) TYPE devclass.
    METHODS request IMPORTING i_object TYPE trobjtype i_name TYPE csequence i_default TYPE csequence OPTIONAL
                    RETURNING VALUE(r) TYPE trkorr.
    METHODS tadir_exists IMPORTING i_object TYPE trobjtype i_name TYPE csequence RETURNING VALUE(r) TYPE abap_bool.
    METHODS display.
ENDCLASS.


" authorizations, as SAP's APIs check them
INTERFACE lif_auth.
  " empty package: any package
  METHODS develop IMPORTING i_type TYPE csequence i_activity TYPE activ_auth i_package TYPE devclass
                  RETURNING VALUE(r) TYPE abap_bool.
  METHODS role IMPORTING i_role TYPE agr_name i_activity TYPE activ_auth RETURNING VALUE(r) TYPE abap_bool.
  METHODS assign_role IMPORTING i_role TYPE agr_name RETURNING VALUE(r) TYPE abap_bool.
  METHODS user_comparison RETURNING VALUE(r) TYPE abap_bool.
  METHODS user_group IMPORTING i_class TYPE xuclass i_activity TYPE activ_auth RETURNING VALUE(r) TYPE abap_bool.
  " client-specific launchpad configuration (apps, business catalogs): SAP's /UI2 check
  METHODS launchpad_config IMPORTING i_activity TYPE activ_auth RETURNING VALUE(r) TYPE abap_bool.
  " launchpad caches of all users
  METHODS global_caches RETURNING VALUE(r) TYPE abap_bool.
  METHODS su24 RETURNING VALUE(r) TYPE abap_bool.
ENDINTERFACE.


" SAP GUI
INTERFACE lif_gui.
  " a background job: the list goes to the spool
  METHODS in_background RETURNING VALUE(r) TYPE abap_bool.
  METHODS show_list IMPORTING io_deployer TYPE REF TO lcl_deployer it_column TYPE lcl_deployer=>tt_column
                              i_title     TYPE csequence
                    CHANGING  ct_list     TYPE STANDARD TABLE.
  " the texts of one row, below the list
  METHODS show_details IMPORTING i_html TYPE string.
  " the editor of SU24 (table set C) for one application; it takes no proposed values
  METHODS open_su24 IMPORTING i_name TYPE usobhash-name i_type TYPE usobhash-type RETURNING VALUE(r) TYPE abap_bool.
  METHODS message IMPORTING i_text TYPE string.
ENDINTERFACE.


" SU24 values and their recording. Every method ends with a commit
INTERFACE lif_su24.
  " the complete target state of one application
  METHODS write IMPORTING i_name TYPE usobhash-name i_type TYPE usobhash-type
                          ir_x   TYPE REF TO cl_su2x_api=>tt_usobx_c
                          ir_t   TYPE REF TO cl_su2x_api=>tt_usobt_c
                EXPORTING e_rc   TYPE i
                          et_log TYPE bapiret2_t
                RAISING   cx_static_check cx_dynamic_check.
  METHODS delete IMPORTING i_name TYPE usobhash-name i_type TYPE usobhash-type
                 RETURNING VALUE(rt_log) TYPE bapiret2_t
                 RAISING   cx_static_check cx_dynamic_check.
  " finds or creates the task of the user in the request; no dialog
  METHODS record IMPORTING i_susk TYPE csequence i_request TYPE trkorr RETURNING VALUE(rt_messages) TYPE cts_messages.
ENDINTERFACE.


" launchpad content, its caches and the UI5 application index. What changes content ends with a commit
INTERFACE lif_launchpad.
  TYPES tt_chip  TYPE /ui2/if_pb_api_catalog_extend=>tp_t_chip.
  TYPES tt_title TYPE /ui2/if_pb_api_catalog_extend=>tp_t_langu_title.
  METHODS create_catalog IMPORTING is_catalog TYPE lcl_deployer=>ty_catalog
                                   i_package  TYPE devclass i_request TYPE trkorr
                         RAISING   cx_static_check cx_dynamic_check.
  METHODS create_app IMPORTING is_app    TYPE lcl_deployer=>ty_app
                               i_app_id  TYPE /ui2/ad_mm_app_id
                               i_tile_id TYPE /ui2/ad_mm_tile_id
                               i_icf     TYPE string
                               i_package TYPE devclass i_request TYPE trkorr
                     RAISING   cx_static_check cx_dynamic_check.
  METHODS delete_app IMPORTING i_app_id TYPE /ui2/ad_mm_app_id i_request TYPE trkorr
                     RAISING   cx_static_check cx_dynamic_check.
  METHODS delete_catalog IMPORTING i_catalog TYPE /ui2/ad_mm_cat_id i_request TYPE trkorr
                         RAISING   cx_static_check cx_dynamic_check.
  " business catalog in the customizing layer of this client: open (or create), read, write
  METHODS open_bcat IMPORTING i_page TYPE csequence RAISING cx_static_check cx_dynamic_check.
  METHODS read_bcat EXPORTING et_chip TYPE tt_chip et_title TYPE tt_title RAISING cx_static_check cx_dynamic_check.
  METHODS write_bcat IMPORTING it_chip TYPE tt_chip it_title TYPE tt_title RAISING cx_static_check cx_dynamic_check.
  METHODS calculate_app_index IMPORTING i_bsp TYPE csequence RAISING cx_static_check cx_dynamic_check.
  METHODS clear_global_caches RETURNING VALUE(rt_return) TYPE bapirettab.
  METHODS clear_user_cache IMPORTING i_user TYPE xubname RAISING cx_static_check cx_dynamic_check.
  " token in the address of the UI5 resources: browsers load them again
  METHODS delete_cache_token RAISING cx_static_check cx_dynamic_check.
ENDINTERFACE.


" role (PFCG): the role, its menu, its profile, its users. What changes something ends with a commit
INTERFACE lif_role.
  " default key: SAP's function hands these tables on to a method, which takes no other key
  TYPES tt_assignment TYPE STANDARD TABLE OF str_agrs WITH DEFAULT KEY.
  METHODS create IMPORTING i_role TYPE agr_name i_text TYPE csequence i_mark TYPE csequence i_request TYPE trkorr
                 EXPORTING e_rc TYPE i et_return TYPE bapirettab.
  METHODS delete IMPORTING i_role TYPE agr_name i_request TYPE trkorr EXPORTING e_rc TYPE i e_error TYPE char01.
  METHODS generate IMPORTING i_role TYPE agr_name i_request TYPE trkorr EXPORTING e_rc TYPE i et_return TYPE bapirettab.
  " the menu: open it (false: not changeable), change it, save it
  METHODS open_menu IMPORTING i_role TYPE agr_name EXPORTING e_open TYPE abap_bool et_return TYPE bapirettab.
  METHODS delete_node IMPORTING i_node TYPE csequence RETURNING VALUE(rt_return) TYPE bapirettab.
  METHODS calculate_node IMPORTING i_node TYPE csequence RETURNING VALUE(rt_return) TYPE bapirettab.
  METHODS add_catalog IMPORTING i_catalog TYPE csequence i_text TYPE csequence RETURNING VALUE(rt_return) TYPE bapirettab.
  METHODS add_job IMPORTING is_job TYPE lcl_deployer=>ty_job RETURNING VALUE(rt_return) TYPE bapirettab.
  METHODS record_menu IMPORTING i_request TYPE trkorr RETURNING VALUE(rt_return) TYPE bapirettab
                      RAISING   cx_static_check cx_dynamic_check.
  METHODS save_menu RETURNING VALUE(rt_return) TYPE bapirettab.
  " the saved role with its profile into the request, whether the client records roles by itself or not
  METHODS record IMPORTING i_role TYPE agr_name i_request TYPE trkorr RETURNING VALUE(rt_return) TYPE bapirettab.
  " the services PFCG calculates for a catalog node now (dark, read only)
  METHODS calculate_services IMPORTING i_url TYPE agr_url
                             EXPORTING e_rc TYPE i et_service TYPE usobhash_t et_return TYPE bapirettab.
  METHODS assign IMPORTING it_assignment TYPE tt_assignment
                 EXPORTING e_rc TYPE i e_unauthorized TYPE abap_bool e_locked TYPE abap_bool e_unknown TYPE abap_bool.
  METHODS unassign IMPORTING it_assignment TYPE tt_assignment
                   EXPORTING e_rc TYPE i e_unauthorized TYPE abap_bool e_locked TYPE abap_bool et_return TYPE bapirettab.
  " user comparison for this role only (what PFUD does): profile into the user master
  METHODS compare_users IMPORTING i_role TYPE agr_name.
ENDINTERFACE.


CLASS lcl_auth DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES lif_auth.
ENDCLASS.
CLASS lcl_auth IMPLEMENTATION.
  METHOD lif_auth~develop.
    IF i_package IS INITIAL.
      AUTHORITY-CHECK OBJECT 'S_DEVELOP'
        ID 'DEVCLASS' DUMMY
        ID 'OBJTYPE'  FIELD i_type
        ID 'OBJNAME'  DUMMY
        ID 'P_GROUP'  DUMMY
        ID 'ACTVT'    FIELD i_activity.
    ELSE.
      AUTHORITY-CHECK OBJECT 'S_DEVELOP'
        ID 'DEVCLASS' FIELD i_package
        ID 'OBJTYPE'  FIELD i_type
        ID 'OBJNAME'  DUMMY
        ID 'P_GROUP'  DUMMY
        ID 'ACTVT'    FIELD i_activity.
    ENDIF.
    r = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD lif_auth~role.
    AUTHORITY-CHECK OBJECT 'S_USER_AGR' ID 'ACT_GROUP' FIELD i_role ID 'ACTVT' FIELD i_activity.
    r = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD lif_auth~assign_role.
    AUTHORITY-CHECK OBJECT 'S_USER_SAS' ID 'ACTVT' FIELD '22' ID 'ACT_GROUP' FIELD i_role
                                        ID 'CLASS' DUMMY ID 'PROFILE' DUMMY ID 'SUBSYSTEM' DUMMY.
    r = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD lif_auth~user_comparison.
    AUTHORITY-CHECK OBJECT 'S_TCODE' ID 'TCD' FIELD 'PFUD'.
    r = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD lif_auth~user_group.
    AUTHORITY-CHECK OBJECT 'S_USER_GRP' ID 'CLASS' FIELD i_class ID 'ACTVT' FIELD i_activity.
    r = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD lif_auth~launchpad_config.
    " what /UI2/CL_WD_CFG_UTILS accepts for client-specific changes: S_WDR_ADM, or S_DEVELOP WDCC
    TRY.
        DATA(li_auth) = /ui2/cl_utils_factory=>get_auth_utils( ).
        r = xsdbool( li_auth->has_auth_wdr_adm( iv_activity = i_activity ) = abap_true
                  OR li_auth->has_auth_develop_wdcc( iv_activity = i_activity ) = abap_true ).
      CATCH cx_root.
        r = abap_false.
    ENDTRY.
  ENDMETHOD.

  METHOD lif_auth~global_caches.
    TRY.
        r = /ui2/cl_utils_factory=>get_auth_utils( )->has_auth_pb_chip( iv_chip_name = 'X-SAP-UI2*'
                                                                        iv_actvt     = '06' ).
      CATCH cx_root.
        r = abap_false.
    ENDTRY.
  ENDMETHOD.

  METHOD lif_auth~su24.
    CALL FUNCTION 'AUTHORITY_CHECK_TCODE' EXPORTING tcode = 'SU24' EXCEPTIONS OTHERS = 1.
    r = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.
ENDCLASS.


CLASS lcl_gui DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES lif_gui.
    " screen 2000: the controls at PBO, their events at PAI
    CLASS-METHODS list_output.
    CLASS-METHODS list_input.
  PRIVATE SECTION.
    CLASS-DATA go_shown TYPE REF TO lcl_gui.   " the one whose list is on screen 2000
    DATA mo_deployer TYPE REF TO lcl_deployer.
    DATA mt_column   TYPE lcl_deployer=>tt_column.
    DATA mr_list     TYPE REF TO data.
    DATA mv_title    TYPE string.
    DATA mo_dock     TYPE REF TO cl_gui_docking_container.
    DATA mo_html     TYPE REF TO cl_gui_html_viewer.
    DATA mo_salv     TYPE REF TO cl_salv_table.
    " without container: full screen (background: the spool)
    METHODS build_list IMPORTING io_parent TYPE REF TO cl_gui_container OPTIONAL.
ENDCLASS.
CLASS lcl_gui IMPLEMENTATION.
  METHOD lif_gui~in_background.
    r = sy-batch.
  ENDMETHOD.

  METHOD lif_gui~show_list.
    mo_deployer = io_deployer.
    mt_column   = it_column.
    mr_list     = REF #( ct_list ).
    mv_title    = i_title.
    t_list      = i_title.
    IF lif_gui~in_background( ).
      build_list( ).
      RETURN.
    ENDIF.
    go_shown = me.
    CALL SELECTION-SCREEN 2000.
    IF mo_dock IS BOUND.
      mo_dock->free( EXCEPTIONS OTHERS = 1 ).
    ENDIF.
    CLEAR: go_shown, mo_dock, mo_html, mo_salv, mr_list.
  ENDMETHOD.

  METHOD list_output.
    " only a frame: no execute or variant functions; the controls once per list
    DATA lt_exclude TYPE STANDARD TABLE OF sy-ucomm WITH EMPTY KEY.
    lt_exclude = VALUE #( ( 'ONLI' ) ( 'PRIN' ) ( 'SPOS' ) ( 'SJOB' ) ( 'GET' ) ( 'VDEL' ) ( 'VSHO' ) ( 'LVUV' ) ).
    CALL FUNCTION 'RS_SET_SELSCREEN_STATUS'
      EXPORTING
        p_status  = sy-pfkey
      TABLES
        p_exclude = lt_exclude.
    CLEAR t_dummy.   " the screen needs an element, but shows none
    IF go_shown IS NOT BOUND OR go_shown->mo_dock IS BOUND.
      RETURN.
    ENDIF.
    go_shown->mo_dock = NEW #( repid = sy-repid dynnr = '2000'
                               side  = cl_gui_docking_container=>dock_at_top ratio = 95 ).
    DATA(lo_split) = NEW cl_gui_splitter_container( parent = go_shown->mo_dock rows = 2 columns = 1 ).
    lo_split->set_row_height( EXPORTING id = 1 height = 60 EXCEPTIONS OTHERS = 1 ).
    go_shown->build_list( lo_split->get_container( row = 1 column = 1 ) ).
    go_shown->mo_html = NEW #( parent = lo_split->get_container( row = 2 column = 1 ) ).
    go_shown->mo_deployer->on_double_click( row = 1 ).
  ENDMETHOD.

  METHOD list_input.
    " clicks in the list reach their handlers
    cl_gui_cfw=>dispatch( ).
  ENDMETHOD.

  METHOD build_list.
    FIELD-SYMBOLS <lt_list> TYPE STANDARD TABLE.
    ASSIGN mr_list->* TO <lt_list>.
    TRY.
        IF io_parent IS BOUND.
          cl_salv_table=>factory( EXPORTING r_container  = io_parent
                                  IMPORTING r_salv_table = mo_salv
                                  CHANGING  t_table      = <lt_list> ).
        ELSE.
          cl_salv_table=>factory( IMPORTING r_salv_table = mo_salv CHANGING t_table = <lt_list> ).
        ENDIF.
        DATA(lo_columns) = mo_salv->get_columns( ).
        lo_columns->set_cell_type_column( 'CELLTYPE' ).
        lo_columns->set_color_column( 'T_COLOR' ).
        LOOP AT mt_column INTO DATA(ls_column).
          DATA(lo_column) = lo_columns->get_column( ls_column-name ).
          lo_column->set_short_text( CONV #( ls_column-title ) ).
          lo_column->set_medium_text( CONV #( ls_column-title ) ).
          lo_column->set_long_text( CONV #( ls_column-title ) ).
          lo_column->set_visible( xsdbool( ls_column-hidden = abap_false ) ).
          IF ls_column-name = 'STATUS'.
            CAST cl_salv_column_table( lo_column )->set_icon( xsdbool( io_parent IS BOUND ) ).
          ENDIF.
          IF ls_column-width > 0.
            lo_column->set_output_length( CONV #( ls_column-width ) ).
          ELSE.
            lo_columns->set_optimize( abap_true ).
          ENDIF.
        ENDLOOP.
        mo_salv->get_functions( )->set_all( abap_true ).
        mo_salv->get_display_settings( )->set_list_header( CONV #( mv_title ) ).
        SET HANDLER mo_deployer->on_double_click FOR mo_salv->get_event( ).
        SET HANDLER mo_deployer->on_link_click FOR mo_salv->get_event( ).
        mo_salv->display( ).
      CATCH cx_salv_msg cx_salv_not_found cx_salv_data_error INTO DATA(lx_salv).
        MESSAGE lx_salv TYPE 'I'.
    ENDTRY.
  ENDMETHOD.

  METHOD lif_gui~show_details.
    TYPES ty_raw TYPE x LENGTH 255.
    DATA lt_raw TYPE STANDARD TABLE OF ty_raw WITH EMPTY KEY.
    DATA lv_url TYPE c LENGTH 250.
    IF mo_html IS NOT BOUND.
      RETURN.
    ENDIF.
    DATA(lv_html) = cl_abap_codepage=>convert_to(
      `<html><head><meta charset="utf-8"></head><body style="font-family:Arial,sans-serif;font-size:10pt">` &&
      i_html && `</body></html>` ).
    DATA(lv_size) = xstrlen( lv_html ).
    DATA(lv_off) = 0.
    WHILE lv_off < lv_size.
      DATA(lv_len) = nmin( val1 = 255 val2 = lv_size - lv_off ).
      APPEND lv_html+lv_off(lv_len) TO lt_raw.
      lv_off += 255.
    ENDWHILE.
    mo_html->load_data( EXPORTING type = 'text' subtype = 'html' size = lv_size
                        IMPORTING assigned_url = lv_url
                        CHANGING  data_table   = lt_raw
                        EXCEPTIONS OTHERS      = 1 ).
    IF sy-subrc = 0.
      mo_html->show_url( EXPORTING url = lv_url EXCEPTIONS OTHERS = 1 ).
    ENDIF.
  ENDMETHOD.

  METHOD lif_gui~open_su24.
    CALL FUNCTION 'SU2X_MAINTAIN_SINGLE'
      EXPORTING
        i_name      = i_name
        i_type      = i_type
        i_table_set = 'C'
      EXCEPTIONS
        OTHERS      = 1.
    r = xsdbool( sy-subrc = 0 ).
  ENDMETHOD.

  METHOD lif_gui~message.
    MESSAGE i_text TYPE 'S' DISPLAY LIKE 'E'.
  ENDMETHOD.
ENDCLASS.


CLASS lcl_su24 DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES lif_su24.
ENDCLASS.
CLASS lcl_su24 IMPLEMENTATION.
  METHOD lif_su24~write.
    DATA(lo_api) = NEW cl_su2x_api( id_silent = abap_true id_trkorr_su24 = space ).
    " replace: IR_X/IR_T hold the complete target state, all stored entries included. The merge mode
    " drops an application whose check flags stay the same (only default values change)
    lo_api->su24_set_data_buf( it_appl      = VALUE #( ( name = i_name type = i_type ) )
                               ir_t_usobx_c = ir_x
                               ir_t_usobt_c = ir_t
                               id_chg_mode  = 'R' ).
    e_rc = lo_api->su2x_write_buffer_to_db( EXPORTING id_area = 'SU24'
                                            IMPORTING et_log  = et_log ).
    COMMIT WORK.
  ENDMETHOD.

  METHOD lif_su24~delete.
    rt_log = NEW cl_su2x_api( id_silent = abap_true id_trkorr_su24 = space
                            )->su2x_delete_appl_su24( VALUE #( name = i_name type = i_type ) ).
    COMMIT WORK.
  ENDMETHOD.

  METHOD lif_su24~record.
    DATA(lt_objects) = VALUE tredt_objects( ( pgmid = 'R3TR' object = 'SUSK' obj_name = i_susk ) ).
    " commits itself
    CALL FUNCTION 'CTS_WBO_API_INSERT_OBJECTS'
      EXPORTING
        recording_entries = VALUE cts_recording_entries( )
        trkorr            = i_request
      IMPORTING
        messages          = rt_messages
      CHANGING
        ct_ko200          = lt_objects.
  ENDMETHOD.
ENDCLASS.


CLASS lcl_launchpad DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES lif_launchpad.
  PRIVATE SECTION.
    DATA mi_bcat TYPE REF TO /ui2/if_pb_api_catalog_extend.
ENDCLASS.
CLASS lcl_launchpad IMPLEMENTATION.
  METHOD lif_launchpad~create_catalog.
    " via the factory: only it sets the buffer mode in which the writer takes the package
    DATA(lo_writer) = cl_sui_tm_api_factory=>get_cat_writer_instance( ).
    lo_writer->clear_buffer( ).
    lo_writer->add_new_catalog( VALUE #( id          = is_catalog-id
                                         type        = 'CAT'
                                         title_table = VALUE #( FOR ls_title IN is_catalog-titles
                                                                ( langu = ls_title-langu
                                                                  title = ls_title-title ) ) ) ).
    lo_writer->write_to_database( iv_package                  = i_package
                                  iv_transport                = i_request
                                  iv_transport_selection_mode = 'NO_TRANSPORT_SELECTION'
                                  iv_do_data_base_commit      = abap_true ).
  ENDMETHOD.

  METHOD lif_launchpad~create_app.
    DATA(lo_writer) = cl_sui_tm_api_factory=>get_writer_instance( ).
    lo_writer->clear_buffer( ).
    lo_writer->add_new_app_ui5(
      iv_app_id   = i_app_id
      is_app_data = VALUE #( cat_id              = is_app-catalog
                             sem_obj             = is_app-semantic_object
                             sem_act             = is_app-action
                             ui5_app_id          = is_app-ui5_app_id
                             icf_path            = i_icf
                             form_factor_desktop = abap_true
                             form_factor_tablet  = abap_true
                             add_params_allowed  = 'A' )
      it_tile     = VALUE #( ( tile_id      = i_tile_id
                               default_tile = abap_true
                               tile_type    = 'S'
                               text_table   = VALUE #( FOR ls_text IN is_app-texts
                                                       ( langu         = ls_text-langu
                                                         tile_title    = ls_text-title
                                                         tile_subtitle = ls_text-subtitle ) ) ) ) ).
    lo_writer->write_to_database( iv_package                  = i_package
                                  iv_transport                = i_request
                                  iv_transport_selection_mode = 'NO_TRANSPORT_SELECTION'
                                  iv_do_data_base_commit      = abap_true ).
  ENDMETHOD.

  METHOD lif_launchpad~delete_app.
    DATA(lo_app) = cl_sui_tm_api_factory=>get_modifier_instance( ).
    lo_app->clear_buffer( ).
    lo_app->delete_app( VALUE #( app_id = i_app_id ) ).
    lo_app->write_to_database( iv_package                  = cl_sui_tm_api_factory=>get_package( iv_app_id = i_app_id )
                               iv_transport                = i_request
                               iv_transport_selection_mode = 'NO_TRANSPORT_SELECTION'
                               iv_do_data_base_commit      = abap_true ).
  ENDMETHOD.

  METHOD lif_launchpad~delete_catalog.
    DATA(lo_catalog) = cl_sui_tm_api_factory=>get_cat_modifier_instance( ).
    lo_catalog->clear_buffer( ).
    lo_catalog->delete_catalog( VALUE #( id = i_catalog ) ).
    lo_catalog->write_to_database( iv_package                  = cl_sui_tm_api_factory=>get_package( iv_cat_id = i_catalog )
                                   iv_transport                = i_request
                                   iv_transport_selection_mode = 'NO_TRANSPORT_SELECTION'
                                   iv_do_data_base_commit      = abap_true ).
  ENDMETHOD.

  METHOD lif_launchpad~open_bcat.
    mi_bcat = NEW /ui2/cl_pb_api_catalog_pub( i_catalog_id = i_page i_is_read_only = abap_false ).
  ENDMETHOD.

  METHOD lif_launchpad~read_bcat.
    mi_bcat->get_chips_cust( IMPORTING et_chip = et_chip et_langu_title = et_title ).
  ENDMETHOD.

  METHOD lif_launchpad~write_bcat.
    mi_bcat->modify_cust( it_chip = it_chip it_langu_title = it_title iv_transport_enabled = abap_false ).
    COMMIT WORK.
  ENDMETHOD.

  METHOD lif_launchpad~calculate_app_index.
    SUBMIT /ui5/app_index_calculate WITH p_all = abap_false WITH p_repo = i_bsp
      EXPORTING LIST TO MEMORY AND RETURN.
    CALL FUNCTION 'LIST_FREE_MEMORY'.
  ENDMETHOD.

  METHOD lif_launchpad~clear_global_caches.
    FREE MEMORY ID '/UI2/INVALIDATE_GLOBAL_CACHES'.
    SUBMIT /ui2/invalidate_global_caches WITH gv_test = abap_false
                                         WITH gv_exe  = abap_true
                                         EXPORTING LIST TO MEMORY AND RETURN.
    CALL FUNCTION 'LIST_FREE_MEMORY'.
    IMPORT msg = rt_return FROM MEMORY ID '/UI2/INVALIDATE_GLOBAL_CACHES'.
    FREE MEMORY ID '/UI2/INVALIDATE_GLOBAL_CACHES'.
  ENDMETHOD.

  METHOD lif_launchpad~clear_user_cache.
    CALL METHOD ('/UI2/CL_CACHE_MANAGER')=>('INVALIDATE_CACHE')
      EXPORTING iv_all_users = abap_false iv_user = i_user.
  ENDMETHOD.

  METHOD lif_launchpad~delete_cache_token.
    cl_bsp_server_side_cookie=>delete_server_cookie( name                  = `UI2_FLP_CACHEBUSTERTOKEN_UI5`
                                                     application_name      = `FLP_HTTP_HANDLER`
                                                     application_namespace = `/UI2`
                                                     username              = `USER_INDEPENDENT`
                                                     session_id            = `NONE` ).
    COMMIT WORK.
  ENDMETHOD.
ENDCLASS.


CLASS lcl_role DEFINITION FINAL.
  PUBLIC SECTION.
    INTERFACES lif_role.
  PRIVATE SECTION.
    DATA mo_menu TYPE REF TO cl_pfcg_menu_modify.
ENDCLASS.
CLASS lcl_role IMPLEMENTATION.
  METHOD lif_role~create.
    CALL FUNCTION 'PRGN_RFC_CREATE_AGR_MULTIPLE'
      EXPORTING
        activity_group      = i_role
        activity_group_text = CONV agr_title( i_text )
        comment_text_line_1 = CONV agr_title( i_mark )
        no_dialog           = abap_true
        request             = i_request
      TABLES
        return              = et_return
      EXCEPTIONS
        OTHERS              = 1.
    e_rc = sy-subrc.
    CHECK e_rc = 0.
    COMMIT WORK.
  ENDMETHOD.

  METHOD lif_role~delete.
    CALL FUNCTION 'PRGN_ACTIVITY_GROUP_DELETE'
      EXPORTING
        activity_group = i_role
        show_dialog    = abap_false
        request        = i_request
      IMPORTING
        error_flag     = e_error
      EXCEPTIONS
        OTHERS         = 1.
    e_rc = sy-subrc.
    COMMIT WORK.
  ENDMETHOD.

  METHOD lif_role~generate.
    CALL FUNCTION 'PRGN_AUTO_GENERATE_PROFILE_NEW'
      EXPORTING
        activity_group              = i_role
        no_dialog                   = abap_true
        rebuild_auth_data           = 'M'
        org_levels_with_star        = abap_false
        fill_empty_fields_with_star = abap_false
        generate_profile            = abap_true
        request                     = i_request
      TABLES
        return                      = et_return
      EXCEPTIONS
        OTHERS                      = 1.
    e_rc = sy-subrc.
    COMMIT WORK.
  ENDMETHOD.

  METHOD lif_role~open_menu.
    CLEAR mo_menu.
    cl_pfcg_menu_modify=>retrieve_for_update( EXPORTING iv_role   = i_role
                                              IMPORTING er_role   = mo_menu
                                                        et_return = et_return ).
    e_open = xsdbool( mo_menu IS BOUND ).
  ENDMETHOD.

  METHOD lif_role~delete_node.
    mo_menu->menu_delete_node( EXPORTING iv_object_id = CONV #( i_node )
                               IMPORTING et_return    = rt_return ).
  ENDMETHOD.

  METHOD lif_role~calculate_node.
    mo_menu->update_appl_for_group( EXPORTING iv_object_id      = CONV #( i_node )
                                              iv_calculate_apps = abap_true
                                    IMPORTING et_return         = rt_return ).
  ENDMETHOD.

  METHOD lif_role~add_catalog.
    mo_menu->menu_add_application_group(
      EXPORTING iv_node_text      = CONV #( i_text )
                iv_url_type       = 'CAT_PROVIDER'
                iv_url            = CONV #( |X-SAP-UI2-CATALOGPAGE:{ i_catalog }?AUTH_DEFAULTS=X&DEST_FES=| )
                iv_calculate_apps = abap_true
      IMPORTING et_return         = rt_return ).
  ENDMETHOD.

  METHOD lif_role~add_job.
    " as application of the menu (TADIR service R3TR SAJC): PFCG adds S_START and the SU24 values in
    " the merge. One by one: MENU_ADD_SERVICE_LIST has no code (checked on 2023)
    mo_menu->menu_add_service(
      EXPORTING iv_first_node_in_folder = space
                iv_node_text            = CONV #( |Application job { is_job-name }| )
                is_service              = VALUE #( name = is_job-hash type = 'HT' pgmid = 'R3TR'
                                                   object = 'SAJC' obj_name = is_job-name )
      IMPORTING et_return               = rt_return ).
  ENDMETHOD.

  METHOD lif_role~record_menu.
    DATA(lv_request) = i_request.
    TRY.
        mo_menu->role_add_to_request( EXPORTING iv_no_dialog = abap_true
                                      IMPORTING et_return    = rt_return
                                      CHANGING  cv_request   = lv_request ).
      CATCH cx_pfcg_role_scc4 ##NO_HANDLER.
        " the client setting does not apply to roles (PRGN_CUST, CLIENT_SET_FOR_ROLES): RECORD does it
    ENDTRY.
  ENDMETHOD.

  METHOD lif_role~record.
    " records into the request also where the client setting does not apply to roles, unlike the functions
    " that change the role
    DATA(lv_request) = i_request.
    CALL FUNCTION 'PRGN_ACTIVITY_GROUP_TRANSPORT'
      EXPORTING
        activity_group = i_role
        with_profiles  = abap_true
        no_dialog      = abap_true
      IMPORTING
        return         = rt_return
      CHANGING
        request        = lv_request
      EXCEPTIONS
        OTHERS         = 1.
    IF sy-subrc <> 0 AND NOT line_exists( rt_return[ type = 'E' ] ).
      MESSAGE ID sy-msgid TYPE 'E' NUMBER sy-msgno WITH sy-msgv1 sy-msgv2 sy-msgv3 sy-msgv4 INTO DATA(lv_text).
      APPEND VALUE #( type = 'E' message = lv_text ) TO rt_return.
    ENDIF.
    COMMIT WORK.
  ENDMETHOD.

  METHOD lif_role~save_menu.
    cl_pfcg_menu_modify=>save( IMPORTING et_return = rt_return ).
    COMMIT WORK.
  ENDMETHOD.

  METHOD lif_role~calculate_services.
    " the function CL_PFCG_MENU_MODIFY calls
    CALL FUNCTION 'PRGN_START_APP_GROUP_DETAIL'
      EXPORTING
        iv_url_type = 'CAT_PROVIDER'
        iv_url      = i_url
        iv_mode     = 'D'
      IMPORTING
        et_appl     = et_service
        et_return   = et_return
      EXCEPTIONS
        OTHERS      = 1.
    e_rc = sy-subrc.
  ENDMETHOD.

  METHOD lif_role~assign.
    DATA(lt_add) = it_assignment.
    DATA lt_unauthorized TYPE lif_role=>tt_assignment.
    DATA lt_enqueued     TYPE lif_role=>tt_assignment.
    DATA lt_not_existing TYPE lif_role=>tt_assignment.
    CALL FUNCTION 'PRGN_RFC_ADD_USERS'
      EXPORTING
        show_error_messages       = abap_false
      TABLES
        add_users_to_actgroups    = lt_add
        not_authorized            = lt_unauthorized
        enqueued                  = lt_enqueued
        not_existing              = lt_not_existing
      EXCEPTIONS
        central_user_maint_active = 1
        OTHERS                    = 2.
    e_rc = sy-subrc.
    COMMIT WORK.
    e_unauthorized = xsdbool( lt_unauthorized IS NOT INITIAL ).
    e_locked       = xsdbool( lt_enqueued IS NOT INITIAL ).
    e_unknown      = xsdbool( lt_not_existing IS NOT INITIAL ).
  ENDMETHOD.

  METHOD lif_role~unassign.
    DATA(lt_delete) = it_assignment.
    DATA lt_unauthorized TYPE lif_role=>tt_assignment.
    DATA lt_enqueued     TYPE lif_role=>tt_assignment.
    DATA lt_not_existing TYPE lif_role=>tt_assignment.
    CALL FUNCTION 'PRGN_USER_ASSIGNMENT_CHANGE'
      EXPORTING
        show_error_messages         = abap_false
      TABLES
        delete_users_from_actgroups = lt_delete
        not_authorized              = lt_unauthorized
        enqueued                    = lt_enqueued
        not_existing                = lt_not_existing
        it_bapiret2                 = et_return
      EXCEPTIONS
        OTHERS                      = 1.
    e_rc = sy-subrc.
    COMMIT WORK.
    e_unauthorized = xsdbool( lt_unauthorized IS NOT INITIAL ).
    e_locked       = xsdbool( lt_enqueued IS NOT INITIAL ).
  ENDMETHOD.

  METHOD lif_role~compare_users.
    SUBMIT rhautupd_new WITH s_agr    = i_role
                        WITH sr_prof  = abap_true
                        WITH sr_comp  = abap_true
                        WITH hr_mode  = abap_false
                        WITH show_err = abap_false
                        EXPORTING LIST TO MEMORY AND RETURN.
    CALL FUNCTION 'LIST_FREE_MEMORY'.
  ENDMETHOD.
ENDCLASS.


CLASS lcl_deployer IMPLEMENTATION.
  METHOD constructor.
    mi_auth      = NEW lcl_auth( ).
    mi_gui       = NEW lcl_gui( ).
    mi_su24      = NEW lcl_su24( ).
    mi_launchpad = NEW lcl_launchpad( ).
    mi_role      = NEW lcl_role( ).
  ENDMETHOD.


  METHOD run.
    IF p_cache = abap_true.
      " cache-only run of a caller that executed launchpad findings one by one (P_NOCACH)
      clear_lp_cache( i_always = abap_true ).
      EXPORT rows = mt_rows TO MEMORY ID c_memory_id.
      IF p_nodisp = abap_false.
        display( ).
      ENDIF.
      RETURN.
    ENDIF.
    read_input( ).
    IF mv_error IS NOT INITIAL.
      add( i_category = 'CONTENT_ERROR' i_object = 'PROG' i_name = sy-repid i_info = mv_error ).
    ELSEIF p_uninst = abap_true.
      " reverse order: the assignment and the role (it lists the catalog) before the content
      step( i_step = c_usr i_selected = p_susr ).
      step( i_step = c_bas i_selected = p_sbas ).
      step( i_step = c_dev i_selected = p_sdev ).
    ELSE.
      " step by step: each step checks what the earlier steps of this run have created
      step( i_step = c_dev i_selected = p_sdev ).
      step( i_step = c_bas i_selected = p_sbas ).
      step( i_step = c_usr i_selected = p_susr ).
    ENDIF.
    IF p_nocach = abap_false.
      clear_lp_cache( ).
    ENDIF.
    IF p_item IS NOT INITIAL.
      " the executed finding; NO_AUTH says why a step did not run
      " LP_CACHE stays: without P_NOCACH this call cleared the caches, FAILED says if only partly
      DELETE mt_rows WHERE category <> 'NO_AUTH' AND category <> 'LP_CACHE'
                       AND ( action IS INITIAL OR result IS INITIAL ).
    ENDIF.
    EXPORT rows = mt_rows TO MEMORY ID c_memory_id.
    IF p_nodisp = abap_false.
      display( ).
    ENDIF.
  ENDMETHOD.


  METHOD step.
    " detect what the step lacks, then execute it: every finding with an action, or only P_ITEM;
    " a test run says what it would do
    CHECK i_selected = abap_true.
    mv_step = SWITCH #( i_step WHEN c_dev THEN 'DEV' WHEN c_bas THEN 'BAS' WHEN c_usr THEN 'USR' ).
    DATA(lv_missing) = missing_auth( i_step ).
    IF lv_missing IS NOT INITIAL.
      add( i_category = 'NO_AUTH' i_object = 'USER' i_name = sy-uname i_follow = abap_true
           i_info = |Step { i_step } skipped - no authorization: { lv_missing }| ).
      RETURN.
    ENDIF.
    DATA(lv_from) = lines( mt_rows ) + 1.
    CASE i_step.
      WHEN c_dev.
        IF p_uninst = abap_true. detect_uninstall( ). ELSE. detect( ). ENDIF.
      WHEN c_bas.
        IF p_uninst = abap_true. detect_uninstall_basis( ). ELSE. detect_basis( ). ENDIF.
      WHEN c_usr.
        IF p_uninst = abap_true. detect_uninstall_user( ). ELSE. detect_user( ). ENDIF.
    ENDCASE.
    LOOP AT mt_rows ASSIGNING FIELD-SYMBOL(<ls_row>) FROM lv_from WHERE action IS NOT INITIAL.
      IF p_item IS NOT INITIAL AND condense( p_item ) <> |{ <ls_row>-category } { <ls_row>-object } { <ls_row>-obj_name }|.
        CONTINUE.
      ENDIF.
      execute( EXPORTING i_test = p_test CHANGING cs_row = <ls_row> ).
    ENDLOOP.
  ENDMETHOD.


  METHOD missing_auth.
    " the authorizations SAP's APIs check (see header); empty = all there
    DATA lt_missing TYPE string_table.
    CASE i_step.
      WHEN c_dev.
        DATA(lv_act) = CONV activ_auth( COND #( WHEN p_uninst = abap_true THEN '06' ELSE '01' ) ).
        " uninstall: the objects keep their package - checked for any package
        DATA(lv_package) = COND devclass( WHEN p_uninst = abap_false THEN p_facnac ).
        DATA(lv_in) = COND string( WHEN lv_package IS NOT INITIAL THEN | in { lv_package }| ).
        IF mi_auth->develop( i_type = 'UIAC' i_activity = lv_act i_package = lv_package ) = abap_false.
          APPEND |S_DEVELOP UIAC{ lv_in } activity { lv_act }| TO lt_missing.
        ENDIF.
        IF mi_auth->develop( i_type = 'UIAD' i_activity = lv_act i_package = lv_package ) = abap_false.
          APPEND |S_DEVELOP UIAD{ lv_in } activity { lv_act }| TO lt_missing.
        ENDIF.
        " apps (target mappings and tiles) are launchpad configuration: SAP's API checks S_WDR_ADM 02 when it
        " deletes one - uninstall deletes the catalog with its apps, so check before anything is deleted
        IF ( p_uninst = abap_true OR p_semobj IS NOT INITIAL OR p_json IS NOT INITIAL )
           AND mi_auth->launchpad_config( '02' ) = abap_false.
          APPEND `S_WDR_ADM activity 02 (or S_DEVELOP WDCC activity 02) for the launchpad apps` TO lt_missing.
        ENDIF.
        IF p_start = abap_true OR p_json IS NOT INITIAL.
          lv_act = COND #( WHEN p_uninst = abap_true THEN '06' ELSE '02' ).
          IF mi_auth->develop( i_type = 'SUSK' i_activity = lv_act i_package = '' ) = abap_false.
            APPEND |S_DEVELOP SUSK activity { lv_act }| TO lt_missing.
          ENDIF.
        ENDIF.
      WHEN c_bas.
        " business catalog: client-specific launchpad customizing (a Web Dynpro configuration of the
        " page builder) - the page builder API checks nothing, so the check SAP's launchpad tools make
        " for client-specific changes: S_WDR_ADM change, or S_DEVELOP WDCC change (/UI2/CL_WD_CFG_UTILS)
        IF p_bcat IS NOT INITIAL.
          " change (02) and display (03): the page builder reads the catalog before it changes it
          IF mi_auth->launchpad_config( '02' ) = abap_false OR mi_auth->launchpad_config( '03' ) = abap_false.
            APPEND |S_WDR_ADM activity 02 and 03 (or S_DEVELOP WDCC activity 02 and 03) for business catalog { p_bcat }|
                   TO lt_missing.
          ENDIF.
        ENDIF.
        CHECK p_role IS NOT INITIAL.
        DATA lt_acts TYPE STANDARD TABLE OF activ_auth WITH EMPTY KEY.
        IF p_uninst = abap_true AND p_part = abap_false.
          lt_acts = VALUE #( ( '06' ) ).
        ELSE.
          lt_acts = VALUE #( ( '02' ) ( '64' ) ).
          SELECT SINGLE @abap_true FROM agr_define WHERE agr_name = @p_role INTO @DATA(lv_exists).
          IF lv_exists = abap_false AND p_newrol = abap_true AND p_uninst = abap_false.
            INSERT '01' INTO lt_acts INDEX 1.
          ENDIF.
        ENDIF.
        IF p_rltrk IS NOT INITIAL.
          APPEND '21' TO lt_acts.
        ENDIF.
        LOOP AT lt_acts INTO DATA(lv_role_act).
          IF mi_auth->role( i_role = p_role i_activity = lv_role_act ) = abap_false.
            APPEND |S_USER_AGR { p_role } activity { lv_role_act }| TO lt_missing.
          ENDIF.
        ENDLOOP.
      WHEN c_usr.
        CHECK p_role IS NOT INITIAL.
        " PRGN_RFC_ADD_USERS checks S_USER_SAS without reporting it; the user comparison (RHAUTUPD_NEW)
        " checks the transaction PFUD
        IF mi_auth->assign_role( p_role ) = abap_false.
          APPEND |S_USER_SAS { p_role } activity 22| TO lt_missing.
        ENDIF.
        IF mi_auth->user_comparison( ) = abap_false.
          APPEND `S_TCODE PFUD (user comparison)` TO lt_missing.
        ENDIF.
        IF mi_auth->role( i_role = p_role i_activity = '22' ) = abap_false.
          APPEND |S_USER_AGR { p_role } activity 22| TO lt_missing.
        ENDIF.
        DATA(lv_user) = COND xubname( WHEN p_user IS INITIAL THEN sy-uname ELSE p_user ).
        SELECT SINGLE class FROM usr02 WHERE bname = @lv_user INTO @DATA(lv_class).
        IF mi_auth->user_group( i_class = lv_class i_activity = '22' ) = abap_false
        AND mi_auth->user_group( i_class = lv_class i_activity = '02' ) = abap_false.
          APPEND |S_USER_GRP user group '{ lv_class }' activity 22| TO lt_missing.
        ENDIF.
    ENDCASE.
    r = concat_lines_of( table = lt_missing sep = `, ` ).
  ENDMETHOD.


  METHOD read_input.
    " JSON of a calling program, else the screen (one service binding or job catalog)
    IF p_json IS NOT INITIAL.
      " DESERIALIZE raises nothing for broken JSON (cut off, no JSON) and returns empty content
      mv_error = json_error( p_json ).
      IF mv_error IS NOT INITIAL.
        RETURN.
      ENDIF.
      TRY.
          /ui2/cl_json=>deserialize( EXPORTING json        = p_json
                                               pretty_name = /ui2/cl_json=>pretty_mode-camel_case
                                     CHANGING  data        = ms_content ).
        CATCH cx_root INTO DATA(lx_json).
          mv_error = |P_JSON is no valid JSON: { lx_json->get_text( ) }|.
      ENDTRY.
      RETURN.
    ENDIF.
    IF p_srvb IS INITIAL AND p_jobc IS INITIAL AND p_cat IS INITIAL.
      mv_error = `Enter a service binding, an application job catalog or a technical catalog`.
      RETURN.
    ENDIF.
    DATA(lv_langu) = CONV string( sy-langu ).
    IF p_cat IS NOT INITIAL.
      APPEND VALUE #( id     = to_upper( condense( p_cat ) )
                      titles = VALUE #( ( langu = lv_langu
                                          title = COND #( WHEN p_cattl IS NOT INITIAL THEN condense( p_cattl )
                                                          ELSE to_upper( condense( p_cat ) ) ) ) ) )
             TO ms_content-catalogs.
    ENDIF.
    IF p_srvb IS NOT INITIAL AND p_semobj IS NOT INITIAL.
      APPEND VALUE #( catalog         = to_upper( condense( p_cat ) )
                      semantic_object = condense( p_semobj )
                      action          = condense( p_action )
                      ui5_app_id      = condense( p_ui5id )
                      bsp             = to_upper( condense( p_bsp ) )
                      texts           = VALUE #( ( langu = lv_langu title = condense( p_title )
                                                   subtitle = condense( p_subtl ) ) ) ) TO ms_content-apps.
    ENDIF.
    IF p_start = abap_true.
      IF p_srvb IS NOT INITIAL.
        " the service group of an OData V4 service binding has the name of the binding
        APPEND VALUE #( object = `G4BA` name = to_upper( condense( p_srvb ) )
                        authorizations = VALUE #( ( object = `S_START` okflag = `X` ) ) ) TO ms_content-su24.
      ENDIF.
      IF p_jobc IS NOT INITIAL.
        APPEND VALUE #( object = `SAJC` name = to_upper( condense( p_jobc ) )
                        authorizations = VALUE #( ( object = `S_START` okflag = `X` ) ) ) TO ms_content-su24.
      ENDIF.
    ENDIF.
  ENDMETHOD.


  METHOD json_error.
    DATA(lv_root) = ``.
    TRY.
        DATA(lo_reader) = cl_sxml_string_reader=>create( cl_abap_codepage=>convert_to( i_json ) ).
        " the parser reports an error only where it is: read to the end
        DO.
          DATA(lo_node) = lo_reader->read_next_node( ).
          IF lo_node IS INITIAL.
            EXIT.
          ENDIF.
          IF lv_root IS INITIAL AND lo_node->type = if_sxml_node=>co_nt_element_open.
            lv_root = CAST if_sxml_open_element( lo_node )->qname-name.
          ENDIF.
        ENDDO.
      CATCH cx_root INTO DATA(lx_json).
        r = |P_JSON is no valid JSON: { lx_json->get_text( ) }|.
        RETURN.
    ENDTRY.
    IF lv_root <> `object`.
      r = `P_JSON is no valid JSON: an object is expected`.
    ENDIF.
  ENDMETHOD.


  METHOD detect.
    " step Developer: what the content defines but the system lacks
    IF ( ms_content-catalogs IS NOT INITIAL OR ms_content-apps IS NOT INITIAL ) AND p_facnac IS INITIAL.
      add( i_category = 'CONTENT_ERROR' i_object = 'DEVC' i_name = `P_FACNAC`
           i_info = `Enter the package for launchpad content (Standard ABAP, not in a repository)` ).
      RETURN.
    ENDIF.
    LOOP AT ms_content-catalogs INTO DATA(ls_catalog).
      SELECT SINGLE id FROM sui_tm_mm_cat WHERE id = @ls_catalog-id INTO @DATA(lv_catalog).
      IF sy-subrc <> 0 AND p_newcat = abap_false.
        add( i_category = 'CAT_MISSING' i_object = 'UIAC' i_name = ls_catalog-id
             i_info = `Technical launchpad catalog missing - not created (option "create if missing" is off)` ).
      ELSEIF sy-subrc <> 0.
        add( i_category = 'LP_CATALOG' i_object = 'UIAC' i_name = ls_catalog-id
             i_info = `Technical launchpad catalog missing`
             i_action = `Create (launchpad API)` ).
      ELSE.
        DATA(lv_broken) = catalog_references( i_catalog = ls_catalog-id i_broken = abap_true ).
        IF lv_broken IS NOT INITIAL.
          add( i_category = 'LP_BROKEN_REF' i_object = 'UIAC' i_name = ls_catalog-id i_follow = abap_true
               i_info = |Business catalog(s) point to apps of { ls_catalog-id } that no longer exist: { lv_broken } | &&
                        |- add the apps there again (Launchpad Content Manager), then regenerate the roles| ).
        ENDIF.
      ENDIF.
      CLEAR lv_catalog.
    ENDLOOP.
    LOOP AT ms_content-apps INTO DATA(ls_app).
      DATA(lv_name) = |{ ls_app-semantic_object }-{ ls_app-action }|.
      SELECT SINGLE app_id FROM sui_tm_mm_app
        WHERE cat_id = @ls_app-catalog AND sem_obj = @ls_app-semantic_object AND sem_act = @ls_app-action
        INTO @DATA(lv_app_id).
      IF sy-subrc = 0.
        CLEAR lv_app_id.
        CONTINUE.
      ENDIF.
      IF tadir_exists( i_object = 'WAPA' i_name = ls_app-bsp ) = abap_false.
        " a wrong name in the input, or the BSP comes later (also in the same installation of a caller)
        add( i_category = 'LP_APP_WAITING' i_object = 'UIAD' i_name = lv_name i_follow = abap_true
             i_info = |BSP application { ls_app-bsp } not found, app not created: check the name, or deploy the | &&
                      |UI5 application and run again| ).
        CONTINUE.
      ENDIF.
      SELECT SINGLE @abap_true FROM sui_tm_mm_cat WHERE id = @ls_app-catalog INTO @DATA(lv_cat_exists).
      IF sy-subrc <> 0 AND NOT line_exists( ms_content-catalogs[ id = ls_app-catalog ] ).
        add( i_category = 'CONTENT_ERROR' i_object = 'UIAD' i_name = lv_name
             i_info = |Catalog { ls_app-catalog } of app { ls_app-ui5_app_id } is missing and has no title - not created| ).
        CONTINUE.
      ELSEIF sy-subrc <> 0 AND p_newcat = abap_false.
        CONTINUE.   " CAT_MISSING says it
      ENDIF.
      CLEAR lv_cat_exists.
      add( i_category = 'LP_APP' i_object = 'UIAD' i_name = lv_name
           i_info = |Launchpad app missing: { ls_app-ui5_app_id } (BSP { ls_app-bsp }) in catalog { ls_app-catalog }|
           i_action = `Create (launchpad API)` ).
    ENDLOOP.
    LOOP AT ms_content-su24 INTO DATA(ls_su24).
      DATA(lv_object) = CONV trobjtype( ls_su24-object ).
      CHECK tadir_exists( i_object = lv_object i_name = ls_su24-name ) = abap_true.
      SELECT SINGLE name, type FROM usobhash
        WHERE pgmid = 'R3TR' AND object = @lv_object AND obj_name = @ls_su24-name
        INTO @DATA(ls_hash).
      IF sy-subrc <> 0.
        add( i_category = 'SU24_WAITING' i_object = lv_object i_name = ls_su24-name i_follow = abap_true
             i_info = `Not registered for SU24 yet (no USOBHASH): activate the service binding, then run again` ).
        CONTINUE.
      ENDIF.
      SELECT SINGLE @abap_true FROM usobx_c WHERE name = @ls_hash-name AND type = @ls_hash-type
        INTO @DATA(lv_exists).
      IF lv_exists = abap_false.
        add( i_category = 'SU24_MISSING' i_object = lv_object i_name = ls_su24-name
             i_info = |No SU24 default values (hash { ls_hash-name }); { lines( ls_su24-authorizations ) } | &&
                      |authorization object(s) defined|
             i_action = `Create SU24 values (SU24 API)` ).
      ELSE.
        " only what is missing is added; objects, values and check indicators of the customer stay
        su24_merge( EXPORTING is_su24 = ls_su24 i_name = ls_hash-name i_type = ls_hash-type
                    IMPORTING et_add  = DATA(lt_add)
                              et_hint = DATA(lt_hint) ).
        IF lt_add IS NOT INITIAL.
          add( i_category = 'SU24_UPDATE' i_object = lv_object i_name = ls_su24-name
               i_info = |SU24 lacks default values of the input: { concat_lines_of( table = lt_add sep = `, ` ) }|
               i_action = `Add missing SU24 values (SU24 API)` ).
        ELSEIF su24_unrecorded( i_object = lv_object i_name = ls_su24-name
                                i_hash = ls_hash-name i_type = ls_hash-type ) = abap_true.
          add( i_category = 'SU24_UPDATE' i_object = lv_object i_name = ls_su24-name
               i_info = `SU24 values complete, but their last change is in no request: they do not reach the next system`
               i_action = `Record the SU24 values in P_TRKORR (CTS API), no value changes` ).
        ENDIF.
        IF lt_hint IS NOT INITIAL.
          " the row holds 255 characters: the first values by name, the rest as a number
          DATA(lv_list) = ``.
          LOOP AT lt_hint INTO DATA(lv_hint).
            IF lv_list IS NOT INITIAL AND strlen( lv_list ) + strlen( lv_hint ) > 88.
              lv_list = |{ lv_list } and { lines( lt_hint ) - sy-tabix + 1 } more|.
              EXIT.
            ENDIF.
            lv_list = |{ lv_list }{ COND string( WHEN lv_list IS NOT INITIAL THEN `, ` ) }{ lv_hint }|.
          ENDLOOP.
          add( i_category = 'SU24_DIFFERS' i_object = lv_object i_name = ls_su24-name i_follow = abap_true
               i_info = |Check in SU24: { lv_list } - not in the input, not changed. Yours, or left from an | &&
                        |earlier version: then remove it before the role is merged| &&
                        COND string( WHEN p_nodisp = abap_false THEN ` (double-click opens SU24)` ) ).
        ENDIF.
      ENDIF.
      CLEAR: lv_exists, ls_hash.
    ENDLOOP.
  ENDMETHOD.


  METHOD detect_uninstall.
    " step Developer, uninstall: what exists of the content - apps and SU24 values first, the catalogs last
    LOOP AT ms_content-apps INTO DATA(ls_app).
      SELECT SINGLE app_id FROM sui_tm_mm_app
        WHERE cat_id = @ls_app-catalog AND sem_obj = @ls_app-semantic_object AND sem_act = @ls_app-action
        INTO @DATA(lv_app_id).
      IF sy-subrc = 0.
        add( i_category = 'UNINST_APP' i_object = 'UIAD' i_name = |{ ls_app-semantic_object }-{ ls_app-action }|
             i_info = |Launchpad app { lv_app_id } ({ ls_app-ui5_app_id }) in catalog { ls_app-catalog }|
             i_action = `Delete (launchpad API)` ).
      ENDIF.
      CLEAR lv_app_id.
    ENDLOOP.
    LOOP AT ms_content-su24 INTO DATA(ls_su24).
      DATA(lv_object) = CONV trobjtype( ls_su24-object ).
      SELECT SINGLE h~name FROM usobhash AS h
        INNER JOIN usobx_c AS x ON x~name = h~name AND x~type = h~type
        WHERE h~pgmid = 'R3TR' AND h~object = @lv_object AND h~obj_name = @ls_su24-name
        INTO @DATA(lv_hash).
      IF sy-subrc = 0.
        add( i_category = 'UNINST_SU24' i_object = lv_object i_name = ls_su24-name
             i_info = |SU24 default values (hash { lv_hash })|
             i_action = `Delete (SU24 API)` ).
      ENDIF.
      CLEAR lv_hash.
    ENDLOOP.
    LOOP AT ms_content-catalogs INTO DATA(ls_catalog).
      SELECT SINGLE id FROM sui_tm_mm_cat WHERE id = @ls_catalog-id INTO @DATA(lv_catalog).
      IF sy-subrc = 0.
        add( i_category = 'UNINST_CAT' i_object = 'UIAC' i_name = ls_catalog-id
             i_info = `Technical launchpad catalog`
             i_action = `Delete (launchpad API)` ).
      ENDIF.
      CLEAR lv_catalog.
    ENDLOOP.
  ENDMETHOD.


  METHOD detect_basis.
    " step Basis: business catalog P_BCAT, then role P_ROLE (P_BCAT in the menu, without it the
    " technical catalogs) - the role calculates its apps from the filled business catalog. Without a
    " technical catalog the role takes the job catalogs only and there is no business catalog
    DATA(lv_catalogs) = xsdbool( ms_content-catalogs IS NOT INITIAL ).
    IF lv_catalogs = abap_false AND NOT line_exists( ms_content-su24[ object = `SAJC` ] ).
      add( i_category = 'CONTENT_ERROR' i_object = 'UIAC' i_name = `P_CAT`
           i_info = `Step Basis: enter the technical catalog or an application job catalog` ).
      RETURN.
    ENDIF.
    IF p_role IS INITIAL AND ( p_bcat IS INITIAL OR lv_catalogs = abap_false ).
      add( i_category = 'CONTENT_ERROR' i_object = 'ACGR' i_name = `P_ROLE`
           i_info = COND #( WHEN lv_catalogs = abap_true THEN `Step Basis: enter a role or a business catalog`
                            ELSE `Step Basis: enter a role for the application job catalog` ) ).
      RETURN.
    ENDIF.
    IF p_bcat IS NOT INITIAL AND lv_catalogs = abap_true.
      detect_bcat( ).
    ENDIF.
    IF p_role IS NOT INITIAL.
      detect_role( ).
    ENDIF.
  ENDMETHOD.


  METHOD detect_role.
    DATA(lv_exists) = role_exists( ).
    " an existing role of another origin is extended as well (catalogs into the menu, authorizations
    " merged with the existing ones); only an SAP role is never changed - it is copied first
    IF lv_exists = abap_true AND sap_role( ) = abap_true.
      add( i_category = 'ROLE_FOREIGN' i_object = 'ACGR' i_name = p_role i_follow = abap_true
           i_info = |Role { p_role } is an SAP role - not changed; copy it to the customer namespace. Catalog(s) | &&
                    |for its menu: { concat_lines_of( table = menu_catalogs( ) sep = `, ` ) }| ).
      RETURN.
    ENDIF.
    " the role takes its apps and authorizations from the technical catalogs: they have to exist; in a
    " test run those that step Developer of this run creates count as there
    DATA lt_absent TYPE string_table.
    DATA(lv_pending) = abap_false.
    LOOP AT ms_content-catalogs INTO DATA(ls_wait).
      SELECT SINGLE id FROM sui_tm_mm_cat WHERE id = @ls_wait-id INTO @DATA(lv_cat_id).
      IF sy-subrc <> 0.
        IF p_test = abap_true AND line_exists( mt_rows[ category = 'LP_CATALOG' obj_name = ls_wait-id ] ).
          lv_pending = abap_true.
        ELSE.
          APPEND ls_wait-id TO lt_absent.
        ENDIF.
      ENDIF.
      CLEAR lv_cat_id.
    ENDLOOP.
    IF lt_absent IS NOT INITIAL.
      add( i_category = 'ROLE_WAITING' i_object = 'ACGR' i_name = p_role i_follow = abap_true
           i_info = |Technical catalog(s) { concat_lines_of( table = lt_absent sep = `, ` ) } missing - the role | &&
                    |takes them when they exist (step Developer), then run again| ).
      RETURN.
    ENDIF.
    " jobs only: no role without a menu entry
    IF ms_content-catalogs IS INITIAL AND content_jobs( ) IS INITIAL.
      add( i_category = 'ROLE_WAITING' i_object = 'ACGR' i_name = p_role i_follow = abap_true
           i_info = `No application job catalog of the input is in the system with SU24 values - the role ` &&
                    `takes them when they exist (step Developer), then run again` ).
      RETURN.
    ENDIF.
    IF lv_exists = abap_false AND p_newrol = abap_false.
      add( i_category = 'ROLE_MISSING' i_object = 'ACGR' i_name = p_role i_follow = abap_true
           i_info = |Role { p_role } missing - not created (option "create if missing" is off)| ).
      RETURN.
    ENDIF.
    DATA(lt_missing) = role_missing_catalogs( ).
    DATA(lt_dupes)   = duplicate_nodes( ).
    DATA(lv_outdated) = COND string( WHEN lv_exists = abap_true AND lt_missing IS INITIAL THEN menu_outdated( ) ).
    " SU24 proposals written after the role was generated: objects or field values in SU24 of the
    " applications that the role does not cover (an upgrade adds a value to an object the role holds)
    DATA(lt_lacks) = COND string_table( WHEN lv_exists = abap_true THEN role_lacks( ) ).
    " job catalogs of the content: their menu entries bring S_START and the SU24 values of the jobs
    DATA(lt_jobs) = missing_jobs( ).
    DATA(lt_dead) = dead_jobs( ).
    " with open fields PFCG generates no profile, a further run would not either: hint ROLE_OPEN
    DATA(lt_open) = COND string_table( WHEN lv_exists = abap_true THEN open_fields( ) ).
    DATA(lv_no_profile) = xsdbool( lt_open IS INITIAL AND active_profile( ) IS INITIAL ).
    " open fields the SU24 input gives a value for: the role takes them when it is merged again
    DATA(lt_fillable) = fillable_fields( lt_open ).
    IF lv_exists = abap_false OR lt_missing IS NOT INITIAL OR lt_dupes IS NOT INITIAL OR lv_outdated IS NOT INITIAL
    OR lt_jobs IS NOT INITIAL OR lt_dead IS NOT INITIAL OR lv_no_profile = abap_true
    OR lt_lacks IS NOT INITIAL OR lt_fillable IS NOT INITIAL OR lv_pending = abap_true.
      add( i_category = 'ROLE_UPDATE' i_object = 'ACGR' i_name = p_role i_follow = abap_true
           i_info = COND string(
                      WHEN lv_exists = abap_false THEN |Role { p_role } missing|
                      WHEN lt_dupes IS NOT INITIAL
                        THEN |Role { p_role } holds technical catalog(s) { concat_lines_of( table = content_catalogs( )
                             sep = `, ` ) } next to business catalog { p_bcat } - every app shows twice; P_BCAT | &&
                             |stays, the technical catalog node(s) go|
                      WHEN lt_missing IS NOT INITIAL OR lv_pending = abap_true
                        THEN |Role { p_role } lacks catalog(s) { concat_lines_of( table = lt_missing sep = `, ` ) }|
                      WHEN lt_jobs IS NOT INITIAL OR lt_dead IS NOT INITIAL
                        THEN |Role { p_role } is adapted|
                      WHEN lv_outdated IS NOT INITIAL
                        THEN |Role { p_role }: apps of catalog(s) { concat_lines_of( table = content_catalogs( )
                             sep = `, ` ) } changed { lv_outdated }, after its menu was calculated - their | &&
                             |services are calculated again|
                      WHEN lt_lacks IS NOT INITIAL
                        THEN |Role { p_role } lacks SU24 authorization(s) { concat_lines_of( table = lt_lacks sep = `, ` ) } | &&
                             |- merged from SU24|
                      WHEN lt_fillable IS NOT INITIAL
                        THEN |Role { p_role }: open field(s) { concat_lines_of( table = lt_fillable sep = `, ` ) } | &&
                             |have SU24 values now|
                      ELSE |Role { p_role } has no generated profile| ) &&
                    COND string( WHEN lt_jobs IS NOT INITIAL
                                 THEN |; job catalog(s) not in the menu: { job_names( lt_jobs ) }| ) &&
                    COND string( WHEN lt_dead IS NOT INITIAL
                                 THEN |; deleted job catalog(s) still in the menu: { job_names( lt_dead ) }| ) &&
                    COND string( WHEN lv_pending = abap_true THEN ` (catalog created by step Developer first)` ) &&
                    COND string( WHEN lv_exists = abap_true AND lost_values( ) IS NOT INITIAL
                                 THEN |; the merge drops values SU24 no longer proposes: | &&
                                      |{ concat_lines_of( table = lost_values( ) sep = `, ` ) }| )
           i_action = `Create/extend role (PFCG API)` ).
      RETURN.
    ENDIF.
    " nothing is missing, so no merge: values removed in SU24 stay in the role. Only a hint - a merge
    " takes authorizations away from the users
    DATA(lt_surplus) = COND string_table( WHEN lv_exists = abap_true THEN lost_values( abap_true ) ).
    IF lt_surplus IS NOT INITIAL.
      add( i_category = 'ROLE_SURPLUS' i_object = 'ACGR' i_name = p_role i_follow = abap_true
           i_info = |Role { p_role } still holds values SU24 no longer proposes: | &&
                    |{ concat_lines_of( table = lt_surplus sep = `, ` ) } - to remove them, merge the authorizations | &&
                    |in PFCG (expert mode: read old status and merge with the new data) and generate the profile| ).
    ENDIF.
    " fields without a value get no * - the role administration maintains them (e.g. which processes)
    IF lt_open IS NOT INITIAL.
      add( i_category = 'ROLE_OPEN' i_object = 'ACGR' i_name = p_role i_follow = abap_true
           i_info = |Role { p_role }: open field(s) { concat_lines_of( table = lt_open sep = `, ` ) } - | &&
                    |{ profile_state( ) }{ delete_jobs( ) }| ).
      RETURN.
    ENDIF.
    DATA(lv_differs) = profile_differs( ).
    IF lv_differs IS NOT INITIAL.
      add( i_category = 'ROLE_STALE' i_object = 'ACGR' i_name = p_role i_follow = abap_true
           i_info = |Role { p_role }: the active profile does not match the authorization data: { lv_differs } - | &&
                    |generate the profile in PFCG| ).
    ENDIF.
  ENDMETHOD.


  METHOD detect_bcat.
    " business catalog that references the apps of the technical catalog(s). A cross-client business
    " catalog (configuration) belongs to the role administration: the page builder API records it only
    " with a dialog - never changed by this report
    DATA(lv_page) = |X-SAP-UI2-CATALOGPAGE:{ p_bcat }|.
    SELECT SINGLE @abap_true FROM /ui2/pb_c_page WHERE id = @lv_page INTO @DATA(lv_conf).
    IF sy-subrc = 0.
      DATA(lv_lacks) = 0.
      LOOP AT content_catalogs( ) INTO DATA(lv_catalog).
        lv_lacks += lines( bcat_lacks( lv_catalog ) ).
      ENDLOOP.
      add( i_category = 'BCAT_FOREIGN' i_object = 'UIAC' i_name = p_bcat i_follow = abap_true
           i_info = |Business catalog { p_bcat } is cross-client (configuration) - not changed. | &&
                    |Add the apps of the technical catalog(s) in /UI2/FLPCM_CONF| &&
                    COND string( WHEN lv_lacks > 0
                                 THEN | ({ lv_lacks } reference(s) missing; a technical catalog in the role stays until then)| ) ).
      RETURN.
    ENDIF.
    SELECT SINGLE @abap_true FROM /ui2/pb_c_pagem WHERE id = @lv_page INTO @DATA(lv_exists).
    IF lv_exists = abap_false AND p_newbct = abap_false.
      add( i_category = 'BCAT_MISSING' i_object = 'UIAC' i_name = p_bcat i_follow = abap_true
           i_info = |Business catalog { p_bcat } missing - not created (option "create if missing" is off)| ).
      RETURN.
    ENDIF.
    CLEAR mv_failed.
    DATA(lv_todo) = fill_bcat( abap_true ).
    DATA(lv_todo_failed) = mv_failed.
    CLEAR mv_failed.
    IF lv_todo_failed = abap_true.
      add( i_category = 'CONTENT_ERROR' i_object = 'UIAC' i_name = p_bcat i_info = lv_todo ).
    ELSEIF lv_todo IS NOT INITIAL.
      add( i_category = 'BCAT_UPDATE' i_object = 'UIAC' i_name = p_bcat i_follow = abap_true
           i_info = lv_todo
           i_action = `Fill business catalog (local)` ).
    ENDIF.
  ENDMETHOD.


  METHOD detect_user.
    " step User: P_ROLE for P_USER, with the profile in the user master (user comparison)
    IF p_role IS INITIAL.
      add( i_category = 'CONTENT_ERROR' i_object = 'ACGR' i_name = `P_ROLE`
           i_info = `Step User: enter the role` ).
      RETURN.
    ENDIF.
    DATA(lv_user) = user( ).
    IF role_exists( ) = abap_false.
      IF line_exists( mt_rows[ category = 'ROLE_UPDATE' ] ).
        add( i_category = 'USER_ASSIGN' i_object = 'USER' i_name = lv_user i_follow = abap_true
             i_info = |User { lv_user } does not have role { p_role } (created by step Basis first)|
             i_action = `Assign role (PFCG API)` ).
      ELSE.
        add( i_category = 'USER_WAITING' i_object = 'ACGR' i_name = p_role i_follow = abap_true
             i_info = |Role { p_role } does not exist - create it first (step Basis)| ).
      ENDIF.
      RETURN.
    ENDIF.
    SELECT SINGLE @abap_true FROM agr_users
      WHERE agr_name = @p_role AND uname = @lv_user AND from_dat <= @sy-datum AND to_dat >= @sy-datum
      INTO @DATA(lv_assigned).
    " assigned is not enough: the profile has to be in the user master (user comparison)
    " - when there is one: a role with open fields has none until they are maintained (ROLE_OPEN)
    DATA(lv_profile) = active_profile( ).
    DATA(lv_compared) = xsdbool( lv_profile IS INITIAL ).
    IF lv_profile IS NOT INITIAL.
      SELECT SINGLE @abap_true FROM ust04 WHERE bname = @lv_user AND profile = @lv_profile
        INTO @lv_compared.
    ENDIF.
    IF lv_assigned = abap_false OR lv_compared = abap_false.
      add( i_category = 'USER_ASSIGN' i_object = 'USER' i_name = lv_user i_follow = abap_true
           i_info = COND string( WHEN lv_assigned = abap_false THEN |User { lv_user } does not have role { p_role }|
                                 ELSE |User { lv_user } has role { p_role }, but not its profile (user comparison)| )
           i_action = `Assign role (PFCG API)` ).
    ENDIF.
  ENDMETHOD.


  METHOD detect_uninstall_basis.
    " step Basis, uninstall: the role and the references of the apps in the business catalog. A part of
    " a project: the references first, then the role calculates its services from what is left
    IF p_part = abap_true.
      detect_uninstall_bcat( ).
      detect_uninstall_role( ).
    ELSE.
      detect_uninstall_role( ).
      detect_uninstall_bcat( ).
    ENDIF.
  ENDMETHOD.


  METHOD detect_uninstall_role.
    " a role this report created is deleted, unless only a part of the project goes (P_PART); from
    " another role the technical catalogs are removed from the menu
    IF p_role IS NOT INITIAL AND role_exists( ) = abap_true.
      IF role_by_deployer( ) = abap_true AND p_part = abap_false.
        add( i_category = 'UNINST_ROLE' i_object = 'ACGR' i_name = p_role i_follow = abap_true
             i_info = |Role { p_role } (created by this report), incl. user assignments and profile|
             i_action = `Delete role (PFCG API)` ).
      ELSEIF sap_role( ) = abap_true.
        add( i_category = 'ROLE_FOREIGN' i_object = 'ACGR' i_name = p_role i_follow = abap_true
             i_info = |Role { p_role } is an SAP role - not changed| ).
      ELSE.
        DATA(lt_nodes) = menu_nodes( content_catalogs( abap_true ) ).
        DATA(lt_job_nodes) = job_nodes( ).
        " a part: P_BCAT stays in the menu and is calculated again, also when an earlier run removed the
        " references but did not get to the role
        DATA(lv_calculate) = xsdbool( p_part = abap_true AND bcat_nodes( ) IS NOT INITIAL
                                      AND ( fill_bcat( i_test = abap_true i_uninst = abap_true ) IS NOT INITIAL
                                            OR menu_differs( ) IS NOT INITIAL ) ).
        IF lt_nodes IS NOT INITIAL OR lt_job_nodes IS NOT INITIAL OR lv_calculate = abap_true.
          add( i_category = 'UNINST_MENU' i_object = 'ACGR' i_name = p_role i_follow = abap_true
               i_info = |Role { p_role } ({ COND string( WHEN p_part = abap_true THEN `part of a project` ELSE `other origin` ) }, | &&
                        |stays): { lines( lt_nodes ) } catalog node(s) of | &&
                        |{ concat_lines_of( table = content_catalogs( abap_true ) sep = `, ` ) } and | &&
                        |{ lines( lt_job_nodes ) } job catalog(s) in the menu| &&
                        COND string( WHEN lv_calculate = abap_true THEN |, services of { p_bcat } to be calculated again| )
               i_action = `Remove catalogs and jobs from the menu (PFCG API)` ).
        ENDIF.
      ENDIF.
    ENDIF.
  ENDMETHOD.


  METHOD detect_uninstall_bcat.
    " the references of the apps in the business catalog
    IF p_bcat IS NOT INITIAL.
      DATA(lv_page) = |X-SAP-UI2-CATALOGPAGE:{ p_bcat }|.
      SELECT SINGLE @abap_true FROM /ui2/pb_c_page WHERE id = @lv_page INTO @DATA(lv_conf).
      IF sy-subrc = 0.
        add( i_category = 'BCAT_FOREIGN' i_object = 'UIAC' i_name = p_bcat i_follow = abap_true
             i_info = |Business catalog { p_bcat } is cross-client (configuration) - not changed. | &&
                      |Remove the apps in /UI2/FLPCM_CONF| ).
        RETURN.
      ENDIF.
      DATA(lv_todo) = fill_bcat( i_test = abap_true i_uninst = abap_true ).
      IF lv_todo IS NOT INITIAL.
        add( i_category = 'UNINST_BCAT' i_object = 'UIAC' i_name = p_bcat i_follow = abap_true
             i_info = lv_todo
             i_action = `Remove references (local)` ).
      ENDIF.
    ENDIF.
  ENDMETHOD.


  METHOD detect_uninstall_user.
    " step User, uninstall: the assignment of P_ROLE to P_USER; a part of a project keeps role and users
    CHECK p_part = abap_false.
    CHECK p_role IS NOT INITIAL AND role_exists( ) = abap_true.
    " the deletion of a role this report created (step Basis in the same run) removes the assignments
    CHECK p_sbas = abap_false OR role_by_deployer( ) = abap_false.
    DATA(lv_user) = user( ).
    SELECT SINGLE @abap_true FROM agr_users WHERE agr_name = @p_role AND uname = @lv_user INTO @DATA(lv_assigned).
    IF lv_assigned = abap_true.
      add( i_category = 'UNINST_USER' i_object = 'USER' i_name = lv_user i_follow = abap_true
           i_info = |User { lv_user } has role { p_role }|
           i_action = `Remove assignment (PFCG API)` ).
    ENDIF.
  ENDMETHOD.


  METHOD execute.
    CLEAR mv_failed.
    cs_row-result = SWITCH #( cs_row-category
                      WHEN 'LP_CATALOG'   THEN create_catalog( i_name = cs_row-obj_name i_test = i_test )
                      WHEN 'LP_APP'       THEN create_lp_app( i_name = cs_row-obj_name i_test = i_test )
                      WHEN 'SU24_MISSING' OR 'SU24_UPDATE'
                                          THEN create_su24( i_object = cs_row-object i_name = cs_row-obj_name i_test = i_test )
                      WHEN 'ROLE_UPDATE'  THEN create_role( i_test )
                      WHEN 'BCAT_UPDATE'  THEN fill_bcat( i_test )
                      WHEN 'USER_ASSIGN'  THEN assign_role( i_test )
                      WHEN 'UNINST_USER'  THEN unassign_role( i_test )
                      WHEN 'UNINST_ROLE'  THEN delete_role( i_test )
                      WHEN 'UNINST_MENU'  THEN remove_menu( i_test )
                      WHEN 'UNINST_BCAT'  THEN fill_bcat( i_test = i_test i_uninst = abap_true )
                      WHEN 'UNINST_APP'   THEN delete_app( i_name = cs_row-obj_name i_test = i_test )
                      WHEN 'UNINST_SU24'  THEN delete_su24( i_object = cs_row-object i_name = cs_row-obj_name i_test = i_test )
                      WHEN 'UNINST_CAT'   THEN delete_catalog( i_name = cs_row-obj_name i_test = i_test )
                      ELSE fail( |ERROR: no action for category { cs_row-category }| ) ).
    cs_row-failed = mv_failed.
  ENDMETHOD.


  METHOD add.
    APPEND VALUE #( category = i_category object = i_object obj_name = i_name info = i_info
                    action = i_action follow = i_follow step = mv_step ) TO mt_rows.
  ENDMETHOD.


  METHOD create_catalog.
    READ TABLE ms_content-catalogs INTO DATA(ls_catalog) WITH KEY id = CONV string( i_name ).
    IF sy-subrc <> 0.
      r = fail( `ERROR: catalog not in the input` ).
      RETURN.
    ENDIF.
    IF p_facnac IS INITIAL.
      r = fail( `ERROR: P_FACNAC (package for launchpad content, Standard ABAP) is empty` ).
      RETURN.
    ENDIF.
    IF i_test = abap_true.
      r = |Create UIAC { i_name } in { p_facnac } (launchpad API), | &&
          |{ rec( i_object = 'UIAC' i_name = i_name i_default = p_facnac i_test = abap_true ) }|.
      RETURN.
    ENDIF.
    SELECT SINGLE id FROM sui_tm_mm_cat WHERE id = @ls_catalog-id INTO @DATA(lv_exists).
    IF sy-subrc = 0.
      r = `Exists (created together with an app)`.
      RETURN.
    ENDIF.
    TRY.
        mi_launchpad->create_catalog( is_catalog = ls_catalog
                                      i_package  = p_facnac
                                      i_request  = request( i_object  = 'UIAC'
                                                            i_name    = ls_catalog-id
                                                            i_default = p_facnac ) ).
        r = |Created in { p_facnac }, { rec( i_object = 'UIAC' i_name = ls_catalog-id i_default = p_facnac ) }|.
      CATCH cx_root INTO DATA(lx_error).
        r = fail( |ERROR: { exception_text( lx_error ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD app_of.
    LOOP AT ms_content-apps INTO DATA(ls_app).
      " the row's OBJ_NAME (SOBJ_NAME, 40 characters) cuts longer intents: compare as it is stored
      IF CONV sobj_name( |{ ls_app-semantic_object }-{ ls_app-action }| ) = CONV sobj_name( i_name ).
        rs = ls_app.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD create_lp_app.
    DATA(ls_app) = app_of( i_name ).
    IF ls_app IS INITIAL.
      r = fail( `ERROR: app not in the input` ).
      RETURN.
    ENDIF.
    IF p_facnac IS INITIAL.
      r = fail( `ERROR: P_FACNAC (package for launchpad content, Standard ABAP) is empty` ).
      RETURN.
    ENDIF.
    " the catalog first
    SELECT SINGLE id FROM sui_tm_mm_cat WHERE id = @ls_app-catalog INTO @DATA(lv_catalog).
    IF sy-subrc <> 0 AND p_newcat = abap_false.
      r = fail( |ERROR: catalog { ls_app-catalog } missing (option "create if missing" is off)| ).
      RETURN.
    ELSEIF sy-subrc <> 0 AND i_test = abap_false.
      DATA(lv_catalog_result) = create_catalog( i_name = ls_app-catalog i_test = abap_false ).
      IF mv_failed = abap_true.
        r = fail( |ERROR: catalog { ls_app-catalog }: { lv_catalog_result }| ).
        RETURN.
      ENDIF.
    ENDIF.
    DATA(lv_icf) = |/sap/bc/ui5_ui5/sap/{ to_lower( ls_app-bsp ) }|.
    IF i_test = abap_true.
      r = |Create UIAD { ls_app-ui5_app_id } ({ lv_icf }) in { p_facnac } (launchpad API), | &&
          |{ rec( i_object = 'UIAD' i_name = '' i_default = p_facnac i_test = abap_true ) }|.
      RETURN.
    ENDIF.
    TRY.
        " stable IDs (same catalog, semantic object and action = same IDs): after an uninstall and a
        " new deployment, business catalogs that reference the app (tile, target mapping) work again
        DATA(lv_key)     = |{ ls_app-catalog }\|{ ls_app-semantic_object }\|{ ls_app-action }|.
        DATA(lv_new_id)  = CONV /ui2/ad_mm_app_id( stable_id( lv_key ) ).
        DATA(lv_tile_id) = CONV /ui2/ad_mm_tile_id( stable_id( |{ lv_key }\|TILE| ) ).
        mi_launchpad->create_app( is_app    = ls_app
                                  i_app_id  = lv_new_id
                                  i_tile_id = lv_tile_id
                                  i_icf     = lv_icf
                                  i_package = p_facnac
                                  i_request = request( i_object  = 'UIAD'
                                                       i_name    = lv_new_id
                                                       i_default = p_facnac ) ).
        SELECT SINGLE app_id FROM sui_tm_mm_app
          WHERE cat_id = @ls_app-catalog AND sem_obj = @ls_app-semantic_object AND sem_act = @ls_app-action
          INTO @DATA(lv_app_id).
        IF sy-subrc <> 0.
          r = fail( `ERROR: written, but not found afterwards` ).
          RETURN.
        ENDIF.
        r = |Created UIAD { lv_app_id } in { p_facnac }, | &&
            |{ rec( i_object = 'UIAD' i_name = lv_app_id i_default = p_facnac ) }{ app_index( ls_app-bsp ) }|.
      CATCH cx_root INTO DATA(lx_error).
        r = fail( |ERROR: { exception_text( lx_error ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD create_su24.
    READ TABLE ms_content-su24 INTO DATA(ls_su24)
         WITH KEY object = CONV string( i_object ) name = CONV string( i_name ).
    IF sy-subrc <> 0.
      r = fail( `ERROR: SU24 values not in the input` ).
      RETURN.
    ENDIF.
    SELECT SINGLE * FROM usobhash
      WHERE pgmid = 'R3TR' AND object = @i_object AND obj_name = @i_name
      INTO @DATA(ls_hash).
    IF sy-subrc <> 0.
      r = fail( `ERROR: no USOBHASH entry (activate the service binding first)` ).
      RETURN.
    ENDIF.

    DATA lr_x TYPE REF TO cl_su2x_api=>tt_usobx_c.
    DATA lr_t TYPE REF TO cl_su2x_api=>tt_usobt_c.
    CREATE DATA lr_x.
    CREATE DATA lr_t.
    su24_merge( EXPORTING is_su24 = ls_su24 i_name = ls_hash-name i_type = ls_hash-type
                IMPORTING et_x    = lr_x->*
                          et_t    = lr_t->*
                          et_add  = DATA(lt_add) ).
    DATA(lv_susk) = |{ ls_hash-name }{ ls_hash-type }|.
    " complete already: only the recording is missing (SU24_UPDATE)
    DATA(lv_complete) = xsdbool( lt_add IS INITIAL AND lr_x->* IS NOT INITIAL ).
    DATA(lv_what) = COND string( WHEN lv_complete = abap_true THEN |SU24 values of hash { ls_hash-name } unchanged|
                                 WHEN i_test = abap_true
                                   THEN |Add { concat_lines_of( table = lt_add sep = `, ` ) } for hash { ls_hash-name } (SU24 API)|
                                 ELSE |Added: { concat_lines_of( table = lt_add sep = `, ` ) }| ).
    " first the request, then the values, as SAP's SU24 does: without an entry nothing is written
    DATA lv_failed TYPE abap_bool.
    DATA(lv_record) = su24_record( EXPORTING i_object = i_object i_name = i_name i_susk = lv_susk i_test = i_test
                                   IMPORTING e_failed = lv_failed ).
    IF lv_failed = abap_true.
      r = fail( |ERROR: SU24 not changed - { lv_record }| ).
      RETURN.
    ELSEIF i_test = abap_true.
      r = |{ lv_what }, { lv_record }|.
      RETURN.
    ELSEIF lv_complete = abap_true.
      r = |{ lv_what }, { lv_record }|.
      IF p_trkorr IS INITIAL.
        r = fail( |ERROR: { r }| ).
      ENDIF.
      RETURN.
    ENDIF.

    TRY.
        mi_su24->write( EXPORTING i_name = ls_hash-name i_type = ls_hash-type
                                  ir_x   = lr_x ir_t = lr_t
                        IMPORTING e_rc   = DATA(lv_rc)
                                  et_log = DATA(lt_log) ).
        DATA(lv_messages) = ``.
        LOOP AT lt_log INTO DATA(ls_log) WHERE type CA 'EAX'.
          lv_messages = |{ lv_messages } { ls_log-message }|.
        ENDLOOP.
        SELECT SINGLE @abap_true FROM usobx_c WHERE name = @ls_hash-name AND type = @ls_hash-type
          INTO @DATA(lv_written).
        su24_merge( EXPORTING is_su24 = ls_su24 i_name = ls_hash-name i_type = ls_hash-type
                    IMPORTING et_add  = DATA(lt_still) ).
        r = COND #( WHEN lv_written = abap_true AND lt_still IS NOT INITIAL
                      THEN fail( |ERROR: SU24 still lacks: { concat_lines_of( table = lt_still sep = `, ` ) }:{ lv_messages }| )
                    WHEN lv_written = abap_true
                      THEN |{ lv_what }, { lv_record }|
                    ELSE fail( |ERROR: SU24 API returned { lv_rc }:{ lv_messages }| ) ).
      CATCH cx_root INTO DATA(lx_error).
        r = fail( |ERROR: { lx_error->get_text( ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD delete_app.
    DATA(ls_app) = app_of( i_name ).
    SELECT SINGLE app_id FROM sui_tm_mm_app
      WHERE cat_id = @ls_app-catalog AND sem_obj = @ls_app-semantic_object AND sem_act = @ls_app-action
      INTO @DATA(lv_app_id).
    IF sy-subrc <> 0.
      r = `Gone already`.
      RETURN.
    ENDIF.
    DATA(lv_rec) = rec( i_object = 'UIAD' i_name = lv_app_id i_test = i_test ).
    IF i_test = abap_true.
      r = |Delete UIAD { lv_app_id } (launchpad API), { lv_rec }|.
      RETURN.
    ENDIF.
    TRY.
        mi_launchpad->delete_app( i_app_id  = lv_app_id
                                  i_request = request( i_object = 'UIAD' i_name = lv_app_id ) ).
        r = |Deleted UIAD { lv_app_id }, { lv_rec }|.
      CATCH cx_root INTO DATA(lx_app).
        r = fail( |ERROR: app { lv_app_id }: { exception_text( lx_app ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD delete_su24.
    SELECT SINGLE h~name, h~type FROM usobhash AS h
      INNER JOIN usobx_c AS x ON x~name = h~name AND x~type = h~type
      WHERE h~pgmid = 'R3TR' AND h~object = @i_object AND h~obj_name = @i_name
      INTO @DATA(ls_key).
    IF sy-subrc <> 0.
      r = `Gone already`.
      RETURN.
    ENDIF.
    " the deletion is recorded like a change: the entry brings the empty state to the next system
    DATA lv_failed TYPE abap_bool.
    DATA(lv_rec) = su24_record( EXPORTING i_object = i_object i_name = i_name i_test = i_test
                                          i_susk   = |{ ls_key-name }{ ls_key-type }|
                                IMPORTING e_failed = lv_failed ).
    IF lv_failed = abap_true.
      r = fail( |ERROR: SU24 values not deleted - { lv_rec }| ).
      RETURN.
    ENDIF.
    IF i_test = abap_true.
      r = |Delete SU24 values of hash { ls_key-name } (SU24 API), { lv_rec }|.
      RETURN.
    ENDIF.
    TRY.
        DATA(lv_errors) = ``.
        LOOP AT mi_su24->delete( i_name = ls_key-name i_type = ls_key-type )
             INTO DATA(ls_log) WHERE type CA 'EAX'.
          lv_errors = |{ lv_errors } { ls_log-message }|.
        ENDLOOP.
        r = COND #( WHEN lv_errors IS INITIAL THEN |Deleted, { lv_rec }| ELSE fail( |ERROR:{ lv_errors }| ) ).
      CATCH cx_root INTO DATA(lx_su24).
        r = fail( |ERROR: { exception_text( lx_su24 ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD delete_catalog.
    SELECT SINGLE id FROM sui_tm_mm_cat WHERE id = @i_name INTO @DATA(lv_catalog).
    IF sy-subrc <> 0.
      r = `Gone already`.
      RETURN.
    ENDIF.
    DATA(lv_rec) = rec( i_object = 'UIAC' i_name = lv_catalog i_test = i_test ).
    IF i_test = abap_true.
      r = |Delete UIAC { lv_catalog } (launchpad API), { lv_rec }|.
      RETURN.
    ENDIF.
    TRY.
        mi_launchpad->delete_catalog( i_catalog = lv_catalog
                                      i_request = request( i_object = 'UIAC' i_name = lv_catalog ) ).
        r = |Deleted, { lv_rec }|.
      CATCH cx_root INTO DATA(lx_catalog).
        r = fail( |ERROR: catalog { lv_catalog }: { exception_text( lx_catalog ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD role_exists.
    SELECT SINGLE @abap_true FROM agr_define WHERE agr_name = @p_role INTO @r.
  ENDMETHOD.


  METHOD su24_record.
    CLEAR e_failed.
    DATA(lv_local) = su24_local( i_object = i_object i_name = i_name i_susk = i_susk ).
    IF lv_local IS NOT INITIAL.
      r = |not recorded (package { lv_local } records no changes)|.
      RETURN.
    ELSEIF p_trkorr IS INITIAL.
      r = `not recorded (P_TRKORR is empty): run again with a workbench request`.
      RETURN.
    ELSEIF i_test = abap_true.
      r = |record in { p_trkorr }|.
      RETURN.
    ENDIF.
    DATA(lv_messages) = ``.
    IF su24_in_request( i_susk ) = abap_false.
      LOOP AT mi_su24->record( i_susk = i_susk i_request = p_trkorr ) INTO DATA(ls_message) WHERE severity CA 'EAX'.
        " SAP message texts mostly end without a full stop
        lv_messages = |{ lv_messages } { ls_message-text }|.
        IF lv_messages NP '*.'.
          lv_messages = |{ lv_messages }.|.
        ENDIF.
      ENDLOOP.
    ENDIF.
    IF su24_in_request( i_susk ) = abap_true.
      r = |recorded in { p_trkorr }|.
    ELSE.
      e_failed = abap_true.
      r = |not recorded: { p_trkorr } holds no entry R3TR SUSK { i_susk }.{ lv_messages } | &&
          `Enter an open workbench request of this client, then run again`.
    ENDIF.
  ENDMETHOD.


  METHOD su24_in_request.
    " only an open request (D, L): an entry of a released one holds the values of its release
    DATA(lv_name) = CONV trobj_name( i_susk ).
    SELECT SINGLE @abap_true FROM e071 AS o INNER JOIN e070 AS h ON h~trkorr = o~trkorr
      WHERE ( h~trkorr = @p_trkorr OR h~strkorr = @p_trkorr ) AND h~trstatus IN ('D', 'L')
        AND o~pgmid = 'R3TR' AND o~object = 'SUSK' AND o~obj_name = @lv_name
      INTO @r.
  ENDMETHOD.


  METHOD su24_unrecorded.
    DATA(lv_name) = CONV trobj_name( |{ i_hash }{ i_type }| ).
    CHECK su24_local( i_object = i_object i_name = i_name i_susk = lv_name ) IS INITIAL.
    " a transport of copies (T) goes to a test system only
    SELECT h~trstatus, h~as4date, h~as4time FROM e071 AS o INNER JOIN e070 AS h ON h~trkorr = o~trkorr
      WHERE o~pgmid = 'R3TR' AND o~object = 'SUSK' AND o~obj_name = @lv_name AND h~trfunction <> 'T'
      INTO TABLE @DATA(lt_requests).
    SELECT moddate, modtime FROM usobx_c WHERE name = @i_hash AND type = @i_type
      INTO TABLE @DATA(lt_changes).
    SELECT moddate, modtime FROM usobt_c WHERE name = @i_hash AND type = @i_type
      APPENDING TABLE @lt_changes.
    SORT lt_changes BY moddate DESCENDING modtime DESCENDING.
    READ TABLE lt_changes INDEX 1 INTO DATA(ls_change).
    LOOP AT lt_requests INTO DATA(ls_request).
      " open (D, L): the release exports the values as they are then
      IF ls_request-trstatus CA 'DL' OR ls_request-as4date > ls_change-moddate
         OR ( ls_request-as4date = ls_change-moddate AND ls_request-as4time >= ls_change-modtime ).
        RETURN.
      ENDIF.
    ENDLOOP.
    r = abap_true.
  ENDMETHOD.


  METHOD su24_local.
    " the hash (SUSH) lies in the package of its application object (e.g. G4BA); a job catalog has none
    DATA(lv_name) = CONV sobj_name( i_name ).
    SELECT SINGLE devclass FROM tadir WHERE pgmid = 'R3TR' AND object = @i_object AND obj_name = @lv_name
      INTO @DATA(lv_package).
    r = local_package( i_object = 'SUSH' i_name = i_susk i_default = lv_package ).
  ENDMETHOD.


  METHOD su24_merge.
    CLEAR: et_x, et_t, et_add, et_hint.
    SELECT * FROM usobx_c WHERE name = @i_name AND type = @i_type INTO TABLE @et_x.
    SELECT * FROM usobt_c WHERE name = @i_name AND type = @i_type INTO TABLE @et_t.
    DATA(lt_x_db) = et_x.
    DATA(lt_t_db) = et_t.
    LOOP AT is_su24-authorizations INTO DATA(ls_auth).
      DATA(lv_object) = CONV xuobject( ls_auth-object ).
      DATA(lv_okflag) = VALUE #( lt_x_db[ object = lv_object ]-okflag OPTIONAL ).
      IF lv_okflag IS INITIAL OR lv_okflag = 'U'.
        " missing or not maintained: the object of the input
        DELETE et_x WHERE object = lv_object.
        INSERT VALUE usobx_c( name = i_name type = i_type object = lv_object okflag = ls_auth-okflag
                              modifier = sy-uname moddate = sy-datum modtime = sy-uzeit ) INTO TABLE et_x.
        APPEND ls_auth-object TO et_add.
      ELSEIF lv_okflag <> ls_auth-okflag.
        " another check indicator is a decision of the customer. A proposal (Y) where the input only
        " checks (X, V) lacks nothing
        IF NOT ( ls_auth-okflag CA 'XV' AND lv_okflag CA 'XVY' ).
          APPEND |{ ls_auth-object } (check indicator { lv_okflag }, input { ls_auth-okflag })| TO et_hint.
        ENDIF.
        CONTINUE.
      ENDIF.
      " values the input does not propose: own ones, or left from an earlier version of the application -
      " not distinguishable, so only named. A single value in a field the input leaves open is the
      " intended way to fill it: there only * and patterns are named
      LOOP AT lt_t_db INTO DATA(ls_held) WHERE object = lv_object AND low IS NOT INITIAL.
        CHECK lv_okflag = 'Y'.
        DATA(lt_input) = VALUE string_table( ).
        LOOP AT ls_auth-fields INTO DATA(ls_input) WHERE field = ls_held-field.
          APPEND LINES OF ls_input-values TO lt_input.
        ENDLOOP.
        IF lt_input IS INITIAL.
          CHECK ls_held-low CA '*'.
        ELSE.
          CHECK ls_held-high IS NOT INITIAL OR NOT line_exists( lt_input[ table_line = ls_held-low ] ).
        ENDIF.
        APPEND |{ ls_auth-object }-{ ls_held-field }={ ls_held-low }| &&
               COND string( WHEN ls_held-high IS NOT INITIAL THEN | to { ls_held-high }| ) TO et_hint.
      ENDLOOP.
      LOOP AT ls_auth-fields INTO DATA(ls_field).
        DATA(lv_field) = CONV usobt_c-field( ls_field-field ).
        DATA(lv_known) = xsdbool( line_exists( lt_t_db[ object = lv_object field = lv_field ] ) ).
        IF ls_field-values IS INITIAL.
          IF lv_known = abap_false.
            INSERT VALUE usobt_c( name = i_name type = i_type object = lv_object field = lv_field
                                  modifier = sy-uname moddate = sy-datum modtime = sy-uzeit ) INTO TABLE et_t.
            APPEND |{ ls_auth-object }-{ lv_field } (open)| TO et_add.
          ENDIF.
        ENDIF.
        LOOP AT ls_field-values INTO DATA(lv_value).
          DATA(lv_covered) = abap_false.
          LOOP AT lt_t_db INTO DATA(ls_db) WHERE object = lv_object AND field = lv_field.
            IF covers( i_low = ls_db-low i_high = ls_db-high i_value = lv_value ) = abap_true.
              lv_covered = abap_true.
              EXIT.
            ENDIF.
          ENDLOOP.
          CHECK lv_covered = abap_false.
          " the entry of an open field gives way to the value
          DELETE et_t WHERE object = lv_object AND field = lv_field AND low = space AND high = space.
          INSERT VALUE usobt_c( name = i_name type = i_type object = lv_object field = lv_field low = lv_value
                                modifier = sy-uname moddate = sy-datum modtime = sy-uzeit ) INTO TABLE et_t.
          APPEND |{ ls_auth-object }-{ lv_field }={ lv_value }| TO et_add.
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD covers.
    r = xsdbool( i_low = '*' OR i_low = i_value
              OR ( i_high IS NOT INITIAL AND i_value >= i_low AND i_value <= i_high )
              OR ( i_high IS INITIAL AND i_low CA '*' AND i_value NA '*' AND i_value CP i_low ) ).
  ENDMETHOD.


  METHOD su24_proposes.
    DATA(lv_object) = CONV xuobject( i_object ).
    SELECT SINGLE @abap_true FROM usobx_c
      WHERE name = @i_name AND type = 'HT' AND object = @lv_object AND okflag = 'Y'
      INTO @r.
  ENDMETHOD.


  METHOD sap_role.
    " roles of SAP (SAP_*, SAP namespaces) are copied before they are changed - never extended here
    r = xsdbool( p_role CP 'SAP_*' OR p_role CP '/SAP*' ).
  ENDMETHOD.


  METHOD menu_nodes.
    " menu nodes of P_ROLE for the given catalogs (URL = catalog page, parameters after ?; not a
    " catalog whose ID only starts with the given one)
    LOOP AT it_catalogs INTO DATA(lv_cat).
      DATA(lv_cat_url)     = |X-SAP-UI2-CATALOGPAGE:{ lv_cat }|.
      DATA(lv_cat_pattern) = |{ lv_cat_url }?%|.
      SELECT object_id FROM agr_buffi
        WHERE agr_name = @p_role AND ( url = @lv_cat_url OR url LIKE @lv_cat_pattern )
        INTO TABLE @DATA(lt_ids).
      APPEND LINES OF VALUE string_table( FOR lv_id IN lt_ids ( CONV #( lv_id ) ) ) TO rt.
    ENDLOOP.
  ENDMETHOD.


  METHOD bcat_nodes.
    " menu nodes of the business catalog P_BCAT
    CHECK p_bcat IS NOT INITIAL.
    rt = menu_nodes( VALUE #( ( CONV string( p_bcat ) ) ) ).
  ENDMETHOD.


  METHOD use_bcat.
    " with P_BCAT the role menu holds the business catalog only: it references the apps of the
    " technical catalogs, and PFCG takes the same services and SU24 values from it (checked on a
    " system with release 2023). When it exists (local or cross-client) or this run creates it
    CHECK p_bcat IS NOT INITIAL AND ms_content-catalogs IS NOT INITIAL.
    DATA(lv_page) = |X-SAP-UI2-CATALOGPAGE:{ p_bcat }|.
    SELECT SINGLE @abap_true FROM /ui2/pb_c_pagem WHERE id = @lv_page INTO @r.
    IF r = abap_false.
      SELECT SINGLE @abap_true FROM /ui2/pb_c_page WHERE id = @lv_page INTO @r.
    ENDIF.
    IF r = abap_false.
      r = p_newbct.
    ENDIF.
  ENDMETHOD.


  METHOD content_catalogs.
    " technical catalogs of the content, optionally with the business catalog P_BCAT (uninstall; not for
    " a part: the rest of the project hangs on its node)
    rt = VALUE #( FOR ls_cat IN ms_content-catalogs ( ls_cat-id ) ).
    IF i_with_bcat = abap_true AND p_bcat IS NOT INITIAL AND p_part = abap_false.
      APPEND CONV string( p_bcat ) TO rt.
    ENDIF.
  ENDMETHOD.


  METHOD menu_catalogs.
    " the catalogs the menu of P_ROLE holds: the business catalog, else the technical catalogs
    rt = COND #( WHEN use_bcat( ) = abap_true
                   THEN VALUE #( ( CONV string( p_bcat ) ) ( LINES OF kept_catalogs( ) ) )
                 ELSE content_catalogs( ) ).
  ENDMETHOD.


  METHOD menu_outdated.
    " the menu of P_ROLE was calculated before the last change of the apps of the technical catalogs
    " (e.g. apps added to a catalog that is already in the menu - the next part of an installation):
    " PFCG adds their services only when the catalog node is calculated again (create_role; that
    " moves the menu time stamp also when nothing changes). Empty = up to date. AGR_TIMEB is written
    " when the profile is generated - with open fields never: then the services are compared
    IF open_fields( ) IS NOT INITIAL.
      r = menu_differs( ).
      RETURN.
    ENDIF.
    SELECT SINGLE change_dat, change_tim FROM agr_timeb WHERE agr_name = @p_role INTO @DATA(ls_menu).
    IF sy-subrc <> 0 OR ls_menu-change_dat IS INITIAL.
      RETURN.
    ENDIF.
    " AGR_TIMEB holds system time, the launchpad tables UTC time stamps
    DATA lv_zone    TYPE tznzone.
    DATA lv_menu_ts TYPE timestamp.
    DATA lv_latest  TYPE timestamp.
    SELECT SINGLE tzonesys FROM ttzcu INTO @lv_zone.
    CONVERT DATE ls_menu-change_dat TIME ls_menu-change_tim INTO TIME STAMP lv_menu_ts TIME ZONE lv_zone.
    LOOP AT content_catalogs( ) INTO DATA(lv_cat).
      SELECT SINGLE changed_at FROM sui_tm_mm_cat WHERE id = @lv_cat INTO @DATA(lv_cat_ts).
      SELECT MAX( changed_at ) FROM sui_tm_mm_app WHERE cat_id = @lv_cat INTO @DATA(lv_app_ts).
      IF lv_cat_ts > lv_latest.
        lv_latest = lv_cat_ts.
      ENDIF.
      IF lv_app_ts > lv_latest.
        lv_latest = lv_app_ts.
      ENDIF.
      CLEAR: lv_cat_ts, lv_app_ts.
    ENDLOOP.
    IF lv_latest > lv_menu_ts.
      r = |{ lv_latest TIMESTAMP = ISO } UTC|.
    ENDIF.
  ENDMETHOD.


  METHOD menu_differs.
    " the services PFCG calculates for the catalog nodes now (the function CL_PFCG_MENU_MODIFY calls,
    " dark, read only) against the menu of P_ROLE. PFCG lists a service once per role
    LOOP AT ms_content-apps INTO DATA(ls_app) WHERE bsp IS NOT INITIAL.
      " without the UI5 application index the calculation misses the app; create_role calculates it
      DATA(lv_bsp) = to_upper( ls_app-bsp ).
      SELECT SINGLE @abap_true FROM o2appl WHERE applname = @lv_bsp INTO @DATA(lv_bsp_exists).
      CHECK sy-subrc = 0.
      SELECT SINGLE @abap_true FROM /ui5/appidx WHERE bsp_appl_name = @lv_bsp INTO @DATA(lv_indexed).
      IF sy-subrc <> 0.
        r = |(UI5 application index of { lv_bsp } missing)|.
        RETURN.
      ENDIF.
    ENDLOOP.
    DATA(lv_new)  = 0.
    DATA(lv_gone) = 0.
    LOOP AT menu_nodes( menu_catalogs( ) ) INTO DATA(lv_node).
      DATA(lv_id) = CONV agr_hier-object_id( lv_node ).
      SELECT SINGLE url FROM agr_buffi WHERE agr_name = @p_role AND object_id = @lv_id INTO @DATA(lv_url).
      mi_role->calculate_services( EXPORTING i_url = lv_url
                                   IMPORTING e_rc = DATA(lv_rc) et_service = DATA(lt_appl) et_return = DATA(lt_return) ).
      IF lv_rc <> 0 OR line_exists( lt_return[ type = 'E' ] ).
        r = `(services not calculable)`.   " create_role reports the error
        RETURN.
      ENDIF.
      LOOP AT lt_appl INTO DATA(ls_appl) WHERE type = 'HT'.
        IF service_nodes( ls_appl-name ) IS INITIAL.
          lv_new += 1.
        ENDIF.
      ENDLOOP.
      SELECT b~url FROM agr_hier AS h INNER JOIN agr_buffi AS b ON b~agr_name = h~agr_name AND b~object_id = h~object_id
        WHERE h~agr_name = @p_role AND h~parent_id = @lv_id AND h~report = 'SERVICE'
        INTO TABLE @DATA(lt_urls).
      LOOP AT lt_urls INTO DATA(ls_url).
        IF NOT line_exists( lt_appl[ name = ls_url-url+22(30) type = ls_url-url+52(2) ] ).
          lv_gone += 1.
        ENDIF.
      ENDLOOP.
    ENDLOOP.
    IF lv_new > 0 OR lv_gone > 0.
      r = |(services new: { lv_new }, gone: { lv_gone })|.
    ENDIF.
  ENDMETHOD.


  METHOD duplicate_nodes.
    " technical catalog nodes next to the business catalog: every app would show twice
    CHECK use_bcat( ) = abap_true.
    DATA(lt_kept) = kept_catalogs( ).
    rt = menu_nodes( VALUE #( FOR lv_cat IN content_catalogs( )
                              ( LINES OF COND #( WHEN NOT line_exists( lt_kept[ table_line = lv_cat ] )
                                                 THEN VALUE string_table( ( lv_cat ) ) ) ) ) ).
  ENDMETHOD.


  METHOD bcat_lacks.
    " only a cross-client business catalog: a local one is filled before the role takes it
    DATA(lv_page) = |X-SAP-UI2-CATALOGPAGE:{ p_bcat }|.
    DATA(lv_tech) = |X-SAP-UI2-CATALOGPAGE:{ i_catalog }|.
    CHECK p_bcat IS NOT INITIAL.
    SELECT SINGLE @abap_true FROM /ui2/pb_c_page WHERE id = @lv_page INTO @DATA(lv_conf).
    CHECK lv_conf = abap_true.
    SELECT id FROM /ui2/pb_c_chip WHERE parentid = @lv_tech INTO TABLE @DATA(lt_tech).
    SELECT referencechipid FROM /ui2/pb_c_chip WHERE parentid = @lv_page INTO TABLE @DATA(lt_refs).
    SELECT referencechipid FROM /ui2/pb_c_chipm WHERE parentid = @lv_page APPENDING TABLE @lt_refs.
    LOOP AT lt_tech INTO DATA(ls_tech).
      IF NOT line_exists( lt_refs[ referencechipid = ls_tech-id ] ).
        APPEND CONV string( ls_tech-id ) TO rt.
      ENDIF.
    ENDLOOP.
    " test run: an app that step Developer of this run creates is not in the business catalog either
    CHECK p_test = abap_true.
    LOOP AT mt_rows INTO DATA(ls_row) WHERE category = 'LP_APP'.
      IF app_of( ls_row-obj_name )-catalog = i_catalog.
        APPEND CONV string( ls_row-obj_name ) TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD kept_catalogs.
    " this report does not fill a cross-client business catalog: while it lacks an app of a technical
    " catalog, that catalog stays in the menu if it is there - else the role would lose the app
    LOOP AT content_catalogs( ) INTO DATA(lv_catalog).
      IF bcat_lacks( lv_catalog ) IS NOT INITIAL AND menu_nodes( VALUE #( ( lv_catalog ) ) ) IS NOT INITIAL.
        APPEND lv_catalog TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD open_fields.
    " fields of active authorizations without a value (object-field) and organizational levels
    " without a value - nothing is filled with *
    SELECT DISTINCT object, field FROM agr_1251
      WHERE agr_name = @p_role AND deleted = @space AND low = @space AND high = @space
      ORDER BY object, field
      INTO TABLE @DATA(lt_fields).
    rt = VALUE #( FOR ls_f IN lt_fields ( |{ ls_f-object }-{ ls_f-field }| ) ).
    SELECT DISTINCT varbl FROM agr_1252
      WHERE agr_name = @p_role AND low = @space AND high = @space
      ORDER BY varbl
      INTO TABLE @DATA(lt_orgs).
    APPEND LINES OF VALUE string_table( FOR lv_org IN lt_orgs ( |org level { lv_org-varbl }| ) ) TO rt.
  ENDMETHOD.


  METHOD fillable_fields.
    " open fields of P_ROLE that applications in its menu have an SU24 value for in the input. A field
    " may stay open by design: another application proposes the same object without a value - then
    " only a value the role holds nowhere counts, else every run would merge again
    LOOP AT it_open INTO DATA(lv_open).
      SPLIT lv_open AT '-' INTO DATA(lv_object) DATA(lv_field).
      DATA(lv_given)  = abap_false.
      DATA(lv_absent) = abap_false.
      DATA(lv_left)   = abap_false.
      LOOP AT ms_content-su24 INTO DATA(ls_su24).
        CHECK line_exists( ls_su24-authorizations[ object = lv_object ] ).
        CHECK in_menu( i_object = ls_su24-object i_name = ls_su24-name ) = abap_true.
        SELECT SINGLE name FROM usobhash
          WHERE type = 'HT' AND pgmid = 'R3TR' AND object = @ls_su24-object AND obj_name = @ls_su24-name
          INTO @DATA(lv_hash).
        CHECK sy-subrc = 0 AND su24_proposes( i_name = lv_hash i_object = lv_object ) = abap_true.
        LOOP AT ls_su24-authorizations INTO DATA(ls_auth) WHERE object = lv_object AND okflag = `Y`.
          READ TABLE ls_auth-fields INTO DATA(ls_field) WITH KEY field = lv_field.
          IF sy-subrc <> 0 OR ls_field-values IS INITIAL.
            lv_left = abap_true.
            CONTINUE.
          ENDIF.
          lv_given = abap_true.
          LOOP AT ls_field-values INTO DATA(lv_value).
            IF value_held( i_object = lv_object i_field = lv_field i_value = lv_value ) = abap_false.
              lv_absent = abap_true.
            ENDIF.
          ENDLOOP.
        ENDLOOP.
      ENDLOOP.
      IF lv_given = abap_true AND ( lv_absent = abap_true OR lv_left = abap_false ).
        APPEND lv_open TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD value_held.
    " P_ROLE holds the value: *, equal, pattern or interval. An authorization deactivated in PFCG
    " counts: that is a decision of the role administration, and the merge keeps it
    DATA(lv_object) = CONV xuobject( i_object ).
    DATA(lv_field)  = CONV agr_1251-field( i_field ).
    DATA(lv_value)  = CONV agr_1251-low( i_value ).
    SELECT low, high FROM agr_1251 WHERE agr_name = @p_role AND object = @lv_object AND field = @lv_field
      INTO TABLE @DATA(lt_role).
    LOOP AT lt_role INTO DATA(ls_role).
      IF covers( i_low = ls_role-low i_high = ls_role-high i_value = lv_value ) = abap_true.
        r = abap_true.
        RETURN.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD role_lacks.
    " SU24 objects with check and proposal (Y) of the input, written to SU24 of the application, that
    " P_ROLE does not hold (object) or whose SU24 field values it does not cover (object-field=value).
    " Only applications in the role menu: the merge never adds the values of others (e.g. a service
    " without a tile). Organizational levels ($...) are maintained per role
    LOOP AT ms_content-su24 INTO DATA(ls_su24).
      CHECK in_menu( i_object = ls_su24-object i_name = ls_su24-name ) = abap_true.
      SELECT SINGLE name FROM usobhash
        WHERE type = 'HT' AND pgmid = 'R3TR' AND object = @ls_su24-object AND obj_name = @ls_su24-name
        INTO @DATA(lv_hash).
      CHECK sy-subrc = 0.
      LOOP AT ls_su24-authorizations INTO DATA(ls_auth) WHERE okflag = `Y`.
        DATA(lv_object) = CONV xuobject( ls_auth-object ).
        " another check indicator in SU24 (SU24_DIFFERS): PFCG proposes nothing
        CHECK su24_proposes( i_name = lv_hash i_object = lv_object ) = abap_true.
        SELECT SINGLE @abap_true FROM agr_1251 WHERE agr_name = @p_role AND object = @lv_object
          INTO @DATA(lv_in_role).
        IF sy-subrc <> 0.
          IF NOT line_exists( rt[ table_line = ls_auth-object ] ).
            APPEND ls_auth-object TO rt.
          ENDIF.
          CONTINUE.
        ENDIF.
        SELECT field, low FROM usobt_c WHERE name = @lv_hash AND type = 'HT' AND object = @lv_object
          INTO TABLE @DATA(lt_su24).
        LOOP AT lt_su24 INTO DATA(ls_value) WHERE low IS NOT INITIAL.
          CHECK ls_value-low(1) <> '$'.
          CHECK value_held( i_object = lv_object i_field = ls_value-field i_value = ls_value-low ) = abap_false.
          DATA(lv_lack) = |{ ls_auth-object }-{ ls_value-field }={ ls_value-low }|.
          IF NOT line_exists( rt[ table_line = lv_lack ] ).
            APPEND lv_lack TO rt.
          ENDIF.
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.


  METHOD service_nodes.
    " menu nodes of P_ROLE for an SU24 application (USOBHASH), also below a catalog node. PFCG stores
    " it as node type (2), URL type (20), hash (30) and type (2) in one string (DDIC SRVNODETYP)
    DATA(lv_url) = CONV agr_buffi-url( |OT{ 'SERVICE' WIDTH = 20 }{ i_hash WIDTH = 30 }HT| ).
    SELECT object_id FROM agr_buffi WHERE agr_name = @p_role AND url = @lv_url INTO TABLE @DATA(lt_ids).
    rt = VALUE #( FOR ls_id IN lt_ids ( CONV #( ls_id-object_id ) ) ).
  ENDMETHOD.


  METHOD in_menu.
    DATA(lv_object) = CONV trobjtype( i_object ).
    DATA(lv_name)   = CONV sobj_name( i_name ).
    SELECT SINGLE name FROM usobhash
      WHERE type = 'HT' AND pgmid = 'R3TR' AND object = @lv_object AND obj_name = @lv_name
      INTO @DATA(lv_hash).
    CHECK sy-subrc = 0.
    r = xsdbool( service_nodes( lv_hash ) IS NOT INITIAL ).
  ENDMETHOD.


  METHOD content_jobs.
    LOOP AT ms_content-su24 INTO DATA(ls_su24) WHERE object = `SAJC`.
      DATA(ls_job) = VALUE ty_job( name = ls_su24-name ).
      CHECK i_gone = abap_true OR tadir_exists( i_object = 'SAJC' i_name = ls_job-name ) = abap_true.
      SELECT SINGLE name FROM usobhash
        WHERE type = 'HT' AND pgmid = 'R3TR' AND object = 'SAJC' AND obj_name = @ls_job-name
        INTO @ls_job-hash.
      " no hash: not registered for SU24 (SU24_WAITING), PFCG cannot take it into a menu
      CHECK sy-subrc = 0 AND NOT line_exists( rt[ name = ls_job-name ] ).
      APPEND ls_job TO rt.
    ENDLOOP.
  ENDMETHOD.


  METHOD missing_jobs.
    " job catalogs of the content without an entry in the menu of P_ROLE (all if there is no role)
    LOOP AT content_jobs( ) INTO DATA(ls_job).
      IF service_nodes( ls_job-hash ) IS INITIAL.
        APPEND ls_job TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD job_names.
    r = concat_lines_of( table = VALUE string_table( FOR ls_job IN it_jobs ( CONV #( ls_job-name ) ) ) sep = `, ` ).
  ENDMETHOD.


  METHOD job_nodes.
    " menu nodes of the job catalogs of the content for the uninstall
    LOOP AT content_jobs( abap_true ) INTO DATA(ls_job).
      APPEND LINES OF own_nodes( ls_job-hash ) TO rt.
    ENDLOOP.
  ENDMETHOD.


  METHOD own_nodes.
    LOOP AT service_nodes( i_hash ) INTO DATA(lv_node).
      DATA(lv_id) = CONV agr_hier-object_id( lv_node ).
      SELECT SINGLE p~object_id FROM agr_hier AS h
        INNER JOIN agr_hier AS p ON p~agr_name = h~agr_name AND p~object_id = h~parent_id
        WHERE h~agr_name = @p_role AND h~object_id = @lv_id AND p~report = 'CAT_PROVIDER'
        INTO @DATA(lv_parent).
      IF sy-subrc <> 0.
        APPEND lv_node TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD dead_jobs.
    " a deleted job catalog keeps its hash (USOBHASH), so its menu entry is still recognised. The
    " input does not name it any more (e.g. one repository of a project uninstalled). A role of
    " another origin is left alone: its entries belong to the role administration
    CHECK role_exists( ) = abap_true AND role_by_deployer( ) = abap_true.
    DATA(lv_pattern) = |OT{ 'SERVICE' WIDTH = 20 }%|.
    SELECT url FROM agr_buffi WHERE agr_name = @p_role AND url LIKE @lv_pattern INTO TABLE @DATA(lt_urls).
    LOOP AT lt_urls INTO DATA(ls_url).
      DATA(ls_job) = VALUE ty_job( hash = ls_url-url+22(30) ).
      SELECT SINGLE obj_name FROM usobhash
        WHERE name = @ls_job-hash AND type = 'HT' AND pgmid = 'R3TR' AND object = 'SAJC'
        INTO @ls_job-name.
      CHECK sy-subrc = 0 AND NOT line_exists( rt[ name = ls_job-name ] ).
      CHECK tadir_exists( i_object = 'SAJC' i_name = ls_job-name ) = abap_false.
      CHECK own_nodes( ls_job-hash ) IS NOT INITIAL.
      APPEND ls_job TO rt.
    ENDLOOP.
  ENDMETHOD.


  METHOD delete_jobs.
    " job catalogs whose SU24 values propose delete (ACTVT 06). PFCG merges the proposals of an object
    " into one authorization: a value entered in its open field (e.g. a process) then deletes as well
    LOOP AT content_jobs( ) INTO DATA(ls_job).
      READ TABLE ms_content-su24 INTO DATA(ls_su24) WITH KEY object = `SAJC` name = CONV string( ls_job-name ).
      CHECK sy-subrc = 0.
      DATA(lt_objects) = VALUE string_table( ).
      LOOP AT ls_su24-authorizations INTO DATA(ls_auth) WHERE okflag = `Y`.
        LOOP AT ls_auth-fields INTO DATA(ls_field) WHERE field = `ACTVT`.
          IF line_exists( ls_field-values[ table_line = `06` ] ) OR line_exists( ls_field-values[ table_line = `*` ] ).
            APPEND ls_auth-object TO lt_objects.
          ENDIF.
        ENDLOOP.
      ENDLOOP.
      CHECK lt_objects IS NOT INITIAL.
      r = |{ r }; job { ls_job-name } brings delete (activity 06) for | &&
          |{ concat_lines_of( table = lt_objects sep = `, ` ) }|.
    ENDLOOP.
    IF r IS NOT INITIAL.
      r = |{ r } - PFCG merges the activities of an object: a value entered in its open field also | &&
          |allows delete|.
    ENDIF.
  ENDMETHOD.


  METHOD active_profile.
    SELECT SINGLE u~profn FROM agr_1016 AS a INNER JOIN usr10 AS u ON u~profn = a~profile
      WHERE a~agr_name = @p_role AND u~aktps = 'A'
      INTO @r.
  ENDMETHOD.


  METHOD standard_values.
    " start authorizations come from the menu, not from SU24 values
    SELECT object, field, low, high FROM agr_1251
      WHERE agr_name = @p_role AND modified = 'S' AND deleted = @space AND low <> @space
        AND object NOT IN ( 'S_START', 'S_SERVICE', 'S_TCODE', 'S_RFC' )
      ORDER BY object, field, low, high
      INTO TABLE @DATA(lt_values).
    LOOP AT lt_values INTO DATA(ls_value) WHERE low(1) <> '$'.
      DATA(lv_value) = |{ ls_value-object }-{ ls_value-field }={ ls_value-low }| &&
                       |{ COND string( WHEN ls_value-high IS NOT INITIAL THEN |..{ ls_value-high }| ) }|.
      IF NOT line_exists( rt[ table_line = lv_value ] ).
        APPEND lv_value TO rt.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.


  METHOD lost_values.
    " the merge takes standard values again from SU24 of all applications in the menu; values changed
    " in PFCG stay. Applications without customer data (SU24) are proposed from SAP's data (SU22).
    " The input counts as proposed: step Developer adds it to SU24
    DATA(lt_held) = standard_values( ).
    CHECK lt_held IS NOT INITIAL.
    DATA lt_appl TYPE STANDARD TABLE OF usobkey WITH EMPTY KEY.
    DATA lt_proposed TYPE string_table.
    DATA(lv_pattern) = |OT{ 'SERVICE' WIDTH = 20 }%|.
    SELECT url FROM agr_buffi WHERE agr_name = @p_role AND url LIKE @lv_pattern INTO TABLE @DATA(lt_urls).
    lt_appl = VALUE #( FOR ls_url IN lt_urls ( name = ls_url-url+22(30) type = ls_url-url+52(2) ) ).
    SELECT tcode FROM agr_tcodes WHERE agr_name = @p_role INTO TABLE @DATA(lt_tcodes).
    lt_appl = VALUE #( BASE lt_appl FOR ls_tcode IN lt_tcodes ( name = ls_tcode-tcode type = 'TR' ) ).
    LOOP AT lt_appl INTO DATA(ls_appl).
      SELECT SINGLE @abap_true FROM usobx_c WHERE name = @ls_appl-name AND type = @ls_appl-type
        INTO @DATA(lv_customer).
      IF sy-subrc = 0.
        SELECT t~object, t~field, t~low, t~high FROM usobt_c AS t
          INNER JOIN usobx_c AS x ON x~name = t~name AND x~type = t~type AND x~object = t~object
          WHERE t~name = @ls_appl-name AND t~type = @ls_appl-type AND x~okflag = 'Y'
          INTO TABLE @DATA(lt_values).
      ELSE.
        SELECT t~object, t~field, t~low, t~high FROM usobt AS t
          INNER JOIN usobx AS x ON x~name = t~name AND x~type = t~type AND x~object = t~object
          WHERE t~name = @ls_appl-name AND t~type = @ls_appl-type AND x~okflag = 'Y'
          INTO TABLE @lt_values.
      ENDIF.
      LOOP AT lt_values INTO DATA(ls_value).
        APPEND |{ ls_value-object }-{ ls_value-field }={ ls_value-low }| &&
               |{ COND string( WHEN ls_value-high IS NOT INITIAL THEN |..{ ls_value-high }| ) }| TO lt_proposed.
      ENDLOOP.
    ENDLOOP.
    LOOP AT ms_content-su24 INTO DATA(ls_su24).
      LOOP AT ls_su24-authorizations INTO DATA(ls_auth) WHERE okflag = `Y`.
        LOOP AT ls_auth-fields INTO DATA(ls_field).
          LOOP AT ls_field-values INTO DATA(lv_input).
            APPEND |{ ls_auth-object }-{ ls_field-field }={ lv_input }| TO lt_proposed.
          ENDLOOP.
        ENDLOOP.
      ENDLOOP.
    ENDLOOP.
    SORT lt_proposed.
    LOOP AT lt_held INTO DATA(lv_held).
      IF i_input_only = abap_true.
        DATA(lv_named) = abap_false.
        LOOP AT ms_content-su24 INTO ls_su24.
          IF line_exists( ls_su24-authorizations[ object = substring_before( val = lv_held sub = `-` ) ] ).
            lv_named = abap_true.
            EXIT.
          ENDIF.
        ENDLOOP.
        CHECK lv_named = abap_true.
      ENDIF.
      READ TABLE lt_proposed TRANSPORTING NO FIELDS WITH KEY table_line = lv_held BINARY SEARCH.
      CHECK sy-subrc <> 0.
      " an entry without a value: the field is open afterwards
      DATA(lv_open) = |{ substring_before( val = lv_held sub = `=` ) }=|.
      READ TABLE lt_proposed TRANSPORTING NO FIELDS WITH KEY table_line = lv_open BINARY SEARCH.
      APPEND COND #( WHEN sy-subrc = 0 THEN |{ lv_held } (the field becomes open)| ELSE lv_held ) TO rt.
    ENDLOOP.
  ENDMETHOD.


  METHOD profile_differs.
    " PFCG has no reliable flag for "saved without generating": the active values are compared. Values
    " only in the profile count for the objects of the input; organizational levels ($...) are skipped
    CHECK active_profile( ) IS NOT INITIAL.
    SELECT v~objct, v~field, v~von FROM agr_1016 AS p
      INNER JOIN ust10s AS s ON s~profn = p~profile AND s~aktps = 'A'
      INNER JOIN ust12 AS v ON v~objct = s~objct AND v~auth = s~auth AND v~aktps = 'A'
      WHERE p~agr_name = @p_role
      INTO TABLE @DATA(lt_profile).
    SELECT object, field, low FROM agr_1251 WHERE agr_name = @p_role AND deleted = @space
      INTO TABLE @DATA(lt_role).
    DATA lt_diff TYPE string_table.
    LOOP AT lt_role INTO DATA(ls_role) WHERE low IS NOT INITIAL.
      CHECK ls_role-low(1) <> '$'.
      CHECK NOT line_exists( lt_profile[ objct = ls_role-object field = ls_role-field von = ls_role-low ] ).
      APPEND |{ ls_role-object }-{ ls_role-field }={ ls_role-low } (only in the role)| TO lt_diff.
    ENDLOOP.
    " PFCG writes a blank value as ' ' into the profile
    LOOP AT lt_profile INTO DATA(ls_profile) WHERE von IS NOT INITIAL AND von <> `' '`.
      DATA(lv_ours) = abap_false.
      LOOP AT ms_content-su24 INTO DATA(ls_su24).
        IF line_exists( ls_su24-authorizations[ object = CONV string( ls_profile-objct ) ] ).
          lv_ours = abap_true.
          EXIT.
        ENDIF.
      ENDLOOP.
      CHECK lv_ours = abap_true.
      CHECK NOT line_exists( lt_role[ object = ls_profile-objct field = ls_profile-field low = ls_profile-von ] ).
      LOOP AT lt_role TRANSPORTING NO FIELDS
           WHERE object = ls_profile-objct AND field = ls_profile-field AND low CP '$*'.
        EXIT.
      ENDLOOP.
      CHECK sy-subrc <> 0.
      APPEND |{ ls_profile-objct }-{ ls_profile-field }={ ls_profile-von } (only in the profile)| TO lt_diff.
    ENDLOOP.
    SORT lt_diff.
    DELETE ADJACENT DUPLICATES FROM lt_diff.
    DATA(lv_count) = lines( lt_diff ).
    DELETE lt_diff FROM 6.
    r = concat_lines_of( table = lt_diff sep = `, ` ) &&
        COND string( WHEN lv_count > 5 THEN | and { lv_count - 5 } more| ).
  ENDMETHOD.


  METHOD profile_state.
    " in the background SAP generates no profile while a field is open (SUPRN_DARK_MANIPULATE_PROFILE,
    " OPEN_AUTHS): the older one stays active, also with values SU24 no longer proposes. By hand PFCG
    " asks and generates with ' ' as the value, so the active profile can also have empty names
    DATA(lv_profile) = CONV usr10-profn( active_profile( ) ).
    SELECT SINGLE modda FROM usr10 WHERE profn = @lv_profile AND aktps = 'A' INTO @DATA(lv_date).
    r = COND #( WHEN lv_profile IS INITIAL
                  THEN `no profile generated yet, the role grants nothing`
                ELSE |profile { lv_profile } of { lv_date DATE = ISO } stays active unchanged| ) &&
        ` until you maintain the fields and generate the profile in PFCG`.
  ENDMETHOD.


  METHOD role_by_deployer.
    " only a role this report created is deleted on uninstall (comment line 1; the earlier names of
    " this report wrote their own marks). Roles of other origin stay (UNINST_MENU)
    SELECT SINGLE @abap_true FROM agr_texts
      WHERE agr_name = @p_role AND line = '00001'
        AND ( text = @c_role_mark
           OR text = 'Created by ZFAD_APP_DEPLOYER (Basis step)'
           OR text = 'Created by ZAFD_APP_DEPLOYER (Basis step)'
           OR text = 'Created by ZAIK_APP_DEPLOYER (Basis step)' )
      INTO @r.
  ENDMETHOD.


  METHOD role_missing_catalogs.
    " catalogs for the menu (menu_catalogs) not yet in the menu of P_ROLE: a technical catalog when
    " it exists (else ROLE_WAITING), the business catalog also before (create_role fills it first)
    DATA(lv_bcat) = use_bcat( ).
    LOOP AT menu_catalogs( ) INTO DATA(lv_catalog).
      IF lv_bcat = abap_false.
        SELECT SINGLE @abap_true FROM sui_tm_mm_cat WHERE id = @lv_catalog INTO @DATA(lv_tech).
        IF sy-subrc <> 0.
          CONTINUE.
        ENDIF.
      ENDIF.
      IF menu_nodes( VALUE #( ( lv_catalog ) ) ) IS INITIAL.
        APPEND lv_catalog TO rt.
      ENDIF.
      CLEAR lv_tech.
    ENDLOOP.
  ENDMETHOD.


  METHOD user.
    r = COND #( WHEN p_user IS INITIAL THEN sy-uname ELSE p_user ).
  ENDMETHOD.


  METHOD clear_lp_cache.
    " the launchpad caches catalogs, tiles and roles per user and globally, the UI5 resources by a
    " cache buster token: after a launchpad change of this run all caches are cleared (global
    " report, if authorized), always the caches of P_USER and the own user and the token
    LOOP AT mt_rows TRANSPORTING NO FIELDS
         WHERE result IS NOT INITIAL
           AND ( category = 'LP_CATALOG' OR category = 'LP_APP' OR category = 'ROLE_UPDATE'
              OR category = 'BCAT_UPDATE' OR category = 'USER_ASSIGN' OR category = 'UNINST_USER'
              OR category = 'UNINST_ROLE' OR category = 'UNINST_MENU' OR category = 'UNINST_BCAT'
              OR category = 'UNINST_APP' OR category = 'UNINST_CAT' ).
      EXIT.
    ENDLOOP.
    CHECK sy-subrc = 0 OR i_always = abap_true.
    DATA lt_user TYPE STANDARD TABLE OF xubname WITH EMPTY KEY.
    lt_user = VALUE #( ( user( ) ) ).
    IF sy-uname <> user( ).
      APPEND sy-uname TO lt_user.
    ENDIF.
    DATA(lv_users) = concat_lines_of( table = lt_user sep = `, ` ).
    " global: SAP's report /UI2/INVALIDATE_GLOBAL_CACHES (launchpad, navigation tree and chip caches
    " of all users and clients) - needs S_PB_CHIP X-SAP-UI2* activity 06, as the report checks
    DATA(lv_global) = mi_auth->global_caches( ).
    DATA(lv_reload) = `Then reload the launchpad in the browser (F5) or log on again.`.
    DATA(lv_no_auth) = |No authorization for the global invalidation (S_PB_CHIP X-SAP-UI2*, activity 06): | &&
                       |only the launchpad cache of { lv_users } is cleared (UI5 resources: for all users); | &&
                       |other users see the change after their cache expires or an administrator runs | &&
                       |transaction /UI2/INVAL_CACHES. |.
    IF p_test = abap_true.
      add( i_category = 'LP_CACHE' i_object = 'USER' i_name = user( ) i_follow = abap_true
           i_info = COND string( WHEN lv_global = abap_true
                                 THEN |After the launchpad changes: all launchpad caches are cleared | &&
                                      |(report /UI2/INVALIDATE_GLOBAL_CACHES) - all users load the launchpad | &&
                                      |once more, the first start is slower. |
                                 ELSE lv_no_auth ) && lv_reload ).
      RETURN.
    ENDIF.
    DATA(lv_failed) = abap_false.
    IF lv_global = abap_true.
      DATA(lt_msg) = mi_launchpad->clear_global_caches( ).
      IF line_exists( lt_msg[ type = 'E' ] ).
        lv_global = abap_false.
        lv_failed = abap_true.
      ENDIF.
    ENDIF.
    LOOP AT lt_user INTO DATA(lv_user).
      TRY.
          mi_launchpad->clear_user_cache( lv_user ).
        CATCH cx_root.
          lv_failed = abap_true.
      ENDTRY.
    ENDLOOP.
    TRY.
        mi_launchpad->delete_cache_token( ).
      CATCH cx_root.
        lv_failed = abap_true.
    ENDTRY.
    add( i_category = 'LP_CACHE' i_object = 'USER' i_name = user( ) i_follow = abap_true
         i_info = COND string( WHEN lv_global = abap_true
                                 THEN |All launchpad caches cleared (report /UI2/INVALIDATE_GLOBAL_CACHES) - | &&
                                      |all users load the launchpad once more, the first start is slower. |
                               WHEN lv_failed = abap_true
                                 THEN |Launchpad caches not (fully) cleared - run transaction /UI2/INVAL_CACHES. |
                               ELSE lv_no_auth ) && lv_reload ).
    " not all caches cleared (an error, or no authorization for the global report): FAILED marks
    " the row, so callers show it as a warning - the users of others see the change later
    mt_rows[ lines( mt_rows ) ]-failed = xsdbool( lv_global = abap_false ).
  ENDMETHOD.


  METHOD return_errors.
    LOOP AT it_return INTO DATA(ls_return) WHERE type CA 'EAX'.
      r = |{ r } / { ls_return-message }|.
    ENDLOOP.
  ENDMETHOD.


  METHOD create_role.
    DATA(lv_no_request) = role_request_error( ).
    IF lv_no_request IS NOT INITIAL.
      r = fail( |ERROR: role { p_role } not changed - { lv_no_request }| ).
      RETURN.
    ENDIF.
    DATA(lt_missing) = role_missing_catalogs( ).
    DATA(lv_record) = role_rec( abap_true ).
    DATA(lt_dupes) = duplicate_nodes( ).
    DATA(lt_jobs) = missing_jobs( ).
    DATA(lt_dead) = dead_jobs( ).
    IF i_test = abap_true.
      r = |Role { p_role }: create if missing| &&
          COND string( WHEN ms_content-catalogs IS INITIAL THEN ``
                       WHEN lt_missing IS NOT INITIAL
                       THEN |, catalog(s) { concat_lines_of( table = lt_missing sep = `, ` ) } into the menu|
                       ELSE |, catalog(s) { concat_lines_of( table = menu_catalogs( ) sep = `, ` ) } in the menu | &&
                            |calculated again| ) &&
          COND string( WHEN lt_dupes IS NOT INITIAL
                       THEN |, { lines( lt_dupes ) } technical catalog node(s) next to business catalog | &&
                            |{ p_bcat } removed| ) &&
          COND string( WHEN lt_jobs IS NOT INITIAL
                       THEN |, job catalog(s) { job_names( lt_jobs ) } into the menu| ) &&
          COND string( WHEN lt_dead IS NOT INITIAL
                       THEN |, deleted job catalog(s) { job_names( lt_dead ) } out of the menu| ) &&
          |, SU24 authorizations merged (no *)| &&
          COND string( WHEN role_exists( ) = abap_true AND role_lacks( ) IS NOT INITIAL
                       THEN |, missing: { concat_lines_of( table = role_lacks( ) sep = `, ` ) }| ) &&
          COND string( WHEN role_exists( ) = abap_true AND lost_values( ) IS NOT INITIAL
                       THEN |, dropped (SU24 no longer proposes them): | &&
                            |{ concat_lines_of( table = lost_values( ) sep = `, ` ) }| ) &&
          |, generate profile (only without open fields){ lv_record }{ delete_jobs( ) }|.
      RETURN.
    ENDIF.
    DATA lt_return TYPE bapirettab.

    " with P_BCAT the role calculates its apps from the business catalog: fill a local one first
    " (nothing to do if BCAT_UPDATE ran already) - a caller may run the findings in any order
    IF use_bcat( ) = abap_true.
      DATA(lv_bcat_page) = |X-SAP-UI2-CATALOGPAGE:{ p_bcat }|.
      SELECT SINGLE @abap_true FROM /ui2/pb_c_page WHERE id = @lv_bcat_page INTO @DATA(lv_bcat_conf).
      IF lv_bcat_conf = abap_false.
        DATA(lv_bcat) = fill_bcat( abap_false ).
        IF mv_failed = abap_true.
          r = lv_bcat.
          RETURN.
        ENDIF.
      ENDIF.
    ENDIF.

    IF role_exists( ) = abap_false.
      IF p_newrol = abap_false.
        r = fail( |ERROR: role { p_role } missing (option "create if missing" is off)| ).
        RETURN.
      ENDIF.
      DATA(lv_text) = COND string( WHEN p_rolds IS NOT INITIAL THEN condense( p_rolds )
                                   WHEN ms_content-catalogs IS INITIAL
                                   THEN |Application jobs: { job_names( content_jobs( ) ) }|
                                   ELSE |Launchpad apps: { concat_lines_of( table = VALUE string_table(
                                          FOR ls_c IN ms_content-catalogs ( ls_c-id ) ) sep = `, ` ) }| ).
      mi_role->create( EXPORTING i_role = p_role i_text = lv_text i_mark = c_role_mark i_request = p_rltrk
                       IMPORTING e_rc = DATA(lv_create_rc) et_return = lt_return ).
      IF lv_create_rc <> 0.
        r = fail( |ERROR: role not created ({ lv_create_rc }){ return_errors( lt_return ) }| ).
        RETURN.
      ENDIF.
    ENDIF.

    " PFCG takes the services of a catalog from the UI5 application index: after a new deployment
    " it may not be calculated yet (periodic job) - calculate it for the apps of the content
    DATA(lv_index) = ``.
    LOOP AT ms_content-apps INTO DATA(ls_app) WHERE bsp IS NOT INITIAL.
      DATA(lv_bsp) = to_upper( ls_app-bsp ).
      SELECT SINGLE @abap_true FROM /ui5/appidx WHERE bsp_appl_name = @lv_bsp INTO @DATA(lv_indexed).
      CHECK sy-subrc <> 0.
      DATA(lv_index_result) = app_index( lv_bsp ).
      IF lv_index_result CS `ERROR`.
        lv_index = lv_index && lv_index_result.
      ENDIF.
    ENDLOOP.

    " catalogs into the menu; for catalogs already there the apps are calculated again (an earlier
    " run may have added the catalog before the application index or SU24 existed)
    DATA(lt_nodes) = menu_nodes( menu_catalogs( ) ).
    IF lt_missing IS NOT INITIAL OR lt_nodes IS NOT INITIAL OR lt_dupes IS NOT INITIAL OR lt_jobs IS NOT INITIAL
    OR lt_dead IS NOT INITIAL.
      mi_role->open_menu( EXPORTING i_role = p_role IMPORTING e_open = DATA(lv_open) et_return = lt_return ).
      IF lv_open = abap_false.
        r = fail( |ERROR: role menu not changeable{ return_errors( lt_return ) }| ).
        RETURN.
      ENDIF.
      " technical catalog nodes next to P_BCAT go first: PFCG lists a service once per role, so the
      " business catalog node gets the services when it is calculated afterwards
      LOOP AT lt_dupes INTO DATA(lv_dupe).
        APPEND LINES OF VALUE bapirettab( FOR ls_d IN mi_role->delete_node( lv_dupe ) WHERE ( type = 'E' OR type = 'A' ) ( ls_d ) )
          TO lt_return.
      ENDLOOP.
      " job catalogs deleted meanwhile
      LOOP AT lt_dead INTO DATA(ls_dead).
        LOOP AT own_nodes( ls_dead-hash ) INTO DATA(lv_dead_node).
          APPEND LINES OF VALUE bapirettab( FOR ls_dd IN mi_role->delete_node( lv_dead_node ) WHERE ( type = 'E' OR type = 'A' ) ( ls_dd ) )
            TO lt_return.
        ENDLOOP.
      ENDLOOP.
      LOOP AT lt_nodes INTO DATA(lv_node).
        " "data not changed" (S#302) is fine; errors are reported below
        APPEND LINES OF VALUE bapirettab( FOR ls_u IN mi_role->calculate_node( lv_node ) WHERE ( type = 'E' OR type = 'A' ) ( ls_u ) )
          TO lt_return.
      ENDLOOP.
      LOOP AT lt_missing INTO DATA(lv_catalog).
        " menu text (required): catalog title in the logon language, else English, else the ID; the
        " business catalog takes the title of the (first) technical catalog
        DATA(lv_title_of) = COND string( WHEN lv_catalog = p_bcat AND ms_content-catalogs IS NOT INITIAL
                                         THEN ms_content-catalogs[ 1 ]-id ELSE lv_catalog ).
        DATA(lv_node_text) = VALUE #( ms_content-catalogs[ id = lv_title_of ]-titles[ langu = sy-langu ]-title
                                      DEFAULT VALUE #( ms_content-catalogs[ id = lv_title_of ]-titles[ langu = 'E' ]-title
                                                       DEFAULT lv_catalog ) ).
        APPEND LINES OF mi_role->add_catalog( i_catalog = lv_catalog i_text = lv_node_text ) TO lt_return.
      ENDLOOP.
      LOOP AT lt_jobs INTO DATA(ls_job).
        APPEND LINES OF mi_role->add_job( ls_job ) TO lt_return.
      ENDLOOP.
      IF p_rltrk IS NOT INITIAL.
        TRY.
            APPEND LINES OF mi_role->record_menu( p_rltrk ) TO lt_return.
          CATCH cx_root INTO DATA(lx_request).
            APPEND VALUE #( type = 'E' message = lx_request->get_text( ) ) TO lt_return.
        ENDTRY.
      ENDIF.
      APPEND LINES OF mi_role->save_menu( ) TO lt_return.
    ENDIF.

    DATA(lt_dropped) = standard_values( ).
    generate_role( IMPORTING e_rc = DATA(lv_generate_rc) et_return = DATA(lt_generate) ).
    APPEND LINES OF lt_generate TO lt_return.
    DATA(lv_unrecorded) = record_role( ).
    " what the merge really dropped: standard values the role does not hold any more
    LOOP AT standard_values( ) INTO DATA(lv_kept).
      DELETE lt_dropped WHERE table_line = lv_kept.
    ENDLOOP.

    DATA(lt_still_missing) = role_missing_catalogs( ).
    DATA(lt_still_dupes)   = duplicate_nodes( ).
    DATA(lt_still_jobs)    = missing_jobs( ).
    DATA(lt_still_dead)    = dead_jobs( ).
    DATA(lv_in_menu) = concat_lines_of( sep = ` and ` table = VALUE string_table(
      ( LINES OF COND #( WHEN ms_content-catalogs IS NOT INITIAL
                         THEN VALUE string_table( ( |catalog(s) { concat_lines_of( table = menu_catalogs( ) sep = `, ` ) }| ) ) ) )
      ( LINES OF COND #( WHEN content_jobs( ) IS NOT INITIAL
                         THEN VALUE string_table( ( |job catalog(s) { job_names( content_jobs( ) ) }| ) ) ) ) ) ).
    SELECT SINGLE profile FROM agr_1016 WHERE agr_name = @p_role INTO @DATA(lv_profile).
    DATA(lv_has_profile) = xsdbool( sy-subrc = 0 ).
    SELECT COUNT(*) FROM agr_1251 WHERE agr_name = @p_role AND deleted = @space INTO @DATA(lv_values).
    DATA(lt_open) = open_fields( ).
    DATA(lt_still_lacks) = role_lacks( ).
    r = COND #( WHEN lt_still_missing IS INITIAL AND lt_still_dupes IS INITIAL AND lv_has_profile = abap_true
                 AND lt_still_lacks IS INITIAL AND lt_still_jobs IS INITIAL AND lt_still_dead IS INITIAL
                  THEN |Role { p_role }: { lv_in_menu } in the menu, { lv_values } authorization value(s)| &&
                       COND string( WHEN lt_dead IS NOT INITIAL
                                    THEN |, deleted job catalog(s) { job_names( lt_dead ) } removed| ) &&
                       COND string( WHEN lt_open IS INITIAL AND lv_generate_rc = 0
                                    THEN |, profile { lv_profile } generated|
                                    WHEN lt_open IS INITIAL
                                    THEN |, profile not generated{ return_errors( lt_generate ) }| ) &&
                       role_rec( abap_false ) &&
                       COND string( WHEN lt_dropped IS NOT INITIAL
                                    THEN |; dropped (SU24 no longer proposes them): | &&
                                         |{ concat_lines_of( table = lt_dropped sep = `, ` ) }| ) &&
                       COND string( WHEN lt_open IS NOT INITIAL
                                    THEN |; open field(s) { concat_lines_of( table = lt_open sep = `, ` ) } | &&
                                         |- { profile_state( ) }| ) &&
                       delete_jobs( )
                ELSE fail( |ERROR: role { p_role } incomplete (catalogs missing: | &&
                     |{ concat_lines_of( table = lt_still_missing sep = `, ` ) }; job catalogs missing: | &&
                     |{ job_names( lt_still_jobs ) }; deleted job catalogs still there: { job_names( lt_still_dead ) }; | &&
                     |SU24 not covered: | &&
                     |{ concat_lines_of( table = lt_still_lacks sep = `, ` ) }; technical catalog node(s) next to | &&
                     |{ p_bcat }: { lines( lt_still_dupes ) }; profile: { lv_profile }; | &&
                     |generation rc { lv_generate_rc }){ return_errors( lt_return ) }| ) ) && lv_index.
    IF lv_unrecorded IS NOT INITIAL.
      r = unrecorded( i_result = r i_reason = lv_unrecorded ).
    ENDIF.
  ENDMETHOD.


  METHOD generate_role.
    " authorizations from the menu (SU24 default values of the services) merged with the existing
    " ones - values maintained in PFCG stay. No * anywhere: a field without a default value stays
    " open for the role administration (e.g. which processes). Profile generated.
    mi_role->generate( EXPORTING i_role = p_role i_request = p_rltrk IMPORTING e_rc = e_rc et_return = et_return ).
  ENDMETHOD.


  METHOD remove_menu.
    " role of another origin, or a part of a project (detect_uninstall_role): the catalog nodes of the
    " content leave the menu, the authorizations are merged again (those of the catalogs become
    " inactive), the role stays. A part: the node of P_BCAT is calculated again, so the services of the
    " apps whose references UNINST_BCAT removed leave the role as well
    DATA(lt_calculate) = COND string_table( WHEN p_part = abap_true THEN bcat_nodes( ) ).
    DATA(lv_no_request) = role_request_error( ).
    IF lv_no_request IS NOT INITIAL.
      r = fail( |ERROR: role { p_role } not changed - { lv_no_request }| ).
      RETURN.
    ENDIF.
    DATA(lv_record) = role_rec( abap_true ).
    DATA(lt_nodes) = menu_nodes( content_catalogs( abap_true ) ).
    DATA(lt_job_nodes) = job_nodes( ).
    IF i_test = abap_true.
      r = |Remove { lines( lt_nodes ) } catalog node(s) and { lines( lt_job_nodes ) } job catalog(s) | &&
          |{ COND string( WHEN lt_job_nodes IS NOT INITIAL THEN |({ job_names( content_jobs( abap_true ) ) }) | ) }| &&
          |from the menu of { p_role }, | &&
          |{ COND string( WHEN lt_calculate IS NOT INITIAL THEN |calculate { p_bcat } again, | ) }merge authorizations, | &&
          |generate profile - the role stays (PFCG API){ lv_record }|.
      RETURN.
    ENDIF.
    DATA lt_return TYPE bapirettab.
    mi_role->open_menu( EXPORTING i_role = p_role IMPORTING e_open = DATA(lv_open) et_return = lt_return ).
    IF lv_open = abap_false.
      r = fail( |ERROR: role menu not changeable{ return_errors( lt_return ) }| ).
      RETURN.
    ENDIF.
    APPEND LINES OF lt_job_nodes TO lt_nodes.
    LOOP AT lt_nodes INTO DATA(lv_node).
      APPEND LINES OF mi_role->delete_node( lv_node ) TO lt_return.
    ENDLOOP.
    LOOP AT lt_calculate INTO DATA(lv_calculate).
      APPEND LINES OF VALUE bapirettab( FOR ls_u IN mi_role->calculate_node( lv_calculate ) WHERE ( type = 'E' OR type = 'A' ) ( ls_u ) )
        TO lt_return.
    ENDLOOP.
    IF p_rltrk IS NOT INITIAL.
      TRY.
          APPEND LINES OF mi_role->record_menu( p_rltrk ) TO lt_return.
        CATCH cx_root INTO DATA(lx_request).
          APPEND VALUE #( type = 'E' message = lx_request->get_text( ) ) TO lt_return.
      ENDTRY.
    ENDIF.
    APPEND LINES OF mi_role->save_menu( ) TO lt_return.
    generate_role( IMPORTING e_rc = DATA(lv_generate_rc) et_return = DATA(lt_generate) ).
    APPEND LINES OF lt_generate TO lt_return.
    DATA(lv_unrecorded) = record_role( ).
    " services the business catalog no longer has must not stay in the role
    DATA(lv_differs) = COND string( WHEN lt_calculate IS NOT INITIAL THEN menu_differs( ) ).
    IF lv_differs CP '(services*' AND lv_differs NP '*gone: 0)'.
      r = fail( |ERROR: menu of { p_role } still differs from { p_bcat } { lv_differs }{ return_errors( lt_return ) }| ).
      RETURN.
    ENDIF.
    r = COND #( WHEN menu_nodes( content_catalogs( abap_true ) ) IS INITIAL AND job_nodes( ) IS INITIAL
                 AND role_exists( ) = abap_true
                  THEN |Catalog node(s) and job catalog(s) removed from the menu of { p_role }, authorizations merged | &&
                       |(generation rc { lv_generate_rc }){ role_rec( abap_false ) }| &&
                       COND string( WHEN open_fields( ) IS NOT INITIAL THEN |; open field(s) - { profile_state( ) }| )
                ELSE fail( |ERROR: catalog node(s) or job catalog(s) still in the menu of { p_role }{ return_errors( lt_return ) }| ) ).
    IF lv_unrecorded IS NOT INITIAL.
      r = unrecorded( i_result = r i_reason = lv_unrecorded ).
    ENDIF.
  ENDMETHOD.


  METHOD delete_role.
    " only a role this report created (detect_uninstall_basis); with its assignments and profile
    DATA(lv_no_request) = role_request_error( ).
    IF lv_no_request IS NOT INITIAL.
      r = fail( |ERROR: role { p_role } not changed - { lv_no_request }| ).
      RETURN.
    ENDIF.
    DATA(lv_record) = role_rec( abap_true ).
    IF i_test = abap_true.
      r = |Delete role { p_role } incl. user assignments and profile (PFCG API){ lv_record }|.
      RETURN.
    ENDIF.
    " first into the request: a role that is gone cannot be recorded any more
    DATA(lv_unrecorded) = record_role( ).
    IF lv_unrecorded IS NOT INITIAL.
      r = fail( |ERROR: role { p_role } not deleted - { lv_unrecorded }| ).
      RETURN.
    ENDIF.
    mi_role->delete( EXPORTING i_role = p_role i_request = p_rltrk IMPORTING e_rc = DATA(lv_rc) e_error = DATA(lv_error) ).
    r = COND #( WHEN role_exists( ) = abap_false AND lv_rc = 0 AND lv_error IS INITIAL
                  THEN |Role { p_role } deleted{ role_rec( abap_false ) }|
                ELSE fail( |ERROR: role { p_role } not deleted (rc { lv_rc }, flag { lv_error })| ) ).
  ENDMETHOD.


  METHOD app_chips.
    " IDs of the catalog chips (tile, target mapping) of the apps of the content in their technical
    " catalog: target mapping <app ID>_TM, tile with the stable tile ID of create_lp_app
    LOOP AT ms_content-apps INTO DATA(ls_app).
      DATA(lv_prefix) = |X-SAP-UI2-PAGE:X-SAP-UI2-CATALOGPAGE:{ ls_app-catalog }:|.
      DATA(lv_key)    = |{ ls_app-catalog }\|{ ls_app-semantic_object }\|{ ls_app-action }|.
      SELECT SINGLE app_id FROM sui_tm_mm_app
        WHERE cat_id = @ls_app-catalog AND sem_obj = @ls_app-semantic_object AND sem_act = @ls_app-action
        INTO @DATA(lv_app_id).
      IF sy-subrc = 0.
        APPEND |{ lv_prefix }{ lv_app_id }_TM| TO rt.
      ENDIF.
      APPEND |{ lv_prefix }{ stable_id( lv_key ) }_TM| TO rt.
      APPEND |{ lv_prefix }{ stable_id( |{ lv_key }\|TILE| ) }| TO rt.
      CLEAR lv_app_id.
    ENDLOOP.
    SORT rt.
    DELETE ADJACENT DUPLICATES FROM rt.
  ENDMETHOD.


  METHOD fill_bcat.
    " business catalog P_BCAT in the customizing layer of THIS client: one reference per tile and
    " target mapping of the technical catalog(s); references to apps that no longer exist are removed,
    " other entries stay. Uninstall (I_UNINST): the references to the apps of the content (all
    " references to the technical catalog(s) if the content has no apps) go as well. SAP's page
    " builder API (/UI2/CL_PB_API_CATALOG_PUB) with transport recording off: LOCAL, not transported
    " - repeat in every client. Reference IDs are stable (same business catalog and app = same ID).
    " Empty result: nothing to do
    DATA lt_chip  TYPE /ui2/if_pb_api_catalog_extend=>tp_t_chip.
    DATA lt_title TYPE /ui2/if_pb_api_catalog_extend=>tp_t_langu_title.
    DATA lv_added   TYPE i.
    DATA lv_removed TYPE i.
    DATA lv_retitled TYPE i.
    DATA lv_titles TYPE string.
    " title: that of the (first) technical catalog, as in the role menu; a title equal to the ID
    " (set by earlier versions) is replaced, other titles stay
    DATA lt_content_title TYPE /ui2/if_pb_api_catalog_extend=>tp_t_langu_title.
    IF ms_content-catalogs IS NOT INITIAL.
      lt_content_title = VALUE #( FOR ls_ct IN ms_content-catalogs[ 1 ]-titles
                                  ( langu = ls_ct-langu title = ls_ct-title ) ).
    ENDIF.
    DATA(lv_id_title) = condense( CONV string( p_bcat ) ).
    DATA(lv_page) = |X-SAP-UI2-CATALOGPAGE:{ p_bcat }|.
    SELECT SINGLE @abap_true FROM /ui2/pb_c_pagem WHERE id = @lv_page INTO @DATA(lv_exists).
    IF lv_exists = abap_false AND ( i_uninst = abap_true OR p_newbct = abap_false ).
      RETURN.
    ENDIF.
    DATA(lt_app_chips) = COND string_table( WHEN i_uninst = abap_true THEN app_chips( ) ).
    TRY.
        mi_launchpad->open_bcat( lv_page ).
        IF lv_exists = abap_true.
          mi_launchpad->read_bcat( IMPORTING et_chip = lt_chip et_title = lt_title ).
          " replaced: a title equal to the ID, and a copy of the English title in a language the
          " content has its own title for (the launchpad's fallback row)
          DATA(lv_english) = VALUE string( lt_content_title[ langu = 'E' ]-title OPTIONAL ).
          LOOP AT lt_title ASSIGNING FIELD-SYMBOL(<ls_title>).
            DATA(lv_own) = VALUE string( lt_content_title[ langu = <ls_title>-langu ]-title OPTIONAL ).
            CHECK <ls_title>-title = lv_id_title
               OR ( <ls_title>-langu <> 'E' AND lv_own IS NOT INITIAL AND lv_own <> lv_english
                    AND <ls_title>-title = lv_english ).
            DATA(lv_better) = COND string( WHEN lv_own IS NOT INITIAL THEN lv_own ELSE lv_english ).
            IF lv_better IS NOT INITIAL AND lv_better <> <ls_title>-title.
              lv_titles = |{ lv_titles }{ COND string( WHEN lv_titles IS NOT INITIAL THEN `, ` ) }| &&
                          |{ <ls_title>-langu } '{ <ls_title>-title }' -> '{ lv_better }'|.
              <ls_title>-title = lv_better.
              lv_retitled += 1.
            ENDIF.
          ENDLOOP.
          " a language of the content the business catalog has no own title for
          LOOP AT lt_content_title INTO DATA(ls_content_title).
            CHECK NOT line_exists( lt_title[ langu = ls_content_title-langu ] ).
            lv_titles = |{ lv_titles }{ COND string( WHEN lv_titles IS NOT INITIAL THEN `, ` ) }| &&
                        |{ ls_content_title-langu } new '{ ls_content_title-title }'|.
            INSERT ls_content_title INTO TABLE lt_title.
            lv_retitled += 1.
          ENDLOOP.
        ELSE.
          lt_title = COND #( WHEN lt_content_title IS NOT INITIAL THEN lt_content_title
                             ELSE VALUE #( ( langu = sy-langu title = lv_id_title ) ) ).
        ENDIF.
        LOOP AT ms_content-catalogs INTO DATA(ls_catalog).
          DATA(lv_tech)   = |X-SAP-UI2-CATALOGPAGE:{ ls_catalog-id }|.
          DATA(lv_prefix) = |X-SAP-UI2-PAGE:{ lv_tech }:|.
          SELECT id, basechipid FROM /ui2/pb_c_chip WHERE parentid = @lv_tech INTO TABLE @DATA(lt_tech).
          LOOP AT lt_chip INTO DATA(ls_chip) WHERE ref_chip_id CP |{ lv_prefix }*|.
            IF NOT line_exists( lt_tech[ id = ls_chip-ref_chip_id ] )
            OR ( i_uninst = abap_true AND ( ms_content-apps IS INITIAL
                                            OR line_exists( lt_app_chips[ table_line = ls_chip-ref_chip_id ] ) ) ).
              DELETE TABLE lt_chip FROM ls_chip.
              lv_removed += 1.
            ENDIF.
          ENDLOOP.
          CHECK i_uninst = abap_false.
          LOOP AT lt_tech INTO DATA(ls_tech).
            CHECK NOT line_exists( lt_chip[ ref_chip_id = CONV string( ls_tech-id ) ] ).
            DATA(lv_id) = stable_id( |{ lv_page }\|{ ls_tech-id }| ).
            IF lv_id IS INITIAL.
              lv_id = cl_system_uuid=>create_uuid_c32_static( ).
            ENDIF.
            INSERT VALUE #( id           = |X-SAP-UI2-PAGE:{ lv_page }:{ lv_id }|
                            base_chip_id = ls_tech-basechipid
                            ref_chip_id  = ls_tech-id ) INTO TABLE lt_chip.
            lv_added += 1.
          ENDLOOP.
        ENDLOOP.
        IF lv_added = 0 AND lv_removed = 0 AND lv_retitled = 0.
          RETURN.
        ENDIF.
        r = |Business catalog { p_bcat }{ COND string( WHEN lv_exists = abap_false THEN ` (new)` ) }: | &&
            |{ lv_added } reference(s) to add, { lv_removed } to remove| &&
            |{ COND string( WHEN lv_retitled > 0 THEN |, title from the technical catalog ({ lv_titles })| ) } - LOCAL in client { sy-mandt }, | &&
            |not transported|.
        IF i_test = abap_true.
          RETURN.
        ENDIF.
        mi_launchpad->write_bcat( it_chip = lt_chip it_title = lt_title ).
        r = |Business catalog { p_bcat }{ COND string( WHEN lv_exists = abap_false THEN ` created` ) }: | &&
            |{ lv_added } reference(s) added, { lv_removed } removed| &&
            |{ COND string( WHEN lv_retitled > 0 THEN |, title from the technical catalog ({ lv_titles })| ) } - LOCAL in client { sy-mandt }, | &&
            |not transported|.
      CATCH cx_root INTO DATA(lx).
        r = fail( |ERROR business catalog { p_bcat }: { exception_text( lx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD assign_role.
    DATA(lv_user) = user( ).
    IF i_test = abap_true.
      r = |Add role { p_role } to user { lv_user } (valid from today, other roles stay), user comparison|.
      RETURN.
    ENDIF.
    mi_role->assign( EXPORTING it_assignment  = VALUE #( ( agr_name = p_role uname = lv_user from_dat = sy-datum
                                                           to_dat = '99991231' ) )
                     IMPORTING e_rc           = DATA(lv_rc)
                               e_unauthorized = DATA(lv_unauthorized)
                               e_locked       = DATA(lv_locked)
                               e_unknown      = DATA(lv_unknown) ).
    mi_role->compare_users( p_role ).
    " the launchpad caches the catalogs per user
    TRY.
        mi_launchpad->clear_user_cache( lv_user ).
      CATCH cx_root.
    ENDTRY.

    DATA(lv_profile) = active_profile( ).
    SELECT SINGLE @abap_true FROM agr_users
      WHERE agr_name = @p_role AND uname = @lv_user AND to_dat >= @sy-datum
      INTO @DATA(lv_assigned).
    SELECT SINGLE @abap_true FROM ust04 WHERE bname = @lv_user AND profile = @lv_profile
      INTO @DATA(lv_compared).
    r = COND #( WHEN lv_assigned = abap_true AND lv_compared = abap_true
                  THEN |Role { p_role } assigned to { lv_user }, profile { lv_profile } in the user master, cache cleared|
                WHEN lv_assigned = abap_true AND lv_profile IS INITIAL
                  THEN |Role { p_role } assigned to { lv_user }, but it grants nothing yet: { profile_state( ) }|
                WHEN lv_assigned = abap_true
                  THEN fail( |ERROR: role assigned, but profile { lv_profile } not in the user master (run PFUD)| )
                WHEN lv_rc = 1 THEN fail( `ERROR: central user administration active - assign in the CUA` )
                WHEN lv_unauthorized = abap_true THEN fail( `ERROR: no authorization to assign the role` )
                WHEN lv_locked = abap_true THEN fail( `ERROR: user or role locked` )
                WHEN lv_unknown = abap_true THEN fail( `ERROR: user or role does not exist` )
                ELSE fail( |ERROR: not assigned, no reason returned (rc { lv_rc }) - probably S_USER_SAS | &&
                           |activity 22 for { p_role }: see transaction SU53| ) ).
  ENDMETHOD.


  METHOD unassign_role.
    " removes every assignment of P_ROLE to P_USER (PRGN_USER_ASSIGNMENT_CHANGE, the function the
    " PFCG RFC functions call - without their message popup), then the user comparison
    DATA(lv_user) = user( ).
    IF i_test = abap_true.
      r = |Remove role { p_role } from user { lv_user } (other roles stay), user comparison, clear launchpad cache|.
      RETURN.
    ENDIF.
    DATA lt_delete TYPE lif_role=>tt_assignment.
    SELECT agr_name, uname, from_dat, to_dat FROM agr_users
      WHERE agr_name = @p_role AND uname = @lv_user
      INTO CORRESPONDING FIELDS OF TABLE @lt_delete.
    IF lt_delete IS INITIAL.
      r = `Not assigned (nothing to do)`.
      RETURN.
    ENDIF.
    mi_role->unassign( EXPORTING it_assignment  = lt_delete
                       IMPORTING e_rc           = DATA(lv_rc)
                                 e_unauthorized = DATA(lv_unauthorized)
                                 e_locked       = DATA(lv_locked)
                                 et_return      = DATA(lt_return) ).
    mi_role->compare_users( p_role ).
    TRY.
        mi_launchpad->clear_user_cache( lv_user ).
      CATCH cx_root.
    ENDTRY.
    SELECT SINGLE @abap_true FROM agr_users WHERE agr_name = @p_role AND uname = @lv_user
      INTO @DATA(lv_still).
    r = COND #( WHEN lv_still = abap_false AND lv_rc = 0 THEN |Role { p_role } removed from { lv_user }|
                WHEN lv_unauthorized = abap_true THEN fail( `ERROR: no authorization to change the assignment` )
                WHEN lv_locked = abap_true THEN fail( `ERROR: user or role locked` )
                ELSE fail( |ERROR: assignment not removed (rc { lv_rc }){ return_errors( lt_return ) }| ) ).
  ENDMETHOD.


  METHOD catalog_references.
    " other catalog pages (business catalogs of the role administration) that reference tiles or
    " target mappings of the technical catalog I_CATALOG, as "name (count), ..."; with I_BROKEN only
    " references whose target is gone. Read-only, SAP's page builder tables
    TYPES: BEGIN OF ty_ref,
             parentid        TYPE /ui2/pb_c_chip-parentid,
             referencechipid TYPE /ui2/pb_c_chip-referencechipid,
           END OF ty_ref.
    DATA lt_refs TYPE STANDARD TABLE OF ty_ref WITH EMPTY KEY.
    DATA(lv_page)   = |X-SAP-UI2-CATALOGPAGE:{ i_catalog }|.
    DATA(lv_prefix) = replace( val = |X-SAP-UI2-PAGE:{ lv_page }:| sub = `_` with = `#_` occ = 0 ) && `%`.
    SELECT parentid, referencechipid FROM /ui2/pb_c_chip
      WHERE referencechipid LIKE @lv_prefix ESCAPE '#' AND parentid <> @lv_page
      INTO CORRESPONDING FIELDS OF TABLE @lt_refs.
    SELECT parentid, referencechipid FROM /ui2/pb_c_chipm
      WHERE referencechipid LIKE @lv_prefix ESCAPE '#' AND parentid <> @lv_page
      APPENDING CORRESPONDING FIELDS OF TABLE @lt_refs.
    SORT lt_refs BY parentid referencechipid.
    DELETE ADJACENT DUPLICATES FROM lt_refs COMPARING parentid referencechipid.

    DATA lv_last  TYPE string.
    DATA lv_count TYPE i.
    LOOP AT lt_refs INTO DATA(ls_ref).
      IF i_broken = abap_true.
        SELECT SINGLE @abap_true FROM /ui2/pb_c_chip
          WHERE id = @ls_ref-referencechipid AND parentid = @lv_page
          INTO @DATA(lv_found).
        IF sy-subrc = 0.
          CLEAR lv_found.
          CONTINUE.
        ENDIF.
      ENDIF.
      DATA(lv_name) = replace( val = CONV string( ls_ref-parentid ) sub = `X-SAP-UI2-CATALOGPAGE:` with = `` ).
      IF lv_name <> lv_last AND lv_last IS NOT INITIAL.
        r = |{ r }{ COND string( WHEN r IS NOT INITIAL THEN `, ` ) }{ lv_last } ({ lv_count })|.
        CLEAR lv_count.
      ENDIF.
      lv_last  = lv_name.
      lv_count = lv_count + 1.
    ENDLOOP.
    IF lv_last IS NOT INITIAL.
      r = |{ r }{ COND string( WHEN r IS NOT INITIAL THEN `, ` ) }{ lv_last } ({ lv_count })|.
    ENDIF.
  ENDMETHOD.


  METHOD app_index.
    " UI5 app index of the BSP application (SAP report): the launchpad finds a new app, browsers load
    " the new version of a changed one. P_ALL is hidden and preset with X - then P_REPO is ignored and
    " only entries older than 24 hours are calculated. The report raises nothing (missing
    " authorization, upgrade running): the index entry tells
    DATA(lv_bsp) = to_upper( i_bsp ).
    DATA lv_start TYPE timestamp. " full seconds like UPDATED_ON
    SELECT SINGLE @abap_true FROM o2appl WHERE applname = @lv_bsp INTO @DATA(lv_exists).
    CHECK sy-subrc = 0.
    TRY.
        GET TIME STAMP FIELD lv_start.
        mi_launchpad->calculate_app_index( lv_bsp ).
        SELECT SINGLE updated_on, ui5_rep_error FROM /ui5/appidx WHERE bsp_appl_name = @lv_bsp
          INTO @DATA(ls_index).
        IF sy-subrc <> 0 OR ls_index-updated_on < lv_start.
          r = fail( |; ERROR: UI5 app index of { lv_bsp } not recalculated - run /UI5/APP_INDEX_CALCULATE for | &&
                    |this repository (authorization S_SUISUPRT or S_DEVELOP, activity 02)| ).
        ELSEIF ls_index-ui5_rep_error = abap_true.
          r = fail( |; ERROR: UI5 app index of { lv_bsp } recalculated with errors - run | &&
                    |/UI5/APP_INDEX_CALCULATE for this repository, its log names them| ).
        ELSE.
          r = `; UI5 app index recalculated`.
        ENDIF.
      CATCH cx_root INTO DATA(lx_idx).
        r = fail( |; ERROR app index: { exception_text( lx_idx ) }| ).
    ENDTRY.
  ENDMETHOD.


  METHOD stable_id.
    " 32 hex characters like the IDs SAP generates, but always the same for the same key
    TRY.
        cl_abap_message_digest=>calculate_hash_for_char( EXPORTING if_algorithm  = 'MD5'
                                                                   if_data       = i_key
                                                         IMPORTING ef_hashstring = DATA(lv_hash) ).
        r = to_upper( lv_hash ).
      CATCH cx_abap_message_digest.
        CLEAR r.   " empty: the launchpad API generates random IDs
    ENDTRY.
  ENDMETHOD.


  METHOD exception_text.
    " text of the exception plus its detail messages (the launchpad API puts the CTS messages
    " into MT_ADDITIONAL_MESSAGES)
    r = ix->get_text( ).
    FIELD-SYMBOLS <lt_messages> TYPE ANY TABLE.
    ASSIGN ix->('MT_ADDITIONAL_MESSAGES') TO <lt_messages>.
    IF sy-subrc = 0.
      LOOP AT <lt_messages> ASSIGNING FIELD-SYMBOL(<ls_message>).
        ASSIGN COMPONENT 'PLAINTEXT' OF STRUCTURE <ls_message> TO FIELD-SYMBOL(<lv_text>).
        IF sy-subrc = 0 AND <lv_text> IS NOT INITIAL.
          r = |{ r } / { <lv_text> }|.
        ENDIF.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.


  METHOD role_rec.
    " roles are client customizing. After the change the request is read: PFCG reports no error when it
    " records nothing
    IF p_rltrk IS INITIAL.
      r = `, not recorded (no request)`.
      RETURN.
    ENDIF.
    SELECT SINGLE cccoractiv FROM t000 WHERE mandt = @sy-mandt INTO @DATA(lv_cccoractiv).
    IF i_test = abap_true.
      r = COND #( WHEN role_recordable( ) = abap_false
                  THEN |, not recorded (client { sy-mandt } allows no transports, T000 setting { lv_cccoractiv })|
                  ELSE |, record in { p_rltrk }| ).
      RETURN.
    ENDIF.
    DATA(lv_request) = role_request( ).
    r = COND #( WHEN lv_request = p_rltrk THEN |, recorded in { p_rltrk }|
                WHEN lv_request IS NOT INITIAL
                THEN |, recorded in { lv_request }, which holds the role already, not in { p_rltrk }|
                ELSE |, not recorded: { p_rltrk } holds no entry for role { p_role } | &&
                     |(client { sy-mandt }, T000 recording setting '{ lv_cccoractiv }')| ).
  ENDMETHOD.


  METHOD role_recordable.
    CHECK p_rltrk IS NOT INITIAL.
    SELECT SINGLE cccoractiv FROM t000 WHERE mandt = @sy-mandt INTO @DATA(lv_cccoractiv).
    r = xsdbool( lv_cccoractiv <> '2' AND lv_cccoractiv <> '3' ).
  ENDMETHOD.


  METHOD role_request_error.
    CHECK role_recordable( ) = abap_true.
    SELECT SINGLE trfunction, trstatus FROM e070 WHERE trkorr = @p_rltrk INTO @DATA(ls_request).
    IF sy-subrc <> 0 OR ls_request-trfunction NA 'QW' OR ls_request-trstatus NA 'DL'.
      r = |{ p_rltrk } is no open customizing request|.
    ENDIF.
  ENDMETHOD.


  METHOD role_request.
    DATA(lv_role) = CONV trobj_name( p_role ).
    " P_RLTRK may be a task: the entry may stand in any task of its request
    SELECT SINGLE strkorr FROM e070 WHERE trkorr = @p_rltrk INTO @DATA(lv_parent).
    DATA(lv_main) = COND trkorr( WHEN lv_parent IS NOT INITIAL THEN lv_parent ELSE p_rltrk ).
    SELECT SINGLE @abap_true FROM e071 AS o INNER JOIN e070 AS h ON h~trkorr = o~trkorr
      WHERE ( h~trkorr = @lv_main OR h~strkorr = @lv_main )
        AND o~pgmid = 'R3TR' AND o~object = 'ACGR' AND o~obj_name = @lv_role
      INTO @DATA(lv_recorded).
    IF lv_recorded = abap_true.
      r = p_rltrk.
      RETURN.
    ENDIF.
    " a client that records roles by itself keeps a role in the open request that holds it
    CHECK role_recordable( ) = abap_true.
    SELECT h~trkorr, h~strkorr FROM e071 AS o INNER JOIN e070 AS h ON h~trkorr = o~trkorr
      WHERE h~trstatus IN ( 'D', 'L' ) AND h~trfunction IN ( 'Q', 'W' )
        AND o~pgmid = 'R3TR' AND o~object = 'ACGR' AND o~obj_name = @lv_role
      ORDER BY h~trkorr
      INTO @DATA(ls_other) UP TO 1 ROWS.
      r = COND #( WHEN ls_other-strkorr IS NOT INITIAL THEN ls_other-strkorr ELSE ls_other-trkorr ).
    ENDSELECT.
  ENDMETHOD.


  METHOD record_role.
    " the functions that change the role record it only if the client setting applies to roles
    " (PRGN_CUST, CLIENT_SET_FOR_ROLES = YES); without that entry they ignore the request
    CHECK role_recordable( ) = abap_true AND role_request( ) <> p_rltrk.
    DATA(lv_errors) = return_errors( mi_role->record( i_role = p_role i_request = p_rltrk ) ).
    DATA(lv_request) = role_request( ).
    IF lv_request IS INITIAL OR ( lv_request <> p_rltrk AND lv_errors IS NOT INITIAL ).
      r = |not recorded in { p_rltrk }{ lv_errors }|.
    ENDIF.
  ENDMETHOD.


  METHOD unrecorded.
    r = fail( COND #( WHEN mv_failed = abap_true THEN |{ i_result }; role { i_reason }|
                      ELSE |ERROR: role { p_role } changed, but { i_reason } - record it in PFCG (Transport role); | &&
                           i_result ) ).
  ENDMETHOD.


  METHOD local_package.
    DATA(lv_name) = CONV sobj_name( i_name ).
    SELECT SINGLE devclass FROM tadir WHERE pgmid = 'R3TR' AND object = @i_object AND obj_name = @lv_name
      INTO @DATA(lv_package).
    IF sy-subrc <> 0.
      lv_package = i_default.
    ENDIF.
    CHECK lv_package IS NOT INITIAL.
    SELECT SINGLE korrflag FROM tdevc WHERE devclass = @lv_package INTO @DATA(lv_korrflag).
    IF sy-subrc = 0 AND lv_korrflag IS INITIAL.
      r = lv_package.
    ENDIF.
  ENDMETHOD.


  METHOD request.
    " the request for an API call: none for an object whose package records no changes (local
    " object) - an entry in P_TRKORR would block its release ("Local object is edited without a request")
    IF local_package( i_object = i_object i_name = i_name i_default = i_default ) IS INITIAL.
      r = p_trkorr.
    ENDIF.
  ENDMETHOD.


  METHOD rec.
    " whether the change goes into the request: only if the package of the object (or the package it
    " will get) records changes - otherwise the APIs change the object without recording it
    DATA(lv_package) = local_package( i_object = i_object i_name = i_name i_default = i_default ).
    r = COND #( WHEN lv_package IS NOT INITIAL THEN |not recorded (package { lv_package } records no changes)|
                WHEN i_test = abap_true THEN |record in { p_trkorr }|
                ELSE |recorded in { p_trkorr }| ).
  ENDMETHOD.


  METHOD tadir_exists.
    SELECT SINGLE @abap_true FROM tadir
      WHERE pgmid = 'R3TR' AND object = @i_object AND obj_name = @i_name AND delflag = @space
      INTO @r.
  ENDMETHOD.


  METHOD explain.
    " per category: what happens, how it reaches other systems, long-term effect, reversible
    r = SWITCH #( i_category
      WHEN 'LP_CATALOG'    THEN `Creates the technical catalog (UIAC) with SAP's launchpad API CL_SUI_TM_CAT_WRITER in ` &&
                                `package P_FACNAC (Standard ABAP), recorded in P_TRKORR - a transport brings it to the ` &&
                                `follow-on systems. Never overwrites. Reversible: uninstall (or delete the UIAC).`
      WHEN 'CAT_MISSING'   THEN `Hint only: the technical catalog does not exist and "create if missing" is off. Create ` &&
                                `it (or switch the option on) - apps of it are not created before.`
      WHEN 'LP_BROKEN_REF' THEN `Hint only: business catalogs reference tiles or target mappings of the technical ` &&
                                `catalog that no longer exist (apps changed or created again with other IDs). Remove ` &&
                                `them in the Launchpad Content Manager and add the apps again, or run step Basis ` &&
                                `for P_BCAT.`
      WHEN 'LP_APP'        THEN `Creates the launchpad app descriptor item (UIAD: target mapping and tile) with ` &&
                                `SAP's launchpad API CL_SUI_TM_APP_WRITER in P_FACNAC, recorded in P_TRKORR. Only when ` &&
                                `the BSP exists; never overwrites. App and tile ID are derived from catalog, semantic ` &&
                                `object and action (MD5): a new deployment gets the same IDs, business catalogs keep ` &&
                                `working. Reversible: uninstall.`
      WHEN 'LP_APP_WAITING' THEN `Hint only: the BSP application of the app is not in the system, so there is nothing the ` &&
                                `tile could start. Either the name in the input is wrong, or the UI5 application is not ` &&
                                `deployed yet: then deploy it, the next run creates the app.`
      WHEN 'SU24_WAITING'  THEN `Hint only: the application has no hash yet (USOBHASH) - it appears when the service ` &&
                                `binding is activated; the next run writes the SU24 values.`
      WHEN 'SU24_MISSING'  THEN `Writes the SU24 default values of the application with SAP's SU24 API CL_SU2X_API ` &&
                                `incl. its consistency check, recorded in P_TRKORR. When no SU24 values exist yet. ` &&
                                `Long-term: PFCG proposes these values for every role with the application. ` &&
                                `Reversible: uninstall (or SU24).`
      WHEN 'SU24_UPDATE'   THEN `Adds objects and values of the input that SU24 of the application lacks (CL_SU2X_API, ` &&
                                `recorded in P_TRKORR). Nothing is removed or replaced: your own objects, values and check ` &&
                                `indicators stay. A value you deleted in SU24 on purpose is added again. Values that are ` &&
                                `in no request (deployer versions before 0.3 did not record them) are only recorded, not changed. ` &&
                                `Roles take the new values with their next merge (step Basis or PFCG). Reversible: SU24.`
      WHEN 'SU24_DIFFERS'  THEN `Hint only: for an authorization object of the input, SU24 proposes values the input does not ` &&
                                `propose (e.g. * or delete, 06), or has another check indicator. It is your own setting, ` &&
                                `which is fine, or left from an earlier version of the application: then remove it in SU24 ` &&
                                `before step Basis runs, else the role gets it again. Nothing is changed here. Objects the ` &&
                                `input does not name, and single values in a field it leaves open, are not named.`
      WHEN 'ROLE_UPDATE'   THEN `Creates the PFCG role P_ROLE (comment line marks it as created by this report) or ` &&
                                `extends an existing role (also one of other origin, except SAP roles): the business ` &&
                                `catalog P_BCAT into the menu (filled first), without P_BCAT the technical catalog(s) ` &&
                                `(as SAP does with its SAP_*_TCR_T roles) - never both: technical catalog nodes next ` &&
                                `to P_BCAT are removed, else every app shows twice. Also when apps of the catalogs ` &&
                                `changed after the menu was calculated (e.g. apps added to a catalog already in the ` &&
                                `menu): the catalog nodes are calculated again, so PFCG adds their services. ` &&
                                `PFCG takes the same services from ` &&
                                `the business catalog (its references point to the technical catalog). The job catalogs ` &&
                                `of the input that exist in the system go into the menu too (R3TR SAJC): that brings ` &&
                                `S_START for the job and its SU24 values, so users of the role can schedule it under ` &&
                                `their own user; one that proposes delete (06) is named in the result. Without a technical ` &&
                                `catalog the role holds the job catalogs only. Entries of job catalogs deleted from the ` &&
                                `system leave the menu of a role this report created. Authorizations ` &&
                                `from the SU24 default values merged with the existing ones (values maintained in ` &&
                                `PFCG stay, values SU24 no longer proposes go - the row names them), no * added - fields ` &&
                                `without a default value stay open (ROLE_OPEN); an ` &&
                                `open field that has an SU24 value now (SU24_UPDATE) is filled by the next merge, as is an ` &&
                                `SU24 object or field value of an application in the menu that the role does not cover ` &&
                                `yet (e.g. a value added by an upgrade to an object the role already holds) - checked ` &&
                                `again afterwards; profile generated if no field is open - PFCG APIs (PRGN_*, CL_PFCG_MENU_MODIFY). Recorded in the customizing ` &&
                                `request P_RLTRK if given (PRGN_ACTIVITY_GROUP_TRANSPORT; ` &&
                                `roles have no package). Long-term: users of the role can ` &&
                                `start the apps and jobs. Reversible: uninstall step Basis (or PFCG).`
      WHEN 'ROLE_OPEN'     THEN `Hint only: the role has fields without a value (SU24 has no default value, e.g. ` &&
                                `which processes a monitoring app shows). Nothing is filled with * - maintain them ` &&
                                `in PFCG first, then generate the profile there. This report generates none while a field is ` &&
                                `open: a new role grants nothing until then, an existing one keeps its old profile. PFCG ` &&
                                `itself asks and then generates with empty values: the users see empty lists, without an ` &&
                                `error. Users with SAP_ALL need no profile of this role, only its menu (the tiles).`
      WHEN 'ROLE_SURPLUS'  THEN `Hint only: the role holds standard values that SU24 of its applications no longer ` &&
                                `proposes, e.g. * or delete (06) removed in SU24. They stay until the authorizations ` &&
                                `are merged again: that takes them away from the users, so the deployer does not do it ` &&
                                `for this reason alone. Merge in PFCG and generate the profile. Values changed in PFCG are not named.`
      WHEN 'ROLE_STALE'    THEN `Hint only: users of the role work with the active profile, and it does not match the ` &&
                                `authorization data of the role, e.g. after saving in PFCG without generating. Generate ` &&
                                `the profile in PFCG.`
      WHEN 'ROLE_MISSING'  THEN `Hint only: the role does not exist and "create if missing" is off - create it in PFCG ` &&
                                `or switch the option on.`
      WHEN 'ROLE_WAITING'  THEN `Hint only: the technical catalog (without one: the job catalog) does not exist yet; ` &&
                                `the role takes it when it ` &&
                                `exists (step Developer, then run again).`
      WHEN 'ROLE_FOREIGN'  THEN `Hint only: P_ROLE is an SAP role (SAP_*, SAP namespace). It is never changed - copy ` &&
                                `it to the customer namespace and enter the copy as P_ROLE.`
      WHEN 'BCAT_UPDATE'   THEN `Creates the business catalog P_BCAT if missing and adds a reference to every tile ` &&
                                `and target mapping of the technical catalog(s); references to apps that no longer ` &&
                                `exist are removed, other entries stay. SAP's page builder API ` &&
                                `/UI2/CL_PB_API_CATALOG_PUB (customizing layer). LOCAL: only this client, no package, ` &&
                                `no request - repeat in every client and system (or Launchpad Content Manager ` &&
                                `/UI2/FLPCM_CUST). Roles with P_BCAT show the apps. Reversible: uninstall step Basis.`
      WHEN 'BCAT_MISSING'  THEN `Hint only: the business catalog does not exist and "create if missing" is off.`
      WHEN 'LP_CACHE'      THEN `After a launchpad change of the run (catalog, app, role, business catalog, ` &&
                                `assignment): all launchpad caches of the system are cleared with SAP's report ` &&
                                `/UI2/INVALIDATE_GLOBAL_CACHES (transaction /UI2/INVAL_CACHES) - every user loads ` &&
                                `the launchpad once more, the first start is slower. Needs S_PB_CHIP X-SAP-UI2* ` &&
                                `activity 06; without it only the cache of P_USER and the own user is cleared ` &&
                                `(hint). Also the UI5 cache buster token. Then reload the launchpad in the browser. ` &&
                                `No transport, nothing to reverse.`
      WHEN 'BCAT_FOREIGN'  THEN `Hint only: P_BCAT exists as cross-client business catalog (configuration layer). The ` &&
                                `page builder API records such a change only with a dialog, so it is not changed: ` &&
                                `maintain it in /UI2/FLPCM_CONF. A technical catalog in the role stays until P_BCAT ` &&
                                `references all its tiles and target mappings.`
      WHEN 'USER_ASSIGN'   THEN `Assigns P_ROLE to P_USER (added, valid from today, other roles stay; ` &&
                                `PRGN_RFC_ADD_USERS), user comparison for the role (RHAUTUPD_NEW, like PFUD); the ` &&
                                `launchpad caches are cleared at the end of the run (LP_CACHE). Changes the authorizations of that user, ` &&
                                `only in this client. Reversible: uninstall step User (or SU01/PFCG).`
      WHEN 'USER_WAITING'  THEN `Hint only: the role does not exist yet - run step Basis first.`
      WHEN 'UNINST_USER'   THEN `Removes the assignment of P_ROLE to P_USER (PRGN_USER_ASSIGNMENT_CHANGE), user ` &&
                                `comparison; launchpad caches: LP_CACHE at the end of the run. Reversible: step User.`
      WHEN 'UNINST_ROLE'   THEN `Deletes the role P_ROLE incl. its user assignments and profile ` &&
                                `(PRGN_ACTIVITY_GROUP_DELETE), before that recorded in P_RLTRK if given - only a role this report ` &&
                                `created. Reversible: step Basis creates it again.`
      WHEN 'UNINST_MENU'   THEN `Role of other origin: removes the node(s) of the technical catalog(s), of P_BCAT and ` &&
                                `of the job catalogs of the input from the menu ` &&
                                `of P_ROLE (CL_PFCG_MENU_MODIFY), merges the authorizations again and generates the ` &&
                                `profile; the role and its assignments stay. Recorded in P_RLTRK if given. ` &&
                                `Uninstall of a part of a project (P_PART): also a role this report created stays, P_BCAT stays in its ` &&
                                `menu and its services are calculated again. Reversible: step Basis.`
      WHEN 'UNINST_BCAT'   THEN `Removes from P_BCAT the references to the apps of the content (without apps: all ` &&
                                `references to the technical catalog) and broken references. Page builder API, LOCAL ` &&
                                `in this client, not transported. Reversible: step Basis.`
      WHEN 'UNINST_APP'    THEN `Deletes the launchpad app (launchpad API), recorded in P_TRKORR. Business catalogs ` &&
                                `that reference it show nothing until it is deployed again (same IDs).`
      WHEN 'UNINST_SU24'   THEN `Deletes all SU24 values of the application, your own additions included (SU24 API), ` &&
                                `recorded in P_TRKORR.`
      WHEN 'UNINST_CAT'    THEN `Deletes the technical catalog (launchpad API), recorded in P_TRKORR.`
      WHEN 'NO_AUTH'       THEN `Hint only: you lack authorizations that SAP's APIs of this step check - the step is ` &&
                                `skipped. Ask the role administration or let it run the step.`
      WHEN 'CONTENT_ERROR' THEN `Hint only: the input is incomplete or inconsistent - nothing of it is created.`
      ELSE `` ).
  ENDMETHOD.


  METHOD fail.
    " an action failed: EXECUTE( ) sets FAILED of the row from MV_FAILED, never from the result text
    " (a name may contain "error"); the text keeps its ERROR prefix for the reader
    mv_failed = abap_true.
    r = i_text.
  ENDMETHOD.


  METHOD screen_texts.
    t_stp    = `Steps`.
    c_sdev   = `1 Developer: technical catalog, launchpad app, start authorization`.
    c_sbas   = `2 Basis: catalog and jobs into a role, business catalog`.
    c_susr   = `3 User: assign the role to a user`.
    t_obj    = `Object (all steps)`.
    c_srvb   = `Service binding (OData V4)`.
    c_jobc   = `Application job catalog`.
    c_cat    = `Technical catalog (also Basis)`.
    t_dev    = `Step 1 - Developer`.
    c_hdev   = `Launchpad content is Standard ABAP: package without ABAP Cloud (e.g. ..._NAC)`.
    c_newcat = `Create technical catalog if missing`.
    c_cattl  = `Catalog title (if new)`.
    c_semobj = `Semantic object`.
    c_action = `Action`.
    c_ui5id  = `UI5 app ID`.
    c_bsp    = `BSP application`.
    c_title  = `Tile: title`.
    c_subtl  = `Tile: subtitle`.
    c_facnac = `Package of launchpad content`.
    c_trkorr = `Workbench request`.
    t_bas    = `Step 2 - Basis (role administration)`.
    c_hbas   = `Role: customizing request. Business catalog: client customizing, no request`.
    c_role   = `Role (PFCG)`.
    c_newrol = `Create role if missing`.
    c_rolds  = `Role description (if new)`.
    c_rltrk  = `Customizing request (role)`.
    c_bcat   = `Business catalog`.
    c_newbct = `Create business catalog if missing`.
    t_usr    = `Step 3 - User (user administration)`.
    c_user   = `User (default: you)`.
    t_run    = `Execution`.
    c_uninst = `Uninstall the chosen steps instead`.
    c_test   = `Test run only`.
  ENDMETHOD.


  METHOD lock_steps.
    " a step without the authorizations of SAP's APIs: visible, but locked, with what is missing
    DATA(lv_dev) = missing_auth( c_dev ).
    DATA(lv_bas) = missing_auth( c_bas ).
    DATA(lv_usr) = missing_auth( c_usr ).
    c_ndev = COND #( WHEN lv_dev IS NOT INITIAL THEN |No authorization: { lv_dev }| ).
    c_nbas = COND #( WHEN lv_bas IS NOT INITIAL THEN |No authorization: { lv_bas }| ).
    c_nusr = COND #( WHEN lv_usr IS NOT INITIAL THEN |No authorization: { lv_usr }| ).
    " untick a locked step only on a screen a person sees: this event also runs for SUBMIT and in a
    " job, where the step must stay chosen so the run reports it as NO_AUTH instead of skipping it silently
    CHECK i_dialog = abap_true.
    IF lv_dev IS NOT INITIAL. CLEAR p_sdev. ENDIF.
    IF lv_bas IS NOT INITIAL. CLEAR p_sbas. ENDIF.
    IF lv_usr IS NOT INITIAL. CLEAR p_susr. ENDIF.
  ENDMETHOD.


  METHOD lock_field.
    CASE cs_screen-group1.
      WHEN 'DEV'. cs_screen-input  = COND #( WHEN c_ndev IS INITIAL THEN 1 ELSE 0 ).
      WHEN 'BAS'. cs_screen-input  = COND #( WHEN c_nbas IS INITIAL THEN 1 ELSE 0 ).
      WHEN 'USR'. cs_screen-input  = COND #( WHEN c_nusr IS INITIAL THEN 1 ELSE 0 ).
      WHEN 'ND1'. cs_screen-active = COND #( WHEN c_ndev IS INITIAL THEN 0 ELSE 1 ).
      WHEN 'ND2'. cs_screen-active = COND #( WHEN c_nbas IS INITIAL THEN 0 ELSE 1 ).
      WHEN 'ND3'. cs_screen-active = COND #( WHEN c_nusr IS INITIAL THEN 0 ELSE 1 ).
    ENDCASE.
  ENDMETHOD.


  METHOD input_error.
    " required fields of the chosen steps
    IF p_sdev = abap_false AND p_sbas = abap_false AND p_susr = abap_false.
      r = `Choose at least one step`.
      RETURN.
    ENDIF.
    IF p_sdev = abap_true.
      IF p_srvb IS INITIAL AND p_jobc IS INITIAL AND p_cat IS INITIAL.
        r = `Developer: enter a service binding, an application job catalog or a technical catalog`.
        RETURN.
      ENDIF.
      IF p_semobj IS NOT INITIAL AND ( p_srvb IS INITIAL OR p_cat IS INITIAL OR p_action IS INITIAL
                                       OR p_ui5id IS INITIAL OR p_bsp IS INITIAL OR p_title IS INITIAL ).
        r = `Developer: a launchpad app needs service binding, technical catalog, semantic object, action, ` &&
                `UI5 app ID, BSP application and tile title`.
        RETURN.
      ENDIF.
      IF ( p_cat IS NOT INITIAL OR p_semobj IS NOT INITIAL ) AND p_facnac IS INITIAL AND p_uninst = abap_false.
        r = `Developer: enter the package for the launchpad content (Standard ABAP)`.
        RETURN.
      ENDIF.
      IF p_facnac IS NOT INITIAL AND p_trkorr IS INITIAL.
        SELECT SINGLE korrflag FROM tdevc WHERE devclass = @p_facnac INTO @DATA(lv_korrflag).
        IF lv_korrflag IS NOT INITIAL.
          r = |Developer: package { p_facnac } records changes - enter a workbench request|.
          RETURN.
        ENDIF.
      ENDIF.
    ENDIF.
    IF p_sbas = abap_true.
      IF p_cat IS INITIAL AND p_jobc IS INITIAL.
        r = `Basis: enter the technical catalog or an application job catalog`.
        RETURN.
      ENDIF.
      IF p_role IS INITIAL AND ( p_bcat IS INITIAL OR p_cat IS INITIAL ).
        r = `Basis: enter a role or a business catalog`.
        RETURN.
      ENDIF.
    ENDIF.
    IF p_susr = abap_true AND ( p_role IS INITIAL OR p_user IS INITIAL ).
      r = `User: enter role and user`.
      RETURN.
    ENDIF.
  ENDMETHOD.


  METHOD display.
    DATA(lv_background) = mi_gui->in_background( ).
    mt_out = VALUE #( FOR ls_row IN mt_rows ( status = status_of( ls_row ) category = ls_row-category
                                              object = ls_row-object obj_name = with_labels( ls_row-obj_name )
                                              info = with_labels( ls_row-info )
                                              action = COND #( WHEN ls_row-category = 'LP_CACHE'
                                                               THEN `Clear the launchpad caches`
                                                               ELSE with_labels( ls_row-action ) )
                                              result = with_labels( ls_row-result )
                                              explain = with_labels( explain( ls_row-category ) ) ) ).
    IF mt_out IS INITIAL.
      APPEND VALUE #( status = c_status-done category = 'OK'
                      info   = COND #( WHEN p_uninst = abap_true THEN `Nothing to do: the content does not exist`
                                       ELSE `Nothing to do: the content exists` ) ) TO mt_out.
    ENDIF.
    LOOP AT mt_out ASSIGNING FIELD-SYMBOL(<ls_out>).
      " a click shows the texts below, on the object name of a SU24 finding it opens SU24
      <ls_out>-celltype = VALUE #( ( columnname = 'CATEGORY' value = if_salv_c_cell_type=>hotspot )
                                   ( columnname = 'INFO'     value = if_salv_c_cell_type=>hotspot ) ).
      IF <ls_out>-category CP 'SU24_*' AND <ls_out>-category <> 'SU24_WAITING'.
        APPEND VALUE #( columnname = 'OBJ_NAME' value = if_salv_c_cell_type=>hotspot ) TO <ls_out>-celltype.
      ENDIF.
      CHECK lv_background = abap_false.    " a spool shows no icons
      <ls_out>-t_color = VALUE #( ( fname = 'STATUS'
                                    color = VALUE #( col = SWITCH #( <ls_out>-status
                                                             WHEN c_status-done    THEN col_positive
                                                             WHEN c_status-failed  THEN col_negative
                                                             WHEN c_status-warning THEN col_total
                                                             ELSE col_normal ) ) ) ).
      <ls_out>-status = SWITCH string( <ls_out>-status
                          WHEN c_status-planned THEN `@0Y@`
                          WHEN c_status-done    THEN `@5B@`
                          WHEN c_status-failed  THEN `@5C@`
                          WHEN c_status-warning THEN `@AH@`
                          ELSE `@0S@` ) && | { <ls_out>-status }|.
    ENDLOOP.
    mi_gui->show_list( EXPORTING io_deployer = me it_column = list_columns( lv_background ) i_title = headline( )
                       CHANGING  ct_list     = mt_out ).
  ENDMETHOD.


  METHOD status_of.
    IF is_row-category = 'CONTENT_ERROR' OR ( is_row-failed = abap_true AND is_row-category <> 'LP_CACHE' ).
      r = c_status-failed.
    ELSEIF is_row-failed = abap_true.
      r = c_status-warning.           " not all caches cleared: the change itself is done
    ELSEIF is_row-action IS NOT INITIAL OR is_row-category = 'LP_CACHE'.
      r = COND #( WHEN p_test = abap_true THEN c_status-planned ELSE c_status-done ).
    ELSE.
      " hints: SU24_DIFFERS and ROLE_SURPLUS can be as the user wants it, all others lack something
      r = COND #( WHEN is_row-category = 'SU24_DIFFERS' OR is_row-category = 'ROLE_SURPLUS'
                  THEN c_status-info ELSE c_status-warning ).
    ENDIF.
  ENDMETHOD.


  METHOD headline.
    DATA lv_run     TYPE i.
    DATA lv_error   TYPE i.
    DATA lv_warning TYPE i.
    LOOP AT mt_rows INTO DATA(ls_row).
      CASE status_of( ls_row ).
        WHEN c_status-planned OR c_status-done. lv_run += 1.
        WHEN c_status-failed.                   lv_error += 1.
        WHEN c_status-warning.                  lv_warning += 1.
      ENDCASE.
    ENDLOOP.
    DATA(lv_verb) = COND string( WHEN p_test = abap_true THEN `planned` ELSE `executed` ).
    r = COND #( WHEN lv_run > 0 THEN |{ lv_run } action{ COND #( WHEN lv_run > 1 THEN `s` ) } { lv_verb }|
                WHEN lv_error + lv_warning > 0 THEN |no action { lv_verb }|
                ELSE `nothing to do` ).
    IF lv_error > 0.
      r = |{ r }, { lv_error } error{ COND #( WHEN lv_error > 1 THEN `s` ) }|.
    ENDIF.
    IF lv_warning > 0.
      r = |{ r }, { lv_warning } warning{ COND #( WHEN lv_warning > 1 THEN `s` ) }|.
    ENDIF.
    DATA(lv_run_text) = COND string(
      WHEN p_test = abap_true AND p_uninst = abap_true THEN `Uninstall test, no changes`
      WHEN p_test = abap_true   THEN `Test run, nothing was changed`
      WHEN lv_error > 0         THEN COND #( WHEN p_uninst = abap_true THEN `Uninstall not complete` ELSE `Not complete` )
      WHEN p_uninst = abap_true THEN `Uninstall done`
      ELSE `Done` ).
    r = |{ lv_run_text }: { r }|.
  ENDMETHOD.


  METHOD with_labels.
    r = i_text.
    CHECK r CS 'P_'.
    LOOP AT VALUE string_table( ( |P_SRVB={ c_srvb }| ) ( |P_JOBC={ c_jobc }| ) ( |P_CAT={ c_cat }| )
                                ( |P_FACNAC={ c_facnac }| ) ( |P_TRKORR={ c_trkorr }| ) ( |P_ROLE={ c_role }| )
                                ( |P_RLTRK={ c_rltrk }| ) ( |P_BCAT={ c_bcat }| ) ( |P_USER={ c_user }| )
                              ) INTO DATA(lv_field).
      SPLIT lv_field AT `=` INTO DATA(lv_name) DATA(lv_label).
      " the label without its remark in brackets; whole words only, an object may be called ZAP_ROLE
      SPLIT lv_label AT ` (` INTO lv_label DATA(lv_remark) ##NEEDED.
      r = replace( val = r pcre = |\\b{ lv_name }\\b| with = |"{ lv_label }"| occ = 0 ).
    ENDLOOP.
  ENDMETHOD.


  METHOD list_columns.
    " one screen wide; a test run shows the planned action, a real run or an error the result.
    " A spool has no details: it keeps every column (ALV cuts long texts there, at about 255 characters)
    DATA(lv_result) = xsdbool( p_test = abap_false OR line_exists( mt_rows[ failed = abap_true ] ) ).
    rt = VALUE #( ( name = 'STATUS'   title = `Status`      width = 12 )
                  ( name = 'CATEGORY' title = `Check`       width = 15 )
                  ( name = 'OBJECT'   title = `Type`        width = 6 )
                  ( name = 'OBJ_NAME' title = `Object`      width = 28 )
                  ( name = 'INFO'     title = `Finding`     width = 55 )
                  ( name = 'ACTION'   title = `Action`      width = 35 hidden = lv_result )
                  ( name = 'RESULT'   width = 45 title = COND #( WHEN p_test = abap_true THEN `Plan or error` ELSE `Result` )
                    hidden = xsdbool( lv_result = abap_false ) )
                  ( name = 'EXPLAIN'  title = `Explanation` width = 60 hidden = abap_true ) ).
    IF i_background = abap_true.
      LOOP AT rt ASSIGNING FIELD-SYMBOL(<ls_column>).
        CLEAR: <ls_column>-width, <ls_column>-hidden.
      ENDLOOP.
    ENDIF.
  ENDMETHOD.


  METHOD details.
    LOOP AT list_columns( abap_true ) INTO DATA(ls_column).
      ASSIGN COMPONENT ls_column-name OF STRUCTURE is_out TO FIELD-SYMBOL(<lv_text>).
      CHECK sy-subrc = 0 AND <lv_text> IS NOT INITIAL.
      DATA(lv_text) = |{ <lv_text> }|.
      IF ls_column-name = 'STATUS'.
        lv_text = COND #( WHEN lv_text CS `@ ` THEN substring_after( val = lv_text sub = `@ ` ) ELSE lv_text ).
        IF lv_text = c_status-planned.
          lv_text = `Planned: this was a test run, nothing was changed`.
        ENDIF.
      ENDIF.
      r = r && |<tr><td valign="top"><b>{ ls_column-title }</b></td><td>{ escape( val    = lv_text
                                                                                  format = cl_abap_format=>e_html_text ) }</td></tr>|.
    ENDLOOP.
    IF line_exists( is_out-celltype[ columnname = 'OBJ_NAME' ] ).
      r = r && `<tr><td></td><td>Click the object in the list to open it in transaction SU24.</td></tr>`.
    ENDIF.
    r = |<table cellpadding="3">{ r }</table>|.
  ENDMETHOD.


  METHOD on_double_click.
    READ TABLE mt_out INTO DATA(ls_out) INDEX row.
    CHECK sy-subrc = 0.
    mi_gui->show_details( details( ls_out ) ).
  ENDMETHOD.


  METHOD on_link_click.
    READ TABLE mt_out INTO DATA(ls_out) INDEX row.
    CHECK sy-subrc = 0.
    IF column = 'OBJ_NAME' AND ls_out-category CP 'SU24_*' AND open_su24( ls_out ) = abap_true.
      RETURN.
    ENDIF.
    on_double_click( row ).
  ENDMETHOD.


  METHOD open_su24.
    SELECT SINGLE name, type FROM usobhash
      WHERE pgmid = 'R3TR' AND object = @is_out-object AND obj_name = @is_out-obj_name
      INTO @DATA(ls_hash).
    CHECK sy-subrc = 0.
    r = abap_true.
    IF mi_auth->su24( ) = abap_false.
      mi_gui->message( `No authorization for transaction SU24` ).
      RETURN.
    ENDIF.
    IF mi_gui->open_su24( i_name = ls_hash-name i_type = ls_hash-type ) = abap_false.
      mi_gui->message( `SU24 does not open this application - start transaction SU24` ).
    ENDIF.
  ENDMETHOD.

ENDCLASS.


INITIALIZATION.
  lcl_deployer=>screen_texts( ).

AT SELECTION-SCREEN OUTPUT.
  IF sy-dynnr = '2000'.
    lcl_gui=>list_output( ).
    RETURN.
  ENDIF.
  NEW lcl_deployer( )->lock_steps( xsdbool( sy-batch = abap_false AND p_nodisp = abap_false ) ).
  LOOP AT SCREEN.
    lcl_deployer=>lock_field( CHANGING cs_screen = screen ).
    MODIFY SCREEN.
  ENDLOOP.

AT SELECTION-SCREEN.
  IF sy-dynnr = '2000'.
    lcl_gui=>list_input( ).
    RETURN.
  ENDIF.
  " required fields of the chosen steps - only when the report is executed from its screen;
  " a cache-only run (P_CACHE) needs none of them
  CHECK p_json IS INITIAL AND p_cache = abap_false AND ( sscrfields-ucomm = 'ONLI' OR sscrfields-ucomm = 'SJOB' OR sscrfields-ucomm = 'PRIN' ).
  DATA(gv_error) = lcl_deployer=>input_error( ).
  IF gv_error IS NOT INITIAL.
    MESSAGE gv_error TYPE 'E'.
  ENDIF.

START-OF-SELECTION.
  NEW lcl_deployer( )->run( ).


*&---------------------------------------------------------------------*
*& Unit tests (no change in the system: SQL doubles, no SAP API is called)
*&---------------------------------------------------------------------*
" SAP in the real runs of the tests: notes every call and leaves in the test tables what SAP leaves.
" A call named in MT_IDLE changes nothing, the one in MV_RAISES raises an exception
CLASS ltd_sap DEFINITION FINAL FOR TESTING.
  PUBLIC SECTION.
    INTERFACES lif_test.
    INTERFACES: lif_auth, lif_gui, lif_su24, lif_launchpad, lif_role.
    DATA mt_calls    TYPE string_table.
    DATA mt_denied   TYPE string_table.
    DATA mt_idle     TYPE string_table.
    DATA mv_raises   TYPE string.
    " request PFCG takes for the role instead of P_RLTRK
    DATA mv_other    TYPE trkorr.
    DATA mv_rc       TYPE i.
    DATA mt_return   TYPE bapirettab.
    DATA mt_messages TYPE cts_messages.
    DATA mt_service  TYPE usobhash_t.
    DATA mt_chip     TYPE lif_launchpad=>tt_chip.
    DATA mt_title    TYPE lif_launchpad=>tt_title.
    DATA mv_reason   TYPE string.
    DATA mv_shown    TYPE i.
    DATA mt_column   TYPE lcl_deployer=>tt_column.
    DATA mv_html     TYPE string.
    DATA mv_title    TYPE string.
    DATA mt_text     TYPE string_table.
    DATA mv_background TYPE abap_bool.
    " a deployer that calls this double instead of SAP
    CLASS-METHODS deployer RETURNING VALUE(r) TYPE REF TO lcl_deployer.
    " after the test tables are created: is every table this double writes to replaced by one?
    CLASS-METHODS check_doubles.
    CLASS-METHODS doubles_gone.
    METHODS called IMPORTING i_call TYPE csequence RETURNING VALUE(r) TYPE abap_bool.
  PRIVATE SECTION.
    " without test tables CALL ends the test: no statement of this class may reach a real table
    CLASS-DATA gv_doubles TYPE abap_bool.
    METHODS allowed IMPORTING i_auth TYPE csequence RETURNING VALUE(r) TYPE abap_bool.
    " notes the call; the result says whether it has an effect
    METHODS call IMPORTING i_name TYPE csequence i_with TYPE csequence DEFAULT '' RETURNING VALUE(r) TYPE abap_bool.
ENDCLASS.


CLASS ltc_rules DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PUBLIC SECTION.
    INTERFACES lif_test.
  PRIVATE SECTION.
    DATA mo_cut TYPE REF TO lcl_deployer.
    METHODS setup.
    METHODS covers_value FOR TESTING.
    METHODS covers_not FOR TESTING.
    METHODS stable_id_same_key FOR TESTING.
    METHODS app_of_long_intent FOR TESTING.
    METHODS execute_unknown_category FOR TESTING.
    METHODS return_errors_only FOR TESTING.
    METHODS input_empty FOR TESTING.
    METHODS input_app FOR TESTING.
    METHODS input_job_only FOR TESTING.
    METHODS input_json FOR TESTING.
    METHODS input_json_broken FOR TESTING.
    METHODS input_json_no_object FOR TESTING.
    METHODS input_json_layout FOR TESTING.
    METHODS user_default FOR TESTING.
    METHODS sap_role FOR TESTING.
ENDCLASS.

CLASS ltc_rules IMPLEMENTATION.
  METHOD setup.
    CLEAR: p_json, p_srvb, p_jobc, p_cat, p_cattl, p_semobj, p_action, p_ui5id, p_bsp, p_title, p_subtl, p_role, p_user.
    p_start = abap_true.
    mo_cut = ltd_sap=>deployer( ).
  ENDMETHOD.

  METHOD covers_value.
    cl_abap_unit_assert=>assert_true( lcl_deployer=>covers( i_low = '*' i_high = '' i_value = '06' ) ).
    cl_abap_unit_assert=>assert_true( lcl_deployer=>covers( i_low = '06' i_high = '' i_value = '06' ) ).
    cl_abap_unit_assert=>assert_true( lcl_deployer=>covers( i_low = '01' i_high = '06' i_value = '03' ) ).
    cl_abap_unit_assert=>assert_true( lcl_deployer=>covers( i_low = 'Z*' i_high = '' i_value = 'ZABC' ) ).
  ENDMETHOD.

  METHOD covers_not.
    cl_abap_unit_assert=>assert_false( lcl_deployer=>covers( i_low = '03' i_high = '' i_value = '06' ) ).
    cl_abap_unit_assert=>assert_false( lcl_deployer=>covers( i_low = '01' i_high = '03' i_value = '06' ) ).
    cl_abap_unit_assert=>assert_false( lcl_deployer=>covers( i_low = 'Z*' i_high = '' i_value = 'YABC' ) ).
    " a pattern does not cover the wider value *
    cl_abap_unit_assert=>assert_false( lcl_deployer=>covers( i_low = 'Z*' i_high = '' i_value = '*' ) ).
  ENDMETHOD.

  METHOD stable_id_same_key.
    DATA(lv_id) = mo_cut->stable_id( `ZCAT/ZApp-display` ).
    cl_abap_unit_assert=>assert_equals( act = strlen( lv_id ) exp = 32 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->stable_id( `ZCAT/ZApp-display` ) exp = lv_id ).
    cl_abap_unit_assert=>assert_differs( act = mo_cut->stable_id( `ZCAT/ZApp-manage` ) exp = lv_id ).
  ENDMETHOD.

  METHOD app_of_long_intent.
    " a row holds 40 characters of the intent, the content the whole one
    mo_cut->ms_content-apps = VALUE #(
      ( semantic_object = `ZOther` action = `display` bsp = `ZOTHER` )
      ( semantic_object = `ZVeryLongSemanticObjectName30x` action = `displayWithLongName` bsp = `ZLONG` ) ).
    DATA(ls_app) = mo_cut->app_of( CONV sobj_name( `ZVeryLongSemanticObjectName30x-displayWithLongName` ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_app-bsp exp = `ZLONG` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->app_of( `ZUnknown-display` ) ).
  ENDMETHOD.

  METHOD execute_unknown_category.
    DATA(ls_row) = VALUE lcl_deployer=>ty_row( category = 'NO_SUCH' ).
    mo_cut->execute( EXPORTING i_test = abap_true CHANGING cs_row = ls_row ).
    cl_abap_unit_assert=>assert_true( ls_row-failed ).
    cl_abap_unit_assert=>assert_not_initial( ls_row-result ).
  ENDMETHOD.

  METHOD return_errors_only.
    DATA(lv_text) = mo_cut->return_errors( VALUE #( ( type = 'S' message = 'fine' )
                                                    ( type = 'E' message = 'first' )
                                                    ( type = 'W' message = 'careful' )
                                                    ( type = 'A' message = 'second' ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lv_text exp = ` / first / second` ).
  ENDMETHOD.

  METHOD input_empty.
    mo_cut->read_input( ).
    cl_abap_unit_assert=>assert_not_initial( mo_cut->mv_error ).
    cl_abap_unit_assert=>assert_initial( mo_cut->ms_content ).
  ENDMETHOD.

  METHOD input_app.
    p_srvb   = 'zui_test_o4'.
    p_cat    = 'zcat_test'.
    p_semobj = 'ZTest'.
    p_action = 'display'.
    p_bsp    = 'ZTEST'.
    mo_cut->read_input( ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mv_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-catalogs[ 1 ]-id exp = `ZCAT_TEST` ).
    " no catalog title on the screen: the ID
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-catalogs[ 1 ]-titles[ 1 ]-title exp = `ZCAT_TEST` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-apps[ 1 ]-semantic_object exp = `ZTest` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-su24[ 1 ]-object exp = `G4BA` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-su24[ 1 ]-name exp = `ZUI_TEST_O4` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-su24[ 1 ]-authorizations[ 1 ]-object exp = `S_START` ).
  ENDMETHOD.

  METHOD input_job_only.
    p_jobc = 'ZJOB_TEST'.
    mo_cut->read_input( ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mv_error ).
    cl_abap_unit_assert=>assert_initial( mo_cut->ms_content-catalogs ).
    cl_abap_unit_assert=>assert_initial( mo_cut->ms_content-apps ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->ms_content-su24 ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-su24[ 1 ]-object exp = `SAJC` ).
  ENDMETHOD.

  METHOD input_json.
    " the contract with callers: names in camel case; the screen fields are ignored
    p_srvb = 'ZUI_SCREEN_O4'.
    p_json = `{"catalogs":[{"id":"ZCAT_JSON"}],` &&
             `"apps":[{"catalog":"ZCAT_JSON","semanticObject":"ZTest","ui5AppId":"z.test"}],` &&
             `"su24":[{"object":"G4BA","name":"ZUI_JSON_O4","authorizations":[` &&
             `{"object":"Z_OBJ","okflag":"Y","fields":[{"field":"ACTVT","values":["03","02"]}]}]}]}`.
    mo_cut->read_input( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-catalogs[ 1 ]-id exp = `ZCAT_JSON` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-apps[ 1 ]-semantic_object exp = `ZTest` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-apps[ 1 ]-ui5_app_id exp = `z.test` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->ms_content-su24 ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals(
      act = mo_cut->ms_content-su24[ 1 ]-authorizations[ 1 ]-fields[ 1 ]-values
      exp = VALUE string_table( ( `03` ) ( `02` ) ) ).
  ENDMETHOD.

  METHOD input_json_broken.
    " a cut off or unreadable text is an error, not a run with nothing to do
    LOOP AT VALUE string_table( ( `{"apps":[` )
                                ( `{"apps":[{"catalog":"A"}` )
                                ( `{"apps":[{"catalog":"A"}]` )
                                ( `no json` ) ) INTO DATA(lv_json).
      mo_cut = ltd_sap=>deployer( ).
      p_json = lv_json.
      mo_cut->read_input( ).
      cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mv_error exp = `P_JSON is no valid JSON*` msg = lv_json ).
      cl_abap_unit_assert=>assert_initial( act = mo_cut->ms_content msg = lv_json ).
    ENDLOOP.
  ENDMETHOD.

  METHOD input_json_no_object.
    p_json = `[{"catalog":"A"}]`.
    mo_cut->read_input( ).
    cl_abap_unit_assert=>assert_not_initial( mo_cut->mv_error ).
  ENDMETHOD.

  METHOD input_json_layout.
    " line breaks and indentation, also before the object, and content without anything are valid
    p_json = |\n  \{\n  "catalogs": [ \{ "id": "ZCAT_JSON" \} ]\n\}\n|.
    mo_cut->read_input( ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mv_error ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->ms_content-catalogs[ 1 ]-id exp = `ZCAT_JSON` ).
    p_json = `{}`.
    mo_cut->read_input( ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mv_error ).
  ENDMETHOD.

  METHOD user_default.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->user( ) exp = sy-uname ).
    p_user = 'ZTEST_USER'.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->user( ) exp = 'ZTEST_USER' ).
  ENDMETHOD.

  METHOD sap_role.
    p_role = 'SAP_BC_TEST'.
    cl_abap_unit_assert=>assert_true( mo_cut->sap_role( ) ).
    p_role = 'ZSAP_TEST'.
    cl_abap_unit_assert=>assert_false( mo_cut->sap_role( ) ).
  ENDMETHOD.
ENDCLASS.


CLASS ltc_su24 DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PUBLIC SECTION.
    INTERFACES lif_test.
  PRIVATE SECTION.
    CONSTANTS: c_hash TYPE usobhash-name VALUE 'TESTHASH0000000000000000000001',
               c_susk TYPE string VALUE `TESTHASH0000000000000000000001HT`,
               c_srvb TYPE sobj_name VALUE 'ZUI_TEST_O4'.
    CLASS-DATA go_sql TYPE REF TO if_osql_test_environment.
    DATA mo_cut TYPE REF TO lcl_deployer.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS given_su24 IMPORTING i_okflag TYPE csequence DEFAULT 'Y' i_field TYPE csequence DEFAULT 'ACTVT'
                                 i_low TYPE csequence.
    METHODS given_request IMPORTING i_status TYPE csequence i_date TYPE d DEFAULT '20260110'
                                    i_function TYPE csequence DEFAULT 'K'.
    METHODS given_binding IMPORTING i_korrflag TYPE csequence DEFAULT 'X'.
    METHODS input IMPORTING i_field TYPE csequence DEFAULT 'ACTVT' it_values TYPE string_table
                  RETURNING VALUE(rs) TYPE lcl_deployer=>ty_su24.
    METHODS unrecorded RETURNING VALUE(r) TYPE abap_bool.
    METHODS categories RETURNING VALUE(r) TYPE string.
    METHODS own_value_stays FOR TESTING.
    METHODS missing_value_added FOR TESTING.
    METHODS own_indicator_stays FOR TESTING.
    METHODS unmaintained_replaced FOR TESTING.
    METHODS filled_open_field_no_hint FOR TESTING.
    METHODS star_in_open_field_hint FOR TESTING.
    METHODS value_replaces_open_entry FOR TESTING.
    METHODS in_open_request FOR TESTING.
    METHODS in_released_request FOR TESTING.
    METHODS unrecorded_no_request FOR TESTING.
    METHODS recorded_open_request FOR TESTING.
    METHODS recorded_released_later FOR TESTING.
    METHODS unrecorded_changed_later FOR TESTING.
    METHODS unrecorded_transport_of_copies FOR TESTING.
    METHODS local_package_is_no_finding FOR TESTING.
    METHODS detect_waiting FOR TESTING.
    METHODS detect_missing FOR TESTING.
    METHODS detect_update FOR TESTING.
    METHODS detect_differs FOR TESTING.
    METHODS detect_unknown_binding FOR TESTING.
    METHODS write_not_in_input FOR TESTING.
    METHODS write_without_hash FOR TESTING.
    METHODS write_test_run FOR TESTING.
    METHODS write_test_run_local FOR TESTING.
    METHODS write_test_run_no_request FOR TESTING.
    METHODS write_only_recording FOR TESTING.
    METHODS write_only_recording_fails FOR TESTING.
ENDCLASS.

CLASS ltc_su24 IMPLEMENTATION.
  METHOD class_setup.
    go_sql = cl_osql_test_environment=>create( VALUE #(
      ( 'USOBX_C' ) ( 'USOBT_C' ) ( 'USOBHASH' ) ( 'E070' ) ( 'E071' ) ( 'TADIR' ) ( 'TDEVC' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_sql->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_sql->clear_doubles( ).
    p_trkorr = 'TSTK900001'.
    p_nodisp = abap_true.
    CLEAR p_facnac.
    mo_cut = ltd_sap=>deployer( ).
  ENDMETHOD.

  METHOD given_su24.
    DATA lt_x TYPE STANDARD TABLE OF usobx_c WITH EMPTY KEY.
    DATA lt_t TYPE STANDARD TABLE OF usobt_c WITH EMPTY KEY.
    lt_x = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' okflag = i_okflag
                      moddate = '20260105' modtime = '120000' ) ).
    lt_t = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' field = i_field low = i_low
                      moddate = '20260105' modtime = '120000' ) ).
    go_sql->insert_test_data( lt_x ).
    go_sql->insert_test_data( lt_t ).
  ENDMETHOD.

  METHOD given_request.
    " the entry stands in the task of the request
    DATA lt_e070 TYPE STANDARD TABLE OF e070 WITH EMPTY KEY.
    DATA lt_e071 TYPE STANDARD TABLE OF e071 WITH EMPTY KEY.
    lt_e070 = VALUE #( ( trkorr = 'TSTK900002' strkorr = 'TSTK900001' trstatus = i_status trfunction = i_function
                         as4date = i_date as4time = '120000' ) ).
    lt_e071 = VALUE #( ( trkorr = 'TSTK900002' as4pos = 1 pgmid = 'R3TR' object = 'SUSK' obj_name = c_susk ) ).
    go_sql->insert_test_data( lt_e070 ).
    go_sql->insert_test_data( lt_e071 ).
  ENDMETHOD.

  METHOD given_binding.
    DATA lt_tadir TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.
    DATA lt_tdevc TYPE STANDARD TABLE OF tdevc WITH EMPTY KEY.
    DATA lt_hash  TYPE STANDARD TABLE OF usobhash WITH EMPTY KEY.
    lt_tadir = VALUE #( ( pgmid = 'R3TR' object = 'G4BA' obj_name = c_srvb devclass = 'ZTEST' ) ).
    lt_tdevc = VALUE #( ( devclass = 'ZTEST' korrflag = i_korrflag ) ).
    lt_hash  = VALUE #( ( name = c_hash type = 'HT' pgmid = 'R3TR' object = 'G4BA' obj_name = c_srvb ) ).
    go_sql->insert_test_data( lt_tadir ).
    go_sql->insert_test_data( lt_tdevc ).
    go_sql->insert_test_data( lt_hash ).
  ENDMETHOD.

  METHOD input.
    rs = VALUE #( object = `G4BA` name = c_srvb
                  authorizations = VALUE #( ( object = `Z_OBJ` okflag = `Y`
                                              fields = VALUE #( ( field = i_field values = it_values ) ) ) ) ).
  ENDMETHOD.

  METHOD unrecorded.
    r = mo_cut->su24_unrecorded( i_object = 'G4BA' i_name = c_srvb i_hash = c_hash i_type = 'HT' ).
  ENDMETHOD.

  METHOD categories.
    mo_cut->detect( ).
    LOOP AT mo_cut->mt_rows INTO DATA(ls_row).
      r = |{ r }{ ls_row-category } |.
    ENDLOOP.
    r = condense( r ).
  ENDMETHOD.

  METHOD write_not_in_input.
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_su24( i_object = 'G4BA' i_name = c_srvb i_test = abap_true )
                                         exp = 'ERROR*not in the input' ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD write_without_hash.
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_su24( i_object = 'G4BA' i_name = c_srvb i_test = abap_true )
                                         exp = 'ERROR*USOBHASH*' ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD write_test_run.
    given_binding( ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_su24( i_object = 'G4BA' i_name = c_srvb i_test = abap_true )
                                         exp = 'Add Z_OBJ*record in TSTK900001' ).
  ENDMETHOD.

  METHOD write_test_run_local.
    given_binding( i_korrflag = '' ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_su24( i_object = 'G4BA' i_name = c_srvb i_test = abap_true )
                                         exp = 'Add Z_OBJ*not recorded (package ZTEST*' ).
  ENDMETHOD.

  METHOD write_test_run_no_request.
    CLEAR p_trkorr.
    given_binding( ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_su24( i_object = 'G4BA' i_name = c_srvb i_test = abap_true )
                                         exp = 'Add Z_OBJ*P_TRKORR is empty*' ).
  ENDMETHOD.

  METHOD write_only_recording.
    " values complete, entry in the request: SU24 is not written again
    given_binding( ).
    given_su24( i_low = '03' ).
    given_request( 'D' ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_su24( i_object = 'G4BA' i_name = c_srvb i_test = abap_false )
                                         exp = '*unchanged, recorded in TSTK900001' ).
    cl_abap_unit_assert=>assert_false( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD write_only_recording_fails.
    " nothing to write and no request: the values would stay unrecorded
    CLEAR p_trkorr.
    given_binding( ).
    given_su24( i_low = '03' ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_su24( i_object = 'G4BA' i_name = c_srvb i_test = abap_false )
                                         exp = 'ERROR*unchanged*P_TRKORR is empty*' ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD own_value_stays.
    given_su24( i_low = '06' ).
    mo_cut->su24_merge( EXPORTING is_su24 = input( it_values = VALUE #( ( `03` ) ) ) i_name = c_hash i_type = 'HT'
                        IMPORTING et_t = DATA(lt_t) et_add = DATA(lt_add) et_hint = DATA(lt_hint) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_t[ field = 'ACTVT' low = '06' ] ) ) ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_t[ field = 'ACTVT' low = '03' ] ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_add exp = VALUE string_table( ( `Z_OBJ-ACTVT=03` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hint exp = VALUE string_table( ( `Z_OBJ-ACTVT=06` ) ) ).
  ENDMETHOD.

  METHOD missing_value_added.
    given_su24( i_low = '03' ).
    mo_cut->su24_merge( EXPORTING is_su24 = input( it_values = VALUE #( ( `03` ) ( `02` ) ) ) i_name = c_hash i_type = 'HT'
                        IMPORTING et_t = DATA(lt_t) et_add = DATA(lt_add) et_hint = DATA(lt_hint) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_t ) exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = lt_add exp = VALUE string_table( ( `Z_OBJ-ACTVT=02` ) ) ).
    cl_abap_unit_assert=>assert_initial( lt_hint ).
  ENDMETHOD.

  METHOD own_indicator_stays.
    given_su24( i_okflag = 'N' i_low = '03' ).
    mo_cut->su24_merge( EXPORTING is_su24 = input( it_values = VALUE #( ( `02` ) ) ) i_name = c_hash i_type = 'HT'
                        IMPORTING et_x = DATA(lt_x) et_add = DATA(lt_add) et_hint = DATA(lt_hint) ).
    cl_abap_unit_assert=>assert_equals( act = lt_x[ object = 'Z_OBJ' ]-okflag exp = 'N' ).
    cl_abap_unit_assert=>assert_initial( lt_add ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_hint ) exp = 1 ).
  ENDMETHOD.

  METHOD unmaintained_replaced.
    given_su24( i_okflag = 'U' i_low = '03' ).
    mo_cut->su24_merge( EXPORTING is_su24 = input( it_values = VALUE #( ( `03` ) ) ) i_name = c_hash i_type = 'HT'
                        IMPORTING et_x = DATA(lt_x) et_add = DATA(lt_add) ).
    cl_abap_unit_assert=>assert_equals( act = lt_x[ object = 'Z_OBJ' ]-okflag exp = 'Y' ).
    cl_abap_unit_assert=>assert_not_initial( lt_add ).
  ENDMETHOD.

  METHOD filled_open_field_no_hint.
    given_su24( i_field = 'ZFIELD' i_low = 'A' ).
    mo_cut->su24_merge( EXPORTING is_su24 = input( i_field = 'ZFIELD' it_values = VALUE #( ) ) i_name = c_hash i_type = 'HT'
                        IMPORTING et_add = DATA(lt_add) et_hint = DATA(lt_hint) ).
    cl_abap_unit_assert=>assert_initial( lt_add ).
    cl_abap_unit_assert=>assert_initial( lt_hint ).
  ENDMETHOD.

  METHOD star_in_open_field_hint.
    given_su24( i_field = 'ZFIELD' i_low = '*' ).
    mo_cut->su24_merge( EXPORTING is_su24 = input( i_field = 'ZFIELD' it_values = VALUE #( ) ) i_name = c_hash i_type = 'HT'
                        IMPORTING et_hint = DATA(lt_hint) ).
    cl_abap_unit_assert=>assert_equals( act = lt_hint exp = VALUE string_table( ( `Z_OBJ-ZFIELD=*` ) ) ).
  ENDMETHOD.

  METHOD value_replaces_open_entry.
    given_su24( i_low = '' ).
    mo_cut->su24_merge( EXPORTING is_su24 = input( it_values = VALUE #( ( `03` ) ) ) i_name = c_hash i_type = 'HT'
                        IMPORTING et_t = DATA(lt_t) ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_t ) exp = 1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_t[ field = 'ACTVT' low = '03' ] ) ) ).
  ENDMETHOD.

  METHOD in_open_request.
    given_request( i_status = 'D' ).
    cl_abap_unit_assert=>assert_true( mo_cut->su24_in_request( c_susk ) ).
    p_trkorr = 'TSTK900099'.
    cl_abap_unit_assert=>assert_false( act = mo_cut->su24_in_request( c_susk ) msg = 'entry of another request' ).
  ENDMETHOD.

  METHOD in_released_request.
    given_request( i_status = 'R' ).
    cl_abap_unit_assert=>assert_false( mo_cut->su24_in_request( c_susk ) ).
  ENDMETHOD.

  METHOD unrecorded_no_request.
    given_binding( ).
    given_su24( i_low = '03' ).
    cl_abap_unit_assert=>assert_true( unrecorded( ) ).
  ENDMETHOD.

  METHOD recorded_open_request.
    given_binding( ).
    given_su24( i_low = '03' ).
    given_request( i_status = 'D' i_date = '20260101' ).
    cl_abap_unit_assert=>assert_false( unrecorded( ) ).
  ENDMETHOD.

  METHOD recorded_released_later.
    given_binding( ).
    given_su24( i_low = '03' ).
    given_request( i_status = 'R' i_date = '20260110' ).
    cl_abap_unit_assert=>assert_false( unrecorded( ) ).
  ENDMETHOD.

  METHOD unrecorded_changed_later.
    given_binding( ).
    given_su24( i_low = '03' ).
    given_request( i_status = 'R' i_date = '20260101' ).
    cl_abap_unit_assert=>assert_true( unrecorded( ) ).
  ENDMETHOD.

  METHOD unrecorded_transport_of_copies.
    given_binding( ).
    given_su24( i_low = '03' ).
    given_request( i_status = 'R' i_date = '20260110' i_function = 'T' ).
    cl_abap_unit_assert=>assert_true( unrecorded( ) ).
  ENDMETHOD.

  METHOD local_package_is_no_finding.
    given_binding( i_korrflag = '' ).
    given_su24( i_low = '03' ).
    cl_abap_unit_assert=>assert_false( unrecorded( ) ).
  ENDMETHOD.

  METHOD detect_waiting.
    DATA lt_tadir TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.
    lt_tadir = VALUE #( ( pgmid = 'R3TR' object = 'G4BA' obj_name = c_srvb devclass = 'ZTEST' ) ).
    go_sql->insert_test_data( lt_tadir ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `SU24_WAITING` ).
  ENDMETHOD.

  METHOD detect_missing.
    given_binding( ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `SU24_MISSING` ).
  ENDMETHOD.

  METHOD detect_update.
    " a value of the input is missing, or everything is there but in no request
    given_binding( ).
    given_su24( i_low = '03' ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ( `02` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `SU24_UPDATE` ).
    CLEAR mo_cut->mt_rows.
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `SU24_UPDATE` ).
    CLEAR mo_cut->mt_rows.
    given_request( i_status = 'D' ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD detect_differs.
    given_binding( ).
    given_su24( i_low = '*' ).
    given_request( i_status = 'D' ).
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `SU24_DIFFERS` ).
    cl_abap_unit_assert=>assert_initial( act = mo_cut->mt_rows[ 1 ]-action msg = 'hint only' ).
  ENDMETHOD.

  METHOD detect_unknown_binding.
    " documents today's behaviour: a binding that does not exist gives no row
    mo_cut->ms_content-su24 = VALUE #( ( input( it_values = VALUE #( ( `03` ) ) ) ) ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.
ENDCLASS.


CLASS ltc_role DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PUBLIC SECTION.
    INTERFACES lif_test.
  PRIVATE SECTION.
    CONSTANTS: c_hash TYPE usobhash-name VALUE 'TESTHASH0000000000000000000002',
               c_job  TYPE sobj_name VALUE 'ZJOB_TEST'.
    CLASS-DATA go_sql TYPE REF TO if_osql_test_environment.
    DATA mo_cut TYPE REF TO lcl_deployer.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS given_role IMPORTING i_mark TYPE csequence DEFAULT lcl_deployer=>c_role_mark.
    METHODS given_value IMPORTING i_low TYPE csequence i_modified TYPE csequence DEFAULT 'S'
                                  i_deleted TYPE csequence DEFAULT ''.
    METHODS given_job_in_menu IMPORTING i_exists TYPE abap_bool.
    METHODS given_proposal IMPORTING i_low TYPE csequence.
    METHODS given_assignment.
    METHODS given_profile.
    METHODS categories RETURNING VALUE(r) TYPE string.
    METHODS mark_of_this_report FOR TESTING.
    METHODS open_field_named FOR TESTING.
    METHODS open_field_deactivated FOR TESTING.
    METHODS lost_value_named FOR TESTING.
    METHODS lost_not_if_proposed FOR TESTING.
    METHODS lost_not_if_in_input FOR TESTING.
    METHODS lost_not_if_changed_in_pfcg FOR TESTING.
    METHODS dead_job_leaves FOR TESTING.
    METHODS existing_job_is_not_dead FOR TESTING.
    METHODS dead_job_stays_in_other_role FOR TESTING.
    METHODS uninstall_own_role FOR TESTING.
    METHODS uninstall_part_keeps_role FOR TESTING.
    METHODS uninstall_part_keeps_user FOR TESTING.
    METHODS uninstall_user FOR TESTING.
    METHODS uninstall_sap_role FOR TESTING.
    METHODS user_waits_for_role FOR TESTING.
    METHODS user_not_assigned FOR TESTING.
    METHODS user_without_profile_entry FOR TESTING.
    METHODS user_role_with_open_fields FOR TESTING.
ENDCLASS.

CLASS ltc_role IMPLEMENTATION.
  METHOD class_setup.
    go_sql = cl_osql_test_environment=>create( VALUE #(
      ( 'AGR_DEFINE' ) ( 'AGR_TEXTS' ) ( 'AGR_1251' ) ( 'AGR_1252' ) ( 'AGR_1016' ) ( 'AGR_BUFFI' ) ( 'AGR_HIER' )
      ( 'AGR_TCODES' ) ( 'AGR_USERS' ) ( 'USR10' ) ( 'UST04' ) ( 'USOBHASH' ) ( 'USOBX_C' ) ( 'USOBT_C' ) ( 'USOBX' )
      ( 'USOBT' ) ( 'TADIR' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_sql->destroy( ).
  ENDMETHOD.

  METHOD setup.
    go_sql->clear_doubles( ).
    CLEAR: p_part, p_bcat, p_sbas.
    p_role = 'ZTEST_ROLE'.
    p_user = 'ZTEST_USER'.
    mo_cut = ltd_sap=>deployer( ).
  ENDMETHOD.

  METHOD given_role.
    DATA lt_define TYPE STANDARD TABLE OF agr_define WITH EMPTY KEY.
    DATA lt_texts  TYPE STANDARD TABLE OF agr_texts WITH EMPTY KEY.
    lt_define = VALUE #( ( mandt = sy-mandt agr_name = p_role ) ).
    lt_texts  = VALUE #( ( mandt = sy-mandt agr_name = p_role spras = 'E' line = '00001' text = i_mark ) ).
    go_sql->insert_test_data( lt_define ).
    go_sql->insert_test_data( lt_texts ).
  ENDMETHOD.

  METHOD given_value.
    DATA lt_values TYPE STANDARD TABLE OF agr_1251 WITH EMPTY KEY.
    lt_values = VALUE #( ( mandt = sy-mandt agr_name = p_role counter = '000001' object = 'Z_OBJ' field = 'ACTVT'
                           low = i_low modified = i_modified deleted = i_deleted ) ).
    go_sql->insert_test_data( lt_values ).
  ENDMETHOD.

  METHOD given_job_in_menu.
    DATA lt_menu  TYPE STANDARD TABLE OF agr_buffi WITH EMPTY KEY.
    DATA lt_hash  TYPE STANDARD TABLE OF usobhash WITH EMPTY KEY.
    DATA lt_tadir TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.
    lt_menu = VALUE #( ( mandt = sy-mandt agr_name = p_role object_id = 5
                         url = |OT{ 'SERVICE' WIDTH = 20 }{ c_hash WIDTH = 30 }HT| ) ).
    lt_hash = VALUE #( ( name = c_hash type = 'HT' pgmid = 'R3TR' object = 'SAJC' obj_name = c_job ) ).
    go_sql->insert_test_data( lt_menu ).
    go_sql->insert_test_data( lt_hash ).
    IF i_exists = abap_true.
      lt_tadir = VALUE #( ( pgmid = 'R3TR' object = 'SAJC' obj_name = c_job devclass = 'ZTEST' ) ).
      go_sql->insert_test_data( lt_tadir ).
    ENDIF.
  ENDMETHOD.

  METHOD given_proposal.
    DATA lt_x TYPE STANDARD TABLE OF usobx_c WITH EMPTY KEY.
    DATA lt_t TYPE STANDARD TABLE OF usobt_c WITH EMPTY KEY.
    lt_x = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' okflag = 'Y' ) ).
    lt_t = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' field = 'ACTVT' low = i_low ) ).
    go_sql->insert_test_data( lt_x ).
    go_sql->insert_test_data( lt_t ).
  ENDMETHOD.

  METHOD given_assignment.
    DATA lt_users TYPE STANDARD TABLE OF agr_users WITH EMPTY KEY.
    lt_users = VALUE #( ( mandt = sy-mandt agr_name = p_role uname = p_user from_dat = '20200101' to_dat = '99991231' ) ).
    go_sql->insert_test_data( lt_users ).
  ENDMETHOD.

  METHOD given_profile.
    DATA lt_1016  TYPE STANDARD TABLE OF agr_1016 WITH EMPTY KEY.
    DATA lt_usr10 TYPE STANDARD TABLE OF usr10 WITH EMPTY KEY.
    lt_1016  = VALUE #( ( mandt = sy-mandt agr_name = p_role counter = '001' profile = 'T-TEST01' ) ).
    lt_usr10 = VALUE #( ( mandt = sy-mandt profn = 'T-TEST01' aktps = 'A' ) ).
    go_sql->insert_test_data( lt_1016 ).
    go_sql->insert_test_data( lt_usr10 ).
  ENDMETHOD.

  METHOD categories.
    LOOP AT mo_cut->mt_rows INTO DATA(ls_row).
      r = |{ r }{ ls_row-category } |.
    ENDLOOP.
    r = condense( r ).
  ENDMETHOD.

  METHOD mark_of_this_report.
    given_role( ).
    cl_abap_unit_assert=>assert_true( mo_cut->role_by_deployer( ) ).
    p_role = 'ZTEST_OTHER'.
    given_role( i_mark = 'Sales clerk' ).
    cl_abap_unit_assert=>assert_false( mo_cut->role_by_deployer( ) ).
  ENDMETHOD.

  METHOD open_field_named.
    given_value( i_low = '' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->open_fields( ) exp = VALUE string_table( ( `Z_OBJ-ACTVT` ) ) ).
  ENDMETHOD.

  METHOD open_field_deactivated.
    given_value( i_low = '' i_deleted = 'X' ).
    cl_abap_unit_assert=>assert_initial( mo_cut->open_fields( ) ).
  ENDMETHOD.

  METHOD lost_value_named.
    given_job_in_menu( abap_true ).
    given_value( i_low = '06' ).
    given_proposal( '03' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lost_values( ) exp = VALUE string_table( ( `Z_OBJ-ACTVT=06` ) ) ).
  ENDMETHOD.

  METHOD lost_not_if_proposed.
    given_job_in_menu( abap_true ).
    given_value( i_low = '06' ).
    given_proposal( '06' ).
    cl_abap_unit_assert=>assert_initial( mo_cut->lost_values( ) ).
  ENDMETHOD.

  METHOD lost_not_if_in_input.
    " step Developer of the same run adds it to SU24
    given_value( i_low = '06' ).
    mo_cut->ms_content-su24 = VALUE #( ( object = `SAJC` name = c_job authorizations = VALUE #(
      ( object = `Z_OBJ` okflag = `Y` fields = VALUE #( ( field = `ACTVT` values = VALUE #( ( `06` ) ) ) ) ) ) ) ).
    cl_abap_unit_assert=>assert_initial( mo_cut->lost_values( ) ).
  ENDMETHOD.

  METHOD lost_not_if_changed_in_pfcg.
    given_value( i_low = '06' i_modified = 'M' ).
    cl_abap_unit_assert=>assert_initial( mo_cut->lost_values( ) ).
  ENDMETHOD.

  METHOD dead_job_leaves.
    given_role( ).
    given_job_in_menu( abap_false ).
    DATA(lt_dead) = mo_cut->dead_jobs( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_dead ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->job_names( lt_dead ) exp = `ZJOB_TEST` ).
  ENDMETHOD.

  METHOD existing_job_is_not_dead.
    given_role( ).
    given_job_in_menu( abap_true ).
    cl_abap_unit_assert=>assert_initial( mo_cut->dead_jobs( ) ).
  ENDMETHOD.

  METHOD dead_job_stays_in_other_role.
    given_role( i_mark = 'Sales clerk' ).
    given_job_in_menu( abap_false ).
    cl_abap_unit_assert=>assert_initial( mo_cut->dead_jobs( ) ).
  ENDMETHOD.

  METHOD uninstall_own_role.
    given_role( ).
    mo_cut->detect_uninstall_role( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_ROLE` ).
  ENDMETHOD.

  METHOD uninstall_part_keeps_role.
    p_part = abap_true.
    given_role( ).
    given_job_in_menu( abap_true ).
    mo_cut->ms_content-su24 = VALUE #( ( object = `SAJC` name = c_job ) ).
    mo_cut->detect_uninstall_role( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_MENU` ).
  ENDMETHOD.

  METHOD uninstall_part_keeps_user.
    p_part = abap_true.
    given_role( ).
    given_assignment( ).
    mo_cut->detect_uninstall_user( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD uninstall_user.
    given_role( ).
    given_assignment( ).
    mo_cut->detect_uninstall_user( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_USER` ).
    " the role itself goes in the same run, and the assignments with it
    CLEAR mo_cut->mt_rows.
    p_sbas = abap_true.
    mo_cut->detect_uninstall_user( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD uninstall_sap_role.
    p_role = 'SAP_TEST'.
    given_role( i_mark = 'SAP role' ).
    mo_cut->detect_uninstall_role( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_FOREIGN` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD user_waits_for_role.
    mo_cut->detect_user( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `USER_WAITING` ).
  ENDMETHOD.

  METHOD user_not_assigned.
    given_role( ).
    mo_cut->detect_user( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `USER_ASSIGN` ).
  ENDMETHOD.

  METHOD user_without_profile_entry.
    " assigned, but the generated profile is not in the user master
    given_role( ).
    given_assignment( ).
    given_profile( ).
    mo_cut->detect_user( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `USER_ASSIGN` ).
  ENDMETHOD.

  METHOD user_role_with_open_fields.
    " no profile generated yet: nothing to compare
    given_role( ).
    given_assignment( ).
    mo_cut->detect_user( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.
ENDCLASS.


CLASS ltc_launchpad DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PUBLIC SECTION.
    INTERFACES lif_test.
  PRIVATE SECTION.
    CONSTANTS: c_tech TYPE string VALUE 'ZTEST_TC',
               c_page TYPE string VALUE 'X-SAP-UI2-CATALOGPAGE:ZTEST_TC',
               c_chip TYPE string VALUE 'X-SAP-UI2-PAGE:X-SAP-UI2-CATALOGPAGE:ZTEST_TC:TILE1'.
    CLASS-DATA go_sql TYPE REF TO if_osql_test_environment.
    DATA mo_cut TYPE REF TO lcl_deployer.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS given_catalog IMPORTING i_changed TYPE timestamp DEFAULT '20260101120000'.
    METHODS given_app IMPORTING i_changed TYPE timestamp DEFAULT '20260101120000'.
    METHODS given_bsp.
    METHODS given_chip.
    METHODS given_reference IMPORTING i_catalog TYPE csequence i_id TYPE csequence.
    METHODS given_bcat_local.
    METHODS given_bcat_cross_client.
    METHODS given_menu IMPORTING i_catalog TYPE csequence.
    METHODS given_menu_time IMPORTING i_date TYPE d.
    METHODS given_active_value IMPORTING i_low TYPE csequence.
    METHODS given_role_value IMPORTING i_low TYPE csequence.
    METHODS categories RETURNING VALUE(r) TYPE string.
    METHODS new_app FOR TESTING.
    METHODS existing_app FOR TESTING.
    METHODS app_waits_for_bsp FOR TESTING.
    METHODS package_missing FOR TESTING.
    METHODS catalog_not_to_be_created FOR TESTING.
    METHODS broken_reference FOR TESTING.
    METHODS working_reference FOR TESTING.
    METHODS references_counted FOR TESTING.
    METHODS underscore_is_no_wildcard FOR TESTING.
    METHODS own_page_is_no_reference FOR TESTING.
    METHODS chips_without_app FOR TESTING.
    METHODS chips_with_app FOR TESTING.
    METHODS stable_id_is_stable FOR TESTING.
    METHODS bcat_not_entered FOR TESTING.
    METHODS bcat_missing FOR TESTING.
    METHODS bcat_to_be_created FOR TESTING.
    METHODS bcat_local_replaces_catalog FOR TESTING.
    METHODS bcat_cross_client_not_filled FOR TESTING.
    METHODS bcat_cross_client_uninstall FOR TESTING.
    METHODS bcat_cross_client_lacks_app FOR TESTING.
    METHODS bcat_cross_client_has_app FOR TESTING.
    METHODS bcat_cross_client_new_role FOR TESTING.
    METHODS bcat_cross_client_new_app FOR TESTING.
    METHODS menu_node_exact_catalog FOR TESTING.
    METHODS menu_up_to_date FOR TESTING.
    METHODS menu_older_than_app FOR TESTING.
    METHODS menu_never_calculated FOR TESTING.
    METHODS profile_equal FOR TESTING.
    METHODS profile_lacks_value FOR TESTING.
    METHODS profile_org_level_skipped FOR TESTING.
    METHODS create_catalog_not_in_input FOR TESTING.
    METHODS create_catalog_without_package FOR TESTING.
    METHODS create_app_not_in_input FOR TESTING.
    METHODS create_app_without_catalog FOR TESTING.
    METHODS delete_gone FOR TESTING.
ENDCLASS.


CLASS ltc_launchpad IMPLEMENTATION.
  METHOD class_setup.
    go_sql = cl_osql_test_environment=>create( VALUE #(
      ( 'SUI_TM_MM_CAT' ) ( 'SUI_TM_MM_APP' ) ( '/UI2/PB_C_CHIP' ) ( '/UI2/PB_C_CHIPM' ) ( '/UI2/PB_C_PAGE' )
      ( '/UI2/PB_C_PAGEM' ) ( 'TADIR' ) ( 'USOBHASH' ) ( 'USOBX_C' ) ( 'AGR_BUFFI' ) ( 'AGR_TIMEB' ) ( 'AGR_1251' )
      ( 'AGR_1252' ) ( 'AGR_1016' ) ( 'USR10' ) ( 'UST10S' ) ( 'UST12' ) ( 'TTZCU' ) ) ).
  ENDMETHOD.

  METHOD class_teardown.
    go_sql->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_zone TYPE STANDARD TABLE OF ttzcu WITH EMPTY KEY.
    go_sql->clear_doubles( ).
    CLEAR: p_part, p_bcat, p_newbct, p_trkorr.
    p_role   = 'ZTEST_ROLE'.
    p_facnac = 'ZTEST_NAC'.
    p_newcat = abap_true.
    lt_zone = VALUE #( ( client = sy-mandt tzonesys = 'UTC' ) ).
    go_sql->insert_test_data( lt_zone ).
    mo_cut = ltd_sap=>deployer( ).
    mo_cut->ms_content-catalogs = VALUE #( ( id = c_tech ) ).
    mo_cut->ms_content-apps = VALUE #( ( catalog = c_tech semantic_object = `ZObject` action = `manage`
                                         ui5_app_id = `z.test` bsp = `ZTEST_BSP` ) ).
  ENDMETHOD.

  METHOD given_catalog.
    DATA lt_cat TYPE STANDARD TABLE OF sui_tm_mm_cat WITH EMPTY KEY.
    lt_cat = VALUE #( ( id = c_tech changed_at = i_changed ) ).
    go_sql->insert_test_data( lt_cat ).
  ENDMETHOD.

  METHOD given_app.
    DATA lt_app TYPE STANDARD TABLE OF sui_tm_mm_app WITH EMPTY KEY.
    lt_app = VALUE #( ( app_id = 'APP1' cat_id = c_tech sem_obj = 'ZObject' sem_act = 'manage'
                        changed_at = i_changed ) ).
    go_sql->insert_test_data( lt_app ).
  ENDMETHOD.

  METHOD given_bsp.
    DATA lt_tadir TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.
    lt_tadir = VALUE #( ( pgmid = 'R3TR' object = 'WAPA' obj_name = 'ZTEST_BSP' devclass = 'ZTEST' ) ).
    go_sql->insert_test_data( lt_tadir ).
  ENDMETHOD.

  METHOD given_chip.
    DATA lt_chip TYPE STANDARD TABLE OF /ui2/pb_c_chip WITH EMPTY KEY.
    lt_chip = VALUE #( ( id = c_chip parentid = c_page ) ).
    go_sql->insert_test_data( lt_chip ).
  ENDMETHOD.

  METHOD given_reference.
    DATA lt_chip TYPE STANDARD TABLE OF /ui2/pb_c_chipm WITH EMPTY KEY.
    lt_chip = VALUE #( ( mandt = sy-mandt id = |{ i_catalog }:{ i_id }| referencechipid = i_id
                         parentid = |X-SAP-UI2-CATALOGPAGE:{ i_catalog }| ) ).
    go_sql->insert_test_data( lt_chip ).
  ENDMETHOD.

  METHOD given_bcat_local.
    DATA lt_page TYPE STANDARD TABLE OF /ui2/pb_c_pagem WITH EMPTY KEY.
    p_bcat  = 'ZTEST_BC'.
    lt_page = VALUE #( ( mandt = sy-mandt id = 'X-SAP-UI2-CATALOGPAGE:ZTEST_BC' ) ).
    go_sql->insert_test_data( lt_page ).
  ENDMETHOD.

  METHOD given_bcat_cross_client.
    DATA lt_page TYPE STANDARD TABLE OF /ui2/pb_c_page WITH EMPTY KEY.
    p_bcat  = 'ZTEST_BC'.
    lt_page = VALUE #( ( id = 'X-SAP-UI2-CATALOGPAGE:ZTEST_BC' ) ).
    go_sql->insert_test_data( lt_page ).
  ENDMETHOD.

  METHOD given_menu.
    DATA lt_menu TYPE STANDARD TABLE OF agr_buffi WITH EMPTY KEY.
    lt_menu = VALUE #( ( mandt = sy-mandt agr_name = p_role object_id = 7
                         url = |X-SAP-UI2-CATALOGPAGE:{ i_catalog }| ) ).
    go_sql->insert_test_data( lt_menu ).
  ENDMETHOD.

  METHOD given_menu_time.
    DATA lt_time TYPE STANDARD TABLE OF agr_timeb WITH EMPTY KEY.
    lt_time = VALUE #( ( mandt = sy-mandt agr_name = p_role change_dat = i_date change_tim = '120000' ) ).
    go_sql->insert_test_data( lt_time ).
  ENDMETHOD.

  METHOD given_active_value.
    DATA lt_1016  TYPE STANDARD TABLE OF agr_1016 WITH EMPTY KEY.
    DATA lt_usr10 TYPE STANDARD TABLE OF usr10 WITH EMPTY KEY.
    DATA lt_10s   TYPE STANDARD TABLE OF ust10s WITH EMPTY KEY.
    DATA lt_12    TYPE STANDARD TABLE OF ust12 WITH EMPTY KEY.
    lt_1016  = VALUE #( ( mandt = sy-mandt agr_name = p_role counter = '001' profile = 'T-TEST01' ) ).
    lt_usr10 = VALUE #( ( mandt = sy-mandt profn = 'T-TEST01' aktps = 'A' ) ).
    lt_10s   = VALUE #( ( mandt = sy-mandt profn = 'T-TEST01' aktps = 'A' objct = 'Z_OBJ' auth = 'T-TEST0100' ) ).
    lt_12    = VALUE #( ( mandt = sy-mandt objct = 'Z_OBJ' auth = 'T-TEST0100' aktps = 'A' field = 'ACTVT'
                          von = i_low ) ).
    go_sql->insert_test_data( lt_1016 ).
    go_sql->insert_test_data( lt_usr10 ).
    go_sql->insert_test_data( lt_10s ).
    go_sql->insert_test_data( lt_12 ).
  ENDMETHOD.

  METHOD given_role_value.
    DATA lt_values TYPE STANDARD TABLE OF agr_1251 WITH EMPTY KEY.
    lt_values = VALUE #( ( mandt = sy-mandt agr_name = p_role counter = '000001' object = 'Z_OBJ' field = 'ACTVT'
                           low = i_low ) ).
    go_sql->insert_test_data( lt_values ).
  ENDMETHOD.

  METHOD categories.
    LOOP AT mo_cut->mt_rows INTO DATA(ls_row).
      r = |{ r }{ ls_row-category } |.
    ENDLOOP.
    r = condense( r ).
  ENDMETHOD.

  METHOD new_app.
    given_bsp( ).
    mo_cut->detect( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `LP_CATALOG LP_APP` ).
  ENDMETHOD.

  METHOD existing_app.
    given_bsp( ).
    given_catalog( ).
    given_app( ).
    mo_cut->detect( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD app_waits_for_bsp.
    " a hint with the name of the BSP: no action and no error, callers show it as a follow-up
    given_catalog( ).
    mo_cut->detect( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `LP_APP_WAITING` ).
    DATA(ls_row) = mo_cut->mt_rows[ 1 ].
    cl_abap_unit_assert=>assert_equals( act = ls_row-obj_name exp = 'ZObject-manage' ).
    cl_abap_unit_assert=>assert_char_cp( act = ls_row-info exp = `*ZTEST_BSP not found*` ).
    cl_abap_unit_assert=>assert_initial( ls_row-action ).
    cl_abap_unit_assert=>assert_true( ls_row-follow ).
    cl_abap_unit_assert=>assert_false( ls_row-failed ).
  ENDMETHOD.

  METHOD package_missing.
    CLEAR p_facnac.
    given_bsp( ).
    mo_cut->detect( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `CONTENT_ERROR` ).
  ENDMETHOD.

  METHOD catalog_not_to_be_created.
    p_newcat = abap_false.
    given_bsp( ).
    mo_cut->detect( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `CAT_MISSING` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD broken_reference.
    " the app is gone, and its BSP too
    given_catalog( ).
    given_reference( i_catalog = 'ZOTHER_BC' i_id = c_chip ).
    mo_cut->detect( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `LP_BROKEN_REF LP_APP_WAITING` ).
  ENDMETHOD.

  METHOD working_reference.
    given_chip( ).
    given_reference( i_catalog = 'ZOTHER_BC' i_id = c_chip ).
    cl_abap_unit_assert=>assert_initial( mo_cut->catalog_references( i_catalog = c_tech i_broken = abap_true ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->catalog_references( i_catalog = c_tech i_broken = abap_false )
                                        exp = `ZOTHER_BC (1)` ).
  ENDMETHOD.

  METHOD references_counted.
    given_reference( i_catalog = 'ZA_BC' i_id = c_chip ).
    given_reference( i_catalog = 'ZA_BC' i_id = |{ c_chip }_TM| ).
    given_reference( i_catalog = 'ZB_BC' i_id = c_chip ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->catalog_references( i_catalog = c_tech i_broken = abap_false )
                                        exp = `ZA_BC (2), ZB_BC (1)` ).
  ENDMETHOD.

  METHOD underscore_is_no_wildcard.
    given_reference( i_catalog = 'ZA_BC' i_id = `X-SAP-UI2-PAGE:X-SAP-UI2-CATALOGPAGE:ZTESTXTC:TILE1` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->catalog_references( i_catalog = c_tech i_broken = abap_false ) ).
  ENDMETHOD.

  METHOD own_page_is_no_reference.
    given_reference( i_catalog = c_tech i_id = c_chip ).
    cl_abap_unit_assert=>assert_initial( mo_cut->catalog_references( i_catalog = c_tech i_broken = abap_false ) ).
  ENDMETHOD.

  METHOD chips_without_app.
    " the app is gone: the IDs this report creates still name its tile and target mapping
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->app_chips( ) ) exp = 2 ).
  ENDMETHOD.

  METHOD chips_with_app.
    given_app( ).
    DATA(lt_chips) = mo_cut->app_chips( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_chips ) exp = 3 ).
    cl_abap_unit_assert=>assert_table_contains(
      line = `X-SAP-UI2-PAGE:X-SAP-UI2-CATALOGPAGE:ZTEST_TC:APP1_TM` table = lt_chips ).
  ENDMETHOD.

  METHOD stable_id_is_stable.
    " a changed ID would create every app a second time
    cl_abap_unit_assert=>assert_equals( act = mo_cut->stable_id( `ABC` ) exp = `902FBDD2B1DF0C4F70B4A5D23525E932` ).
  ENDMETHOD.

  METHOD bcat_not_entered.
    given_menu( c_tech ).
    cl_abap_unit_assert=>assert_false( mo_cut->use_bcat( ) ).
    cl_abap_unit_assert=>assert_initial( mo_cut->duplicate_nodes( ) ).
  ENDMETHOD.

  METHOD bcat_missing.
    p_bcat = 'ZTEST_BC'.
    given_menu( c_tech ).
    mo_cut->detect_bcat( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `BCAT_MISSING` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->duplicate_nodes( ) ).
  ENDMETHOD.

  METHOD bcat_to_be_created.
    p_bcat   = 'ZTEST_BC'.
    p_newbct = abap_true.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->menu_catalogs( ) exp = VALUE string_table( ( `ZTEST_BC` ) ) ).
  ENDMETHOD.

  METHOD bcat_local_replaces_catalog.
    given_bcat_local( ).
    given_menu( c_tech ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->duplicate_nodes( ) ) exp = 1 ).
  ENDMETHOD.

  METHOD bcat_cross_client_not_filled.
    given_bcat_cross_client( ).
    mo_cut->detect_bcat( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `BCAT_FOREIGN` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD bcat_cross_client_uninstall.
    given_bcat_cross_client( ).
    mo_cut->detect_uninstall_bcat( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `BCAT_FOREIGN` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD bcat_cross_client_lacks_app.
    " nobody fills this business catalog: without the technical catalog the role would lose the app
    given_bcat_cross_client( ).
    given_chip( ).
    given_menu( c_tech ).
    cl_abap_unit_assert=>assert_initial( mo_cut->duplicate_nodes( ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->menu_catalogs( )
                                        exp = VALUE string_table( ( `ZTEST_BC` ) ( c_tech ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->role_missing_catalogs( )
                                        exp = VALUE string_table( ( `ZTEST_BC` ) ) ).
    mo_cut->detect_bcat( ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*1 reference(s) missing*` ).
  ENDMETHOD.

  METHOD bcat_cross_client_has_app.
    given_bcat_cross_client( ).
    given_chip( ).
    given_menu( c_tech ).
    given_reference( i_catalog = 'ZTEST_BC' i_id = c_chip ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->duplicate_nodes( ) ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->menu_catalogs( ) exp = VALUE string_table( ( `ZTEST_BC` ) ) ).
  ENDMETHOD.

  METHOD bcat_cross_client_new_role.
    " the technical catalog stays in a role, it is not added to one
    given_bcat_cross_client( ).
    given_chip( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->menu_catalogs( ) exp = VALUE string_table( ( `ZTEST_BC` ) ) ).
  ENDMETHOD.

  METHOD bcat_cross_client_new_app.
    " a test run knows the app that the real run creates before the role
    given_bcat_cross_client( ).
    given_chip( ).
    given_reference( i_catalog = 'ZTEST_BC' i_id = c_chip ).
    given_menu( c_tech ).
    p_test = abap_true.
    mo_cut->mt_rows = VALUE #( ( category = 'LP_APP' object = 'UIAD' obj_name = 'ZObject-manage' ) ).
    cl_abap_unit_assert=>assert_initial( mo_cut->duplicate_nodes( ) ).
  ENDMETHOD.

  METHOD menu_node_exact_catalog.
    given_menu( |{ c_tech }_2| ).
    cl_abap_unit_assert=>assert_initial( mo_cut->menu_nodes( VALUE #( ( c_tech ) ) ) ).
    go_sql->clear_doubles( ).
    given_menu( |{ c_tech }?sap-client=001| ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->menu_nodes( VALUE #( ( c_tech ) ) ) ) exp = 1 ).
  ENDMETHOD.

  METHOD menu_up_to_date.
    given_catalog( ).
    given_app( ).
    given_menu_time( '20260102' ).
    cl_abap_unit_assert=>assert_initial( mo_cut->menu_outdated( ) ).
  ENDMETHOD.

  METHOD menu_older_than_app.
    given_catalog( ).
    given_app( i_changed = '20260103120000' ).
    given_menu_time( '20260102' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->menu_outdated( ) exp = `2026-01-03T12:00:00 UTC` ).
  ENDMETHOD.

  METHOD menu_never_calculated.
    given_catalog( ).
    cl_abap_unit_assert=>assert_initial( mo_cut->menu_outdated( ) ).
  ENDMETHOD.

  METHOD profile_equal.
    given_active_value( '03' ).
    given_role_value( '03' ).
    cl_abap_unit_assert=>assert_initial( mo_cut->profile_differs( ) ).
  ENDMETHOD.

  METHOD profile_lacks_value.
    given_active_value( '03' ).
    given_role_value( '02' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->profile_differs( ) exp = `Z_OBJ-ACTVT=02 (only in the role)` ).
  ENDMETHOD.

  METHOD profile_org_level_skipped.
    given_active_value( '1000' ).
    given_role_value( '$BUKRS' ).
    cl_abap_unit_assert=>assert_initial( mo_cut->profile_differs( ) ).
  ENDMETHOD.

  METHOD create_catalog_not_in_input.
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_catalog( i_name = 'ZNOPE' i_test = abap_true )
                                         exp = 'ERROR*not in the input' ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD create_catalog_without_package.
    CLEAR p_facnac.
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_catalog( i_name = c_tech i_test = abap_true )
                                         exp = 'ERROR*P_FACNAC*' ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD create_app_not_in_input.
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_lp_app( i_name = 'ZOther-display' i_test = abap_true )
                                         exp = 'ERROR*not in the input' ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD create_app_without_catalog.
    p_newcat = abap_false.
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_lp_app( i_name = 'ZObject-manage' i_test = abap_true )
                                         exp = 'ERROR*missing*' ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD delete_gone.
    " a second uninstall finds nothing and is no failure
    cl_abap_unit_assert=>assert_equals( act = mo_cut->delete_catalog( i_name = c_tech i_test = abap_false )
                                        exp = `Gone already` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->delete_app( i_name = 'ZObject-manage' i_test = abap_false )
                                        exp = `Gone already` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->delete_su24( i_object = 'G4BA' i_name = 'ZNOPE'
                                                                   i_test = abap_false )
                                        exp = `Gone already` ).
    cl_abap_unit_assert=>assert_false( mo_cut->mv_failed ).
  ENDMETHOD.
ENDCLASS.


CLASS lcx_with_details DEFINITION INHERITING FROM cx_no_check FOR TESTING.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_message,
             plaintext TYPE string,
           END OF ty_message.
    DATA mt_additional_messages TYPE STANDARD TABLE OF ty_message WITH EMPTY KEY.
ENDCLASS.
CLASS lcx_with_details IMPLEMENTATION.
ENDCLASS.


CLASS ltd_sap IMPLEMENTATION.
  METHOD deployer.
    DATA(lo_sap) = NEW ltd_sap( ).
    r = NEW #( ).
    r->mi_auth      = lo_sap.
    r->mi_gui       = lo_sap.
    r->mi_su24      = lo_sap.
    r->mi_launchpad = lo_sap.
    r->mi_role      = lo_sap.
  ENDMETHOD.

  METHOD check_doubles.
    " a new test table is empty, the real ones are not
    doubles_gone( ).
    LOOP AT VALUE string_table( ( `/UI2/PB_C_PAGEM` ) ( `/UI5/APPIDX` ) ( `AGR_1016` ) ( `AGR_1251` ) ( `AGR_BUFFI` )
                                ( `AGR_DEFINE` ) ( `AGR_TEXTS` ) ( `AGR_USERS` ) ( `E070` ) ( `E071` )
                                ( `SUI_TM_MM_APP` ) ( `SUI_TM_MM_CAT` ) ( `USOBT_C` ) ( `USOBX_C` ) ( `USR10` )
                                ( `UST04` ) ) INTO DATA(lv_table).
      SELECT SINGLE @abap_true FROM (lv_table) INTO @DATA(lv_filled).
      cl_abap_unit_assert=>assert_subrc( exp = 4 msg = |{ lv_table } is no test table| ).
    ENDLOOP.
    gv_doubles = abap_true.
  ENDMETHOD.

  METHOD doubles_gone.
    CLEAR gv_doubles.
  ENDMETHOD.

  METHOD called.
    LOOP AT mt_calls TRANSPORTING NO FIELDS WHERE table_line CP i_call.
      r = abap_true.
    ENDLOOP.
  ENDMETHOD.

  METHOD allowed.
    r = xsdbool( NOT line_exists( mt_denied[ table_line = i_auth ] ) ).
  ENDMETHOD.

  METHOD call.
    cl_abap_unit_assert=>assert_true( act = gv_doubles msg = |{ i_name }: no test tables, nothing written| ).
    APPEND condense( |{ i_name } { i_with }| ) TO mt_calls.
    IF mv_raises = i_name.
      RAISE EXCEPTION NEW lcx_with_details( ).
    ENDIF.
    r = xsdbool( NOT line_exists( mt_idle[ table_line = i_name ] ) ).
  ENDMETHOD.

  METHOD lif_auth~develop.
    r = allowed( |{ i_type } { i_activity }{ COND #( WHEN i_package IS NOT INITIAL THEN | { i_package }| ) }| ).
  ENDMETHOD.
  METHOD lif_auth~role.
    r = allowed( |ROLE { i_activity }| ).
  ENDMETHOD.
  METHOD lif_auth~assign_role.
    r = allowed( `ASSIGN` ).
  ENDMETHOD.
  METHOD lif_auth~user_comparison.
    r = allowed( `PFUD` ).
  ENDMETHOD.
  METHOD lif_auth~user_group.
    r = allowed( |GROUP { i_class } { i_activity }| ).
  ENDMETHOD.
  METHOD lif_auth~launchpad_config.
    r = allowed( |CONFIG { i_activity }| ).
  ENDMETHOD.
  METHOD lif_auth~global_caches.
    r = allowed( `CACHES` ).
  ENDMETHOD.
  METHOD lif_auth~su24.
    r = allowed( `SU24` ).
  ENDMETHOD.

  METHOD lif_gui~in_background.
    r = mv_background.
  ENDMETHOD.
  METHOD lif_gui~show_list.
    mv_shown = lines( ct_list ).
    mt_column = it_column.
    mv_title = i_title.
  ENDMETHOD.
  METHOD lif_gui~show_details.
    mv_html = i_html.
  ENDMETHOD.
  METHOD lif_gui~open_su24.
    r = call( i_name = `open_su24` i_with = |{ i_name } { i_type }| ).
  ENDMETHOD.
  METHOD lif_gui~message.
    APPEND i_text TO mt_text.
  ENDMETHOD.

  METHOD lif_su24~write.
    e_rc = mv_rc.
    et_log = CONV #( mt_return ).
    CHECK call( `write_su24` ) = abap_true.
    MODIFY usobx_c FROM TABLE @ir_x->*.
    MODIFY usobt_c FROM TABLE @ir_t->*.
  ENDMETHOD.
  METHOD lif_su24~delete.
    rt_log = CONV #( mt_return ).
    CHECK call( `delete_su24` ) = abap_true.
    DELETE FROM usobx_c WHERE name = @i_name AND type = @i_type.
  ENDMETHOD.
  METHOD lif_su24~record.
    rt_messages = mt_messages.
    CHECK call( `record_su24` ) = abap_true.
    MODIFY e070 FROM @( VALUE #( trkorr = 'TSTK900002' strkorr = i_request trstatus = 'D' ) ).
    MODIFY e071 FROM @( VALUE #( trkorr = 'TSTK900002' as4pos = 1 pgmid = 'R3TR' object = 'SUSK' obj_name = i_susk ) ).
  ENDMETHOD.

  METHOD lif_launchpad~create_catalog.
    CHECK call( i_name = `create_catalog` i_with = |{ is_catalog-id } { i_package } { i_request }| ) = abap_true.
    MODIFY sui_tm_mm_cat FROM @( VALUE #( id = is_catalog-id ) ).
  ENDMETHOD.
  METHOD lif_launchpad~create_app.
    CHECK call( i_name = `create_app` i_with = |{ i_icf } { i_package } { i_request }| ) = abap_true.
    MODIFY sui_tm_mm_app FROM @( VALUE #( app_id = i_app_id cat_id = is_app-catalog sem_obj = is_app-semantic_object
                                          sem_act = is_app-action ) ).
  ENDMETHOD.
  METHOD lif_launchpad~delete_app.
    CHECK call( i_name = `delete_app` i_with = |{ i_app_id } { i_request }| ) = abap_true.
    DELETE FROM sui_tm_mm_app WHERE app_id = @i_app_id.
  ENDMETHOD.
  METHOD lif_launchpad~delete_catalog.
    CHECK call( i_name = `delete_catalog` i_with = |{ i_catalog } { i_request }| ) = abap_true.
    DELETE FROM sui_tm_mm_cat WHERE id = @i_catalog.
  ENDMETHOD.
  METHOD lif_launchpad~open_bcat.
    call( i_name = `open_bcat` i_with = i_page ).
  ENDMETHOD.
  METHOD lif_launchpad~read_bcat.
    et_chip  = mt_chip.
    et_title = mt_title.
  ENDMETHOD.
  METHOD lif_launchpad~write_bcat.
    CHECK call( `write_bcat` ) = abap_true.
    mt_chip  = it_chip.
    mt_title = it_title.
    MODIFY /ui2/pb_c_pagem FROM @( VALUE #( id = |X-SAP-UI2-CATALOGPAGE:{ p_bcat }| ) ).
  ENDMETHOD.
  METHOD lif_launchpad~calculate_app_index.
    DATA lv_now TYPE timestamp.
    CHECK call( i_name = `app_index` i_with = i_bsp ) = abap_true.
    GET TIME STAMP FIELD lv_now.
    MODIFY /ui5/appidx FROM @( VALUE #( bsp_appl_name = i_bsp updated_on = lv_now
                                        ui5_rep_error = xsdbool( mv_reason = `index` ) ) ).
  ENDMETHOD.
  METHOD lif_launchpad~clear_global_caches.
    call( `clear_global_caches` ).
    rt_return = mt_return.
  ENDMETHOD.
  METHOD lif_launchpad~clear_user_cache.
    call( i_name = `clear_user_cache` i_with = i_user ).
  ENDMETHOD.
  METHOD lif_launchpad~delete_cache_token.
    call( `delete_cache_token` ).
  ENDMETHOD.

  METHOD lif_role~create.
    e_rc = mv_rc.
    et_return = mt_return.
    CHECK call( i_name = `create_role` i_with = i_text ) = abap_true AND mv_rc = 0.
    MODIFY agr_define FROM @( VALUE #( agr_name = i_role ) ).
    MODIFY agr_texts FROM @( VALUE #( agr_name = i_role spras = 'E' line = '00001' text = i_mark ) ).
  ENDMETHOD.
  METHOD lif_role~delete.
    e_rc = mv_rc.
    CHECK call( `delete_role` ) = abap_true.
    DELETE FROM agr_define WHERE agr_name = @i_role.
  ENDMETHOD.
  METHOD lif_role~generate.
    e_rc = mv_rc.
    et_return = mt_return.
    CHECK call( `generate` ) = abap_true.
    MODIFY agr_1016 FROM @( VALUE #( agr_name = i_role counter = '001' profile = 'T-TEST01' ) ).
    MODIFY usr10 FROM @( VALUE #( profn = 'T-TEST01' aktps = 'A' modda = '20260102' ) ).
    " the merge drops what SU24 no longer proposes
    DELETE FROM agr_1251 WHERE agr_name = @i_role AND low = '06'.
  ENDMETHOD.
  METHOD lif_role~open_menu.
    e_open = call( `open_menu` ).
    et_return = mt_return.
  ENDMETHOD.
  METHOD lif_role~delete_node.
    rt_return = mt_return.
    CHECK call( i_name = `delete_node` i_with = |{ i_node ALPHA = OUT }| ) = abap_true.
    DATA(lv_id) = CONV agr_buffi-object_id( i_node ).
    DELETE FROM agr_buffi WHERE agr_name = @p_role AND object_id = @lv_id.
  ENDMETHOD.
  METHOD lif_role~calculate_node.
    rt_return = mt_return.
    call( i_name = `calculate_node` i_with = |{ i_node ALPHA = OUT }| ).
  ENDMETHOD.
  METHOD lif_role~add_catalog.
    rt_return = mt_return.
    CHECK call( i_name = `add_catalog` i_with = |{ i_catalog } '{ i_text }'| ) = abap_true.
    MODIFY agr_buffi FROM @( VALUE #( agr_name = p_role object_id = 20 + lines( mt_calls )
                                      url = |X-SAP-UI2-CATALOGPAGE:{ i_catalog }?AUTH_DEFAULTS=X&DEST_FES=| ) ).
  ENDMETHOD.
  METHOD lif_role~add_job.
    rt_return = mt_return.
    CHECK call( i_name = `add_job` i_with = is_job-name ) = abap_true.
    MODIFY agr_buffi FROM @( VALUE #( agr_name = p_role object_id = 20 + lines( mt_calls )
                                      url = |OT{ 'SERVICE' WIDTH = 20 }{ is_job-hash WIDTH = 30 }HT| ) ).
  ENDMETHOD.
  METHOD lif_role~record_menu.
    CHECK call( i_name = `record_menu` i_with = i_request ) = abap_true.
    MODIFY e070 FROM @( VALUE #( trkorr = i_request trstatus = 'D' ) ).
    MODIFY e071 FROM @( VALUE #( trkorr = i_request as4pos = 1 pgmid = 'R3TR' object = 'ACGR' obj_name = p_role ) ).
  ENDMETHOD.
  METHOD lif_role~save_menu.
    call( `save_menu` ).
  ENDMETHOD.
  METHOD lif_role~record.
    rt_return = mt_return.
    CHECK call( i_name = `record_role` i_with = i_request ) = abap_true.
    DATA(lv_request) = COND trkorr( WHEN mv_other IS NOT INITIAL THEN mv_other ELSE i_request ).
    MODIFY e070 FROM @( VALUE #( trkorr = lv_request trfunction = 'W' trstatus = 'D' ) ).
    MODIFY e071 FROM @( VALUE #( trkorr = lv_request as4pos = 1 pgmid = 'R3TR' object = 'ACGR' obj_name = i_role ) ).
  ENDMETHOD.
  METHOD lif_role~calculate_services.
    e_rc = mv_rc.
    et_service = mt_service.
    et_return = mt_return.
  ENDMETHOD.
  METHOD lif_role~assign.
    e_rc = mv_rc.
    e_unauthorized = xsdbool( mv_reason = `unauthorized` ).
    e_locked       = xsdbool( mv_reason = `locked` ).
    e_unknown      = xsdbool( mv_reason = `unknown` ).
    CHECK call( i_name = `assign` i_with = |{ it_assignment[ 1 ]-uname }| ) = abap_true.
    MODIFY agr_users FROM @( VALUE #( agr_name = p_role uname = it_assignment[ 1 ]-uname from_dat = sy-datum
                                      to_dat = '99991231' ) ).
  ENDMETHOD.
  METHOD lif_role~unassign.
    e_rc = mv_rc.
    e_unauthorized = xsdbool( mv_reason = `unauthorized` ).
    e_locked       = xsdbool( mv_reason = `locked` ).
    et_return = mt_return.
    CHECK call( i_name = `unassign` i_with = |{ it_assignment[ 1 ]-uname }| ) = abap_true.
    DELETE FROM agr_users WHERE agr_name = @p_role.
  ENDMETHOD.
  METHOD lif_role~compare_users.
    CHECK call( `compare_users` ) = abap_true.
    INSERT ust04 FROM @( VALUE #( bname = p_user profile = 'T-TEST01' ) ).
  ENDMETHOD.
ENDCLASS.


" the steps as a whole: what they find, say and call. SAP is replaced by LTD_SAP, nothing here changes
" a system
CLASS ltc_steps DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PUBLIC SECTION.
    INTERFACES lif_test.
  PRIVATE SECTION.
    CONSTANTS: c_tech TYPE string VALUE 'ZTEST_TC',
               c_hash TYPE usobhash-name VALUE 'TESTHASH0000000000000000000003',
               c_job  TYPE sobj_name VALUE 'ZJOB_TEST'.
    CLASS-DATA go_sql TYPE REF TO if_osql_test_environment.
    DATA mo_cut TYPE REF TO lcl_deployer.
    DATA mo_sap TYPE REF TO ltd_sap.
    CLASS-METHODS class_setup.
    CLASS-METHODS class_teardown.
    METHODS setup.
    METHODS teardown.
    METHODS input_catalog.
    METHODS input_job IMPORTING it_values TYPE string_table OPTIONAL.
    METHODS given_catalog.
    METHODS given_app.
    METHODS given_role IMPORTING i_mark TYPE csequence DEFAULT lcl_deployer=>c_role_mark.
    METHODS given_catalog_in_menu.
    METHODS given_menu_time IMPORTING i_date TYPE d DEFAULT '20260102'.
    METHODS given_job.
    METHODS given_job_in_menu.
    METHODS given_proposal IMPORTING i_low TYPE csequence.
    METHODS given_role_value IMPORTING i_low TYPE csequence i_counter TYPE csequence DEFAULT '000001'.
    METHODS given_profile.
    METHODS given_active_value IMPORTING i_low TYPE csequence.
    METHODS given_client IMPORTING i_recording TYPE csequence.
    METHODS given_role_request IMPORTING i_function TYPE trfunction DEFAULT 'W' i_status TYPE trstatus DEFAULT 'D'.
    METHODS given_package IMPORTING i_korrflag TYPE csequence.
    METHODS categories RETURNING VALUE(r) TYPE string.
    METHODS test_run_of IMPORTING i_category TYPE csequence i_object TYPE csequence DEFAULT ''
                                  i_name TYPE csequence DEFAULT '' RETURNING VALUE(r) TYPE string.
    METHODS exported RETURNING VALUE(rt) TYPE lcl_deployer=>tt_row.

    METHODS basis_without_content FOR TESTING.
    METHODS basis_without_role FOR TESTING.
    METHODS basis_job_without_role FOR TESTING.
    METHODS role_new FOR TESTING.
    METHODS role_not_to_be_created FOR TESTING.
    METHODS role_waits_for_catalog FOR TESTING.
    METHODS role_after_catalog_of_test_run FOR TESTING.
    METHODS role_waits_for_job FOR TESTING.
    METHODS role_sap FOR TESTING.
    METHODS role_complete FOR TESTING.
    METHODS role_lacks_catalog FOR TESTING.
    METHODS role_lacks_job FOR TESTING.
    METHODS role_with_dead_job FOR TESTING.
    METHODS role_older_than_app FOR TESTING.
    METHODS role_two_catalogs FOR TESTING.
    METHODS role_without_profile FOR TESTING.
    METHODS role_lacks_object FOR TESTING.
    METHODS role_lacks_value FOR TESTING.
    METHODS role_open_field FOR TESTING.
    METHODS role_open_field_has_value FOR TESTING.
    METHODS role_surplus FOR TESTING.
    METHODS role_stale FOR TESTING.
    METHODS role_test_text FOR TESTING.
    METHODS role_test_text_jobs FOR TESTING.
    METHODS job_deletes FOR TESTING.
    METHODS recording_without_request FOR TESTING.
    METHODS recording_not_in_this_client FOR TESTING.
    METHODS recording_in_request FOR TESTING.
    METHODS recording_missed FOR TESTING.
    METHODS recording_in_other_request FOR TESTING.
    METHODS recording_by_task FOR TESTING.
    METHODS recording_wrong_request FOR TESTING.
    METHODS uninstall_finds_all FOR TESTING.
    METHODS uninstall_nothing_there FOR TESTING.
    METHODS uninstall_other_origin FOR TESTING.
    METHODS test_run_launchpad FOR TESTING.
    METHODS test_run_role_and_user FOR TESTING.
    METHODS local_package_no_request FOR TESTING.
    METHODS recording_package_request FOR TESTING.
    METHODS cache_only_after_change FOR TESTING.
    METHODS cache_preview FOR TESTING.
    METHODS run_broken_json FOR TESTING.
    METHODS run_cache_only FOR TESTING.
    METHODS step_not_selected FOR TESTING.
    METHODS step_named_in_row FOR TESTING.
    METHODS every_category_explained FOR TESTING.
    METHODS exception_text_plain FOR TESTING.
    METHODS second_run_changes_nothing FOR TESTING.
    METHODS exception_text_with_details FOR TESTING.
    METHODS app_outside_menu_no_finding FOR TESTING.
    METHODS lost_value_of_sap_proposal FOR TESTING.
    METHODS lost_value_field_opens FOR TESTING.
    METHODS lost_interval FOR TESTING.
    METHODS open_org_level FOR TESTING.
    METHODS open_fields_keep_old_profile FOR TESTING.
    METHODS services_without_app_index FOR TESTING.
    METHODS services_of_empty_menu FOR TESTING.
    METHODS bcat_new_in_test_run FOR TESTING.
    METHODS app_index_without_bsp FOR TESTING.
    METHODS given_chip.
    METHODS inject.
    METHODS real_run_of IMPORTING i_category TYPE csequence i_object TYPE csequence DEFAULT ''
                                  i_name TYPE csequence DEFAULT '' i_failed TYPE abap_bool DEFAULT abap_false
                        RETURNING VALUE(r) TYPE string.
    METHODS given_error.
    METHODS given_assignment.
    METHODS given_bcat IMPORTING i_tile TYPE csequence DEFAULT '' i_title TYPE csequence DEFAULT 'Mine'.
    METHODS given_bcat_in_menu.
    METHODS given_service_in_menu IMPORTING i_parent TYPE i.
    METHODS given_bsp.
    METHODS assert_fields IMPORTING i_input TYPE csequence i_text TYPE csequence.
    METHODS assert_input_error IMPORTING i_text TYPE csequence.

    METHODS catalog_created FOR TESTING.
    METHODS catalog_in_local_package FOR TESTING.
    METHODS catalog_refused FOR TESTING.
    METHODS app_created_with_catalog FOR TESTING.
    METHODS app_catalog_refused FOR TESTING.
    METHODS app_refused FOR TESTING.
    METHODS app_not_there_afterwards FOR TESTING.
    METHODS app_index_problems FOR TESTING.
    METHODS app_deleted FOR TESTING.
    METHODS app_not_deleted FOR TESTING.
    METHODS catalog_deleted FOR TESTING.
    METHODS catalog_not_deleted FOR TESTING.
    METHODS su24_written FOR TESTING.
    METHODS su24_not_recorded_not_written FOR TESTING.
    METHODS su24_not_written FOR TESTING.
    METHODS su24_partly_written FOR TESTING.
    METHODS su24_refused FOR TESTING.
    METHODS su24_deleted FOR TESTING.
    METHODS su24_not_deleted FOR TESTING.
    METHODS su24_deletion_refused FOR TESTING.
    METHODS bcat_created FOR TESTING.
    METHODS bcat_refused FOR TESTING.
    METHODS bcat_not_readable FOR TESTING.
    METHODS bcat_not_to_be_created FOR TESTING.
    METHODS bcat_complete FOR TESTING.
    METHODS bcat_reference_of_gone_app FOR TESTING.
    METHODS bcat_titles FOR TESTING.
    METHODS bcat_uninstalled FOR TESTING.
    METHODS role_created FOR TESTING.
    METHODS role_created_for_job FOR TESTING.
    METHODS role_not_created FOR TESTING.
    METHODS role_menu_locked FOR TESTING.
    METHODS role_incomplete FOR TESTING.
    METHODS role_calculated_again FOR TESTING.
    METHODS role_errors_of_nodes FOR TESTING.
    METHODS role_with_business_catalog FOR TESTING.
    METHODS role_without_business_catalog FOR TESTING.
    METHODS role_with_open_field FOR TESTING.
    METHODS role_profile_not_generated FOR TESTING.
    METHODS role_recorded_without_switch FOR TESTING.
    METHODS role_not_recorded FOR TESTING.
    METHODS role_client_without_transports FOR TESTING.
    METHODS menu_recorded_without_switch FOR TESTING.
    METHODS role_deleted FOR TESTING.
    METHODS role_deleted_recorded FOR TESTING.
    METHODS role_kept_if_not_recorded FOR TESTING.
    METHODS role_not_deleted FOR TESTING.
    METHODS menu_cleaned FOR TESTING.
    METHODS menu_not_cleaned FOR TESTING.
    METHODS part_leaves_role FOR TESTING.
    METHODS part_service_stays FOR TESTING.
    METHODS services_new FOR TESTING.
    METHODS job_below_catalog_stays FOR TESTING.
    METHODS user_assigned FOR TESTING.
    METHODS user_assigned_no_profile FOR TESTING.
    METHODS user_not_compared FOR TESTING.
    METHODS user_not_assigned FOR TESTING.
    METHODS user_unassigned FOR TESTING.
    METHODS user_not_unassigned FOR TESTING.
    METHODS caches_all_users FOR TESTING.
    METHODS caches_no_authorization FOR TESTING.
    METHODS caches_not_cleared FOR TESTING.
    METHODS authorizations_developer FOR TESTING.
    METHODS authorizations_basis FOR TESTING.
    METHODS authorizations_user FOR TESTING.
    METHODS step_without_authorization FOR TESTING.
    METHODS screen_locks_step FOR TESTING.
    METHODS screen_has_texts FOR TESTING.
    METHODS input_required FOR TESTING.
    METHODS list_shown FOR TESTING.
    METHODS list_columns_shown FOR TESTING.
    METHODS list_shows_details FOR TESTING.
    METHODS list_status FOR TESTING.
    METHODS list_background FOR TESTING.
    METHODS list_headline FOR TESTING.
    METHODS list_names_fields FOR TESTING.
    METHODS assert_headline IMPORTING it_row TYPE lcl_deployer=>tt_row i_text TYPE csequence.
    METHODS list_opens_su24 FOR TESTING.
    METHODS one_finding_only FOR TESTING.
    METHODS install_and_uninstall FOR TESTING.
    METHODS basis_both_catalogs FOR TESTING.
    METHODS bcat_gone_at_uninstall FOR TESTING.
    METHODS bcat_leaves_other_role FOR TESTING.
    METHODS user_after_new_role FOR TESTING.
    METHODS app_without_package FOR TESTING.
    METHODS app_of_unknown_catalog FOR TESTING.
    METHODS su24_open_field FOR TESTING.
    METHODS su24_many_differences FOR TESTING.
    METHODS profile_holds_more FOR TESTING.
    METHODS profile_holds_org_level FOR TESTING.
ENDCLASS.


CLASS ltc_steps IMPLEMENTATION.
  METHOD class_setup.
    go_sql = cl_osql_test_environment=>create( VALUE #(
      ( 'AGR_DEFINE' ) ( 'AGR_TEXTS' ) ( 'AGR_1251' ) ( 'AGR_1252' ) ( 'AGR_1016' ) ( 'AGR_BUFFI' ) ( 'AGR_HIER' )
      ( 'AGR_TCODES' ) ( 'AGR_USERS' ) ( 'AGR_TIMEB' ) ( 'USR10' ) ( 'UST04' ) ( 'UST10S' ) ( 'UST12' ) ( 'USOBHASH' )
      ( 'USOBX_C' ) ( 'USOBT_C' ) ( 'USOBX' ) ( 'USOBT' ) ( 'TADIR' ) ( 'TDEVC' ) ( 'E070' ) ( 'E071' ) ( 'T000' )
      ( 'TTZCU' ) ( 'SUI_TM_MM_CAT' ) ( 'SUI_TM_MM_APP' ) ( '/UI2/PB_C_CHIP' ) ( '/UI2/PB_C_CHIPM' )
      ( '/UI2/PB_C_PAGE' ) ( '/UI2/PB_C_PAGEM' )
      ( 'USR02' ) ( 'O2APPL' ) ( '/UI5/APPIDX' ) ) ).
    ltd_sap=>check_doubles( ).
  ENDMETHOD.

  METHOD class_teardown.
    ltd_sap=>doubles_gone( ).
    go_sql->destroy( ).
  ENDMETHOD.

  METHOD setup.
    DATA lt_zone TYPE STANDARD TABLE OF ttzcu WITH EMPTY KEY.
    go_sql->clear_doubles( ).
    lt_zone = VALUE #( ( client = sy-mandt tzonesys = 'UTC' ) ).
    go_sql->insert_test_data( lt_zone ).
    CLEAR: p_json, p_item, p_part, p_uninst, p_cache, p_nocach, p_bcat, p_newbct, p_rltrk, p_rolds,
           p_sdev, p_sbas, p_susr, p_srvb, p_jobc, p_cat, p_semobj.
    p_role   = 'ZTEST_ROLE'.
    p_user   = 'ZTEST_USER'.
    p_facnac = 'ZTEST_NAC'.
    p_trkorr = 'TSTK900001'.
    p_newrol = abap_true.
    p_newcat = abap_true.
    p_nodisp = abap_true.
    p_test   = abap_true.
    mo_sap = NEW #( ).
    mo_cut = NEW #( ).
    inject( ).
  ENDMETHOD.

  METHOD inject.
    mo_cut->mi_auth      = mo_sap.
    mo_cut->mi_gui       = mo_sap.
    mo_cut->mi_su24      = mo_sap.
    mo_cut->mi_launchpad = mo_sap.
    mo_cut->mi_role      = mo_sap.
  ENDMETHOD.

  METHOD teardown.
    FREE MEMORY ID lcl_deployer=>c_memory_id.
  ENDMETHOD.

  METHOD input_catalog.
    mo_cut->ms_content-catalogs = VALUE #( ( id = c_tech ) ).
    mo_cut->ms_content-apps = VALUE #( ( catalog = c_tech semantic_object = `ZObject` action = `manage`
                                         ui5_app_id = `z.test` bsp = `ZTEST_BSP` ) ).
  ENDMETHOD.

  METHOD input_job.
    mo_cut->ms_content-su24 = VALUE #( ( object = `SAJC` name = c_job authorizations = VALUE #(
      ( object = `Z_OBJ` okflag = `Y` fields = VALUE #( ( field = `ACTVT` values = it_values ) ) ) ) ) ).
  ENDMETHOD.

  METHOD given_catalog.
    DATA lt_cat TYPE STANDARD TABLE OF sui_tm_mm_cat WITH EMPTY KEY.
    lt_cat = VALUE #( ( id = c_tech changed_at = '20260101120000' ) ).
    go_sql->insert_test_data( lt_cat ).
  ENDMETHOD.

  METHOD given_app.
    DATA lt_app TYPE STANDARD TABLE OF sui_tm_mm_app WITH EMPTY KEY.
    lt_app = VALUE #( ( app_id = 'APP1' cat_id = c_tech sem_obj = 'ZObject' sem_act = 'manage'
                        changed_at = '20260101120000' ) ).
    go_sql->insert_test_data( lt_app ).
  ENDMETHOD.

  METHOD given_role.
    DATA lt_define TYPE STANDARD TABLE OF agr_define WITH EMPTY KEY.
    DATA lt_texts  TYPE STANDARD TABLE OF agr_texts WITH EMPTY KEY.
    lt_define = VALUE #( ( mandt = sy-mandt agr_name = p_role ) ).
    lt_texts  = VALUE #( ( mandt = sy-mandt agr_name = p_role spras = 'E' line = '00001' text = i_mark ) ).
    go_sql->insert_test_data( lt_define ).
    go_sql->insert_test_data( lt_texts ).
  ENDMETHOD.

  METHOD given_catalog_in_menu.
    DATA lt_menu TYPE STANDARD TABLE OF agr_buffi WITH EMPTY KEY.
    lt_menu = VALUE #( ( mandt = sy-mandt agr_name = p_role object_id = 7
                         url = |X-SAP-UI2-CATALOGPAGE:{ c_tech }| ) ).
    go_sql->insert_test_data( lt_menu ).
  ENDMETHOD.

  METHOD given_menu_time.
    DATA lt_time TYPE STANDARD TABLE OF agr_timeb WITH EMPTY KEY.
    lt_time = VALUE #( ( mandt = sy-mandt agr_name = p_role change_dat = i_date change_tim = '120000' ) ).
    go_sql->insert_test_data( lt_time ).
  ENDMETHOD.

  METHOD given_job.
    DATA lt_hash  TYPE STANDARD TABLE OF usobhash WITH EMPTY KEY.
    DATA lt_tadir TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.
    lt_hash  = VALUE #( ( name = c_hash type = 'HT' pgmid = 'R3TR' object = 'SAJC' obj_name = c_job ) ).
    lt_tadir = VALUE #( ( pgmid = 'R3TR' object = 'SAJC' obj_name = c_job devclass = 'ZTEST' ) ).
    go_sql->insert_test_data( lt_hash ).
    go_sql->insert_test_data( lt_tadir ).
  ENDMETHOD.

  METHOD given_job_in_menu.
    DATA lt_menu TYPE STANDARD TABLE OF agr_buffi WITH EMPTY KEY.
    lt_menu = VALUE #( ( mandt = sy-mandt agr_name = p_role object_id = 5
                         url = |OT{ 'SERVICE' WIDTH = 20 }{ c_hash WIDTH = 30 }HT| ) ).
    go_sql->insert_test_data( lt_menu ).
  ENDMETHOD.

  METHOD given_proposal.
    DATA lt_x TYPE STANDARD TABLE OF usobx_c WITH EMPTY KEY.
    DATA lt_t TYPE STANDARD TABLE OF usobt_c WITH EMPTY KEY.
    lt_x = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' okflag = 'Y' ) ).
    lt_t = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' field = 'ACTVT' low = i_low ) ).
    go_sql->insert_test_data( lt_x ).
    go_sql->insert_test_data( lt_t ).
  ENDMETHOD.

  METHOD given_role_value.
    DATA lt_values TYPE STANDARD TABLE OF agr_1251 WITH EMPTY KEY.
    lt_values = VALUE #( ( mandt = sy-mandt agr_name = p_role counter = i_counter object = 'Z_OBJ' field = 'ACTVT'
                           low = i_low modified = 'S' ) ).
    go_sql->insert_test_data( lt_values ).
  ENDMETHOD.

  METHOD given_profile.
    DATA lt_1016  TYPE STANDARD TABLE OF agr_1016 WITH EMPTY KEY.
    DATA lt_usr10 TYPE STANDARD TABLE OF usr10 WITH EMPTY KEY.
    DATA lt_10s   TYPE STANDARD TABLE OF ust10s WITH EMPTY KEY.
    lt_1016  = VALUE #( ( mandt = sy-mandt agr_name = p_role counter = '001' profile = 'T-TEST01' ) ).
    lt_usr10 = VALUE #( ( mandt = sy-mandt profn = 'T-TEST01' aktps = 'A' modda = '20260102' ) ).
    lt_10s   = VALUE #( ( mandt = sy-mandt profn = 'T-TEST01' aktps = 'A' objct = 'Z_OBJ' auth = 'T-TEST0100' ) ).
    go_sql->insert_test_data( lt_1016 ).
    go_sql->insert_test_data( lt_usr10 ).
    go_sql->insert_test_data( lt_10s ).
  ENDMETHOD.

  METHOD given_active_value.
    DATA lt_12 TYPE STANDARD TABLE OF ust12 WITH EMPTY KEY.
    lt_12 = VALUE #( ( mandt = sy-mandt objct = 'Z_OBJ' auth = 'T-TEST0100' aktps = 'A' field = 'ACTVT' von = i_low ) ).
    go_sql->insert_test_data( lt_12 ).
  ENDMETHOD.

  METHOD given_role_request.
    DATA lt_request TYPE STANDARD TABLE OF e070 WITH EMPTY KEY.
    p_rltrk = 'TSTK900003'.
    lt_request = VALUE #( ( trkorr = p_rltrk trfunction = i_function trstatus = i_status ) ).
    go_sql->insert_test_data( lt_request ).
  ENDMETHOD.

  METHOD given_client.
    DATA lt_client TYPE STANDARD TABLE OF t000 WITH EMPTY KEY.
    lt_client = VALUE #( ( mandt = sy-mandt cccoractiv = i_recording ) ).
    go_sql->insert_test_data( lt_client ).
  ENDMETHOD.

  METHOD given_package.
    DATA lt_tdevc TYPE STANDARD TABLE OF tdevc WITH EMPTY KEY.
    lt_tdevc = VALUE #( ( devclass = 'ZTEST_NAC' korrflag = i_korrflag ) ).
    go_sql->insert_test_data( lt_tdevc ).
  ENDMETHOD.

  METHOD categories.
    LOOP AT mo_cut->mt_rows INTO DATA(ls_row).
      r = |{ r }{ ls_row-category } |.
    ENDLOOP.
    r = condense( r ).
  ENDMETHOD.

  METHOD test_run_of.
    DATA(ls_row) = VALUE lcl_deployer=>ty_row( category = i_category object = i_object obj_name = i_name ).
    mo_cut->execute( EXPORTING i_test = abap_true CHANGING cs_row = ls_row ).
    cl_abap_unit_assert=>assert_false( act = ls_row-failed msg = |{ i_category }: { ls_row-result }| ).
    r = ls_row-result.
  ENDMETHOD.

  METHOD exported.
    IMPORT rows = rt FROM MEMORY ID lcl_deployer=>c_memory_id.
    cl_abap_unit_assert=>assert_subrc( msg = 'no rows for the caller' ).
  ENDMETHOD.

  METHOD basis_without_content.
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `CONTENT_ERROR` ).
  ENDMETHOD.

  METHOD basis_without_role.
    CLEAR p_role.
    input_catalog( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `CONTENT_ERROR` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*role or a business catalog` ).
  ENDMETHOD.

  METHOD basis_job_without_role.
    " a business catalog does not help: there are no apps for it
    CLEAR p_role.
    p_bcat = 'ZTEST_BC'.
    input_job( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `CONTENT_ERROR` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*application job catalog` ).
  ENDMETHOD.

  METHOD role_new.
    input_catalog( ).
    given_catalog( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_rows[ 1 ]-info exp = `Role ZTEST_ROLE missing` ).
  ENDMETHOD.

  METHOD role_not_to_be_created.
    p_newrol = abap_false.
    input_catalog( ).
    given_catalog( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_MISSING` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD role_waits_for_catalog.
    input_catalog( ).
    given_role( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_WAITING` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD role_after_catalog_of_test_run.
    " step Developer of this test run would create the catalog
    input_catalog( ).
    given_role( ).
    mo_cut->mt_rows = VALUE #( ( category = 'LP_CATALOG' object = 'UIAC' obj_name = c_tech ) ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `LP_CATALOG ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 2 ]-info exp = `*created by step Developer first*` ).
  ENDMETHOD.

  METHOD role_waits_for_job.
    input_job( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_WAITING` ).
  ENDMETHOD.

  METHOD role_sap.
    p_role = 'SAP_TEST'.
    input_catalog( ).
    given_catalog( ).
    given_role( i_mark = 'SAP role' ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_FOREIGN` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = |*{ c_tech }| ).
  ENDMETHOD.

  METHOD role_complete.
    " a second run finds nothing
    input_catalog( ).
    given_catalog( ).
    given_app( ).
    given_role( ).
    given_catalog_in_menu( ).
    given_menu_time( ).
    given_profile( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD role_lacks_catalog.
    input_catalog( ).
    given_catalog( ).
    given_role( ).
    given_profile( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = |*lacks catalog(s) { c_tech }*| ).
  ENDMETHOD.

  METHOD role_lacks_job.
    input_job( ).
    given_job( ).
    given_role( ).
    given_profile( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info
                                         exp = `*job catalog(s) not in the menu: ZJOB_TEST*` ).
  ENDMETHOD.

  METHOD role_with_dead_job.
    " the job catalog of the menu is deleted (no TADIR entry), the input names a catalog only
    DATA lt_hash TYPE STANDARD TABLE OF usobhash WITH EMPTY KEY.
    lt_hash = VALUE #( ( name = c_hash type = 'HT' pgmid = 'R3TR' object = 'SAJC' obj_name = c_job ) ).
    go_sql->insert_test_data( lt_hash ).
    input_catalog( ).
    given_catalog( ).
    given_role( ).
    given_catalog_in_menu( ).
    given_job_in_menu( ).
    given_menu_time( ).
    given_profile( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info
                                         exp = `*deleted job catalog(s) still in the menu: ZJOB_TEST*` ).
  ENDMETHOD.

  METHOD role_older_than_app.
    input_catalog( ).
    given_catalog( ).
    given_role( ).
    given_catalog_in_menu( ).
    given_menu_time( '20251231' ).
    given_profile( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*calculated again*` ).
  ENDMETHOD.

  METHOD role_two_catalogs.
    " a local business catalog and the technical one: every app twice
    DATA lt_page TYPE STANDARD TABLE OF /ui2/pb_c_pagem WITH EMPTY KEY.
    p_bcat  = 'ZTEST_BC'.
    lt_page = VALUE #( ( mandt = sy-mandt id = 'X-SAP-UI2-CATALOGPAGE:ZTEST_BC' ) ).
    go_sql->insert_test_data( lt_page ).
    input_catalog( ).
    given_catalog( ).
    given_role( ).
    given_catalog_in_menu( ).
    given_profile( ).
    mo_cut->detect_role( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*every app shows twice*` ).
  ENDMETHOD.

  METHOD role_without_profile.
    input_job( ).
    given_job( ).
    given_role( ).
    given_job_in_menu( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*no generated profile*` ).
  ENDMETHOD.

  METHOD role_lacks_object.
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    given_proposal( '03' ).
    given_role( ).
    given_job_in_menu( ).
    given_profile( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*lacks SU24 authorization(s) Z_OBJ *` ).
  ENDMETHOD.

  METHOD role_lacks_value.
    input_job( VALUE #( ( `06` ) ) ).
    given_job( ).
    given_proposal( '06' ).
    given_role( ).
    given_role_value( '03' ).
    given_job_in_menu( ).
    given_profile( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*Z_OBJ-ACTVT=06*` ).
    " the merge is announced with what it takes away
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*drops*Z_OBJ-ACTVT=03*` ).
  ENDMETHOD.

  METHOD role_open_field.
    " no value in SU24: a hint, no merge in every run
    input_job( ).
    given_job( ).
    given_proposal( '' ).
    given_role( ).
    given_role_value( '' ).
    given_job_in_menu( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_OPEN` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*Z_OBJ-ACTVT*no profile generated yet*` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD role_open_field_has_value.
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    given_proposal( '' ).
    given_role( ).
    given_role_value( '' ).
    given_job_in_menu( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*Z_OBJ-ACTVT*SU24 values now*` ).
  ENDMETHOD.

  METHOD role_surplus.
    " 06 is gone from SU24: only a hint, a merge would take it away from the users
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    given_proposal( '03' ).
    given_role( ).
    given_role_value( i_low = '03' ).
    given_role_value( i_low = '06' i_counter = '000002' ).
    given_job_in_menu( ).
    given_profile( ).
    given_active_value( '03' ).
    given_active_value( '06' ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_SURPLUS` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*Z_OBJ-ACTVT=06*` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD role_stale.
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    given_proposal( '03' ).
    given_role( ).
    given_role_value( '03' ).
    given_job_in_menu( ).
    given_profile( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_STALE` ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows[ 1 ]-action ).
  ENDMETHOD.

  METHOD role_test_text.
    input_catalog( ).
    given_catalog( ).
    DATA(lv_text) = test_run_of( 'ROLE_UPDATE' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text exp = |*create if missing*{ c_tech } into the menu*| ).
    " catalog there: calculated again
    given_role( ).
    given_catalog_in_menu( ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( 'ROLE_UPDATE' )
                                         exp = |*{ c_tech } in the menu calculated again*| ).
  ENDMETHOD.

  METHOD role_test_text_jobs.
    input_job( VALUE #( ( `06` ) ) ).
    given_job( ).
    given_proposal( '06' ).
    given_role( ).
    given_role_value( '03' ).
    DATA(lv_text) = test_run_of( 'ROLE_UPDATE' ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text exp = `*job catalog(s) ZJOB_TEST into the menu*` ).
    cl_abap_unit_assert=>assert_char_cp( act = lv_text exp = `*dropped*Z_OBJ-ACTVT=03*` ).
  ENDMETHOD.

  METHOD job_deletes.
    " the reader has to know that the job catalog allows delete
    input_job( VALUE #( ( `06` ) ) ).
    given_job( ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->delete_jobs( ) exp = `*ZJOB_TEST*Z_OBJ*` ).
    input_job( VALUE #( ( `03` ) ) ).
    cl_abap_unit_assert=>assert_initial( mo_cut->delete_jobs( ) ).
  ENDMETHOD.

  METHOD recording_without_request.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->role_rec( abap_true ) exp = `, not recorded (no request)` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->role_rec( abap_false ) exp = `, not recorded (no request)` ).
  ENDMETHOD.

  METHOD recording_not_in_this_client.
    p_rltrk = 'TSTK900003'.
    given_client( '2' ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->role_rec( abap_true ) exp = `, not recorded (client*` ).
  ENDMETHOD.

  METHOD recording_in_request.
    DATA lt_e070 TYPE STANDARD TABLE OF e070 WITH EMPTY KEY.
    DATA lt_e071 TYPE STANDARD TABLE OF e071 WITH EMPTY KEY.
    p_rltrk = 'TSTK900003'.
    given_client( '1' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->role_rec( abap_true ) exp = `, record in TSTK900003` ).
    " the entry stands in the task
    lt_e070 = VALUE #( ( trkorr = 'TSTK900004' strkorr = 'TSTK900003' ) ).
    lt_e071 = VALUE #( ( trkorr = 'TSTK900004' as4pos = 1 pgmid = 'R3TR' object = 'ACGR' obj_name = p_role ) ).
    go_sql->insert_test_data( lt_e070 ).
    go_sql->insert_test_data( lt_e071 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->role_rec( abap_false ) exp = `, recorded in TSTK900003` ).
  ENDMETHOD.

  METHOD recording_missed.
    " PFCG reports nothing when it records nothing: the request is read
    p_rltrk = 'TSTK900003'.
    given_client( '1' ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->role_rec( abap_false )
                                         exp = `, not recorded: TSTK900003 holds no entry*` ).
  ENDMETHOD.

  METHOD recording_in_other_request.
    " a client that records roles by itself keeps the role in the request that holds it: recorded, no error
    given_role_request( ).
    given_client( '1' ).
    mo_sap->mv_other = 'TSTK900009'.
    cl_abap_unit_assert=>assert_initial( mo_cut->record_role( ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->role_rec( abap_false )
                                         exp = `, recorded in TSTK900009*not in TSTK900003` ).
    " with an error it is one: P_RLTRK was asked for
    given_error( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->record_role( ) exp = `not recorded in TSTK900003 / Locked` ).
  ENDMETHOD.

  METHOD recording_by_task.
    " P_RLTRK is a task, the entry stands in another task of the same request
    DATA lt_e070 TYPE STANDARD TABLE OF e070 WITH EMPTY KEY.
    DATA lt_e071 TYPE STANDARD TABLE OF e071 WITH EMPTY KEY.
    p_rltrk = 'TSTK900004'.
    given_client( '1' ).
    lt_e070 = VALUE #( trfunction = 'Q' trstatus = 'D' strkorr = 'TSTK900003' ( trkorr = 'TSTK900004' ) ( trkorr = 'TSTK900005' ) ).
    lt_e071 = VALUE #( ( trkorr = 'TSTK900005' as4pos = 1 pgmid = 'R3TR' object = 'ACGR' obj_name = p_role ) ).
    go_sql->insert_test_data( lt_e070 ).
    go_sql->insert_test_data( lt_e071 ).
    cl_abap_unit_assert=>assert_initial( mo_cut->role_request_error( ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->role_rec( abap_false ) exp = `, recorded in TSTK900004` ).
  ENDMETHOD.

  METHOD recording_wrong_request.
    " a workbench request: nothing is changed, and the test run says so already
    given_role_request( i_function = 'K' ).
    given_client( '1' ).
    given_role( ).
    DATA(lv_exp) = `ERROR: role ZTEST_ROLE not * TSTK900003 is no open customizing request`.
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_role( abap_true ) exp = lv_exp ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'ROLE_UPDATE' i_failed = abap_true ) exp = lv_exp ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_MENU' i_failed = abap_true ) exp = lv_exp ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_ROLE' i_failed = abap_true ) exp = lv_exp ).
    cl_abap_unit_assert=>assert_initial( mo_sap->mt_calls ).
  ENDMETHOD.

  METHOD uninstall_finds_all.
    input_catalog( ).
    input_job( VALUE #( ( `03` ) ) ).
    given_catalog( ).
    given_app( ).
    given_job( ).
    given_proposal( '03' ).
    mo_cut->detect_uninstall( ).
    " the catalog last: it holds the app
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_APP UNINST_SU24 UNINST_CAT` ).
  ENDMETHOD.

  METHOD uninstall_nothing_there.
    input_catalog( ).
    input_job( ).
    mo_cut->detect_uninstall( ).
    mo_cut->detect_uninstall_basis( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD uninstall_other_origin.
    " a role this report did not create stays, only the catalog leaves its menu
    input_catalog( ).
    given_role( i_mark = 'Sales clerk' ).
    given_catalog_in_menu( ).
    mo_cut->detect_uninstall_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_MENU` ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( 'UNINST_MENU' ) exp = `*1 catalog node(s)*the role stays*` ).
  ENDMETHOD.

  METHOD test_run_launchpad.
    input_catalog( ).
    input_job( VALUE #( ( `03` ) ) ).
    given_package( 'X' ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( i_category = 'LP_CATALOG' i_object = 'UIAC' i_name = c_tech )
                                         exp = |Create UIAC { c_tech }*record in TSTK900001| ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( i_category = 'LP_APP' i_object = 'UIAD'
                                                            i_name = 'ZObject-manage' )
                                         exp = `Create UIAD z.test*ztest_bsp*record in TSTK900001` ).
    given_job( ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( i_category = 'SU24_MISSING' i_object = 'SAJC' i_name = c_job )
                                         exp = `Add Z_OBJ*record in TSTK900001` ).
    given_catalog( ).
    given_app( ).
    given_proposal( '03' ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( i_category = 'UNINST_APP' i_object = 'UIAD'
                                                            i_name = 'ZObject-manage' ) exp = `Delete UIAD APP1*` ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( i_category = 'UNINST_CAT' i_object = 'UIAC' i_name = c_tech )
                                         exp = |Delete UIAC { c_tech }*| ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( i_category = 'UNINST_SU24' i_object = 'SAJC' i_name = c_job )
                                         exp = `Delete SU24 values*` ).
  ENDMETHOD.

  METHOD test_run_role_and_user.
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( 'USER_ASSIGN' ) exp = `Add role ZTEST_ROLE to user ZTEST_USER*` ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( 'UNINST_USER' )
                                         exp = `Remove role ZTEST_ROLE from user ZTEST_USER*` ).
    cl_abap_unit_assert=>assert_char_cp( act = test_run_of( 'UNINST_ROLE' ) exp = `Delete role ZTEST_ROLE*` ).
  ENDMETHOD.

  METHOD local_package_no_request.
    " an entry of a local object would block the release of the request
    given_package( '' ).
    cl_abap_unit_assert=>assert_initial( mo_cut->request( i_object = 'UIAC' i_name = c_tech i_default = p_facnac ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->rec( i_object = 'UIAC' i_name = c_tech i_default = p_facnac )
                                         exp = `not recorded (package ZTEST_NAC*` ).
  ENDMETHOD.

  METHOD recording_package_request.
    given_package( 'X' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->request( i_object = 'UIAC' i_name = c_tech i_default = p_facnac )
                                        exp = p_trkorr ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->rec( i_object = 'UIAC' i_name = c_tech i_default = p_facnac )
                                        exp = `recorded in TSTK900001` ).
  ENDMETHOD.

  METHOD cache_only_after_change.
    mo_cut->mt_rows = VALUE #( ( category = 'SU24_MISSING' result = `Added` ) ( category = 'LP_APP' ) ).
    mo_cut->clear_lp_cache( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `SU24_MISSING LP_APP` ).
  ENDMETHOD.

  METHOD cache_preview.
    mo_cut->mt_rows = VALUE #( ( category = 'LP_APP' result = `Created` ) ).
    mo_cut->clear_lp_cache( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `LP_APP LP_CACHE` ).
    cl_abap_unit_assert=>assert_false( mo_cut->mt_rows[ 2 ]-failed ).
  ENDMETHOD.

  METHOD run_broken_json.
    " a caller must be able to tell a cut off input from a run with nothing to do
    p_json = `{"apps":[`.
    p_sdev = abap_true.
    p_sbas = abap_true.
    mo_cut->run( ).
    DATA(lt_rows) = exported( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-category exp = 'CONTENT_ERROR' ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-object exp = 'PROG' ).
  ENDMETHOD.

  METHOD run_cache_only.
    p_cache = abap_true.
    mo_cut->run( ).
    DATA(lt_rows) = exported( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-category exp = 'LP_CACHE' ).
  ENDMETHOD.

  METHOD step_not_selected.
    mo_cut->step( i_step = lcl_deployer=>c_usr i_selected = abap_false ).
    cl_abap_unit_assert=>assert_initial( mo_cut->mt_rows ).
  ENDMETHOD.

  METHOD step_named_in_row.
    " no role entered, so no authorization of the tester matters
    CLEAR p_role.
    mo_cut->step( i_step = lcl_deployer=>c_usr i_selected = abap_true ).
    mo_cut->step( i_step = lcl_deployer=>c_bas i_selected = abap_true ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `CONTENT_ERROR CONTENT_ERROR` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_rows[ 1 ]-step exp = 'USR' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_rows[ 2 ]-step exp = 'BAS' ).
  ENDMETHOD.

  METHOD every_category_explained.
    LOOP AT VALUE string_table(
      ( `LP_CATALOG` ) ( `CAT_MISSING` ) ( `LP_APP` ) ( `LP_APP_WAITING` ) ( `LP_BROKEN_REF` ) ( `SU24_WAITING` ) ( `SU24_MISSING` )
      ( `SU24_UPDATE` ) ( `SU24_DIFFERS` ) ( `ROLE_UPDATE` ) ( `ROLE_OPEN` ) ( `ROLE_SURPLUS` ) ( `ROLE_STALE` )
      ( `ROLE_MISSING` ) ( `ROLE_WAITING` ) ( `ROLE_FOREIGN` ) ( `BCAT_UPDATE` ) ( `BCAT_MISSING` ) ( `BCAT_FOREIGN` )
      ( `USER_ASSIGN` ) ( `USER_WAITING` ) ( `UNINST_USER` ) ( `UNINST_ROLE` ) ( `UNINST_MENU` ) ( `UNINST_BCAT` )
      ( `UNINST_APP` ) ( `UNINST_SU24` ) ( `UNINST_CAT` ) ( `NO_AUTH` ) ( `LP_CACHE` ) ( `CONTENT_ERROR` ) )
      INTO DATA(lv_category).
      cl_abap_unit_assert=>assert_not_initial( act = lcl_deployer=>explain( lv_category ) msg = lv_category ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_initial( lcl_deployer=>explain( `NO_SUCH` ) ).
  ENDMETHOD.

  METHOD given_chip.
    DATA lt_chip TYPE STANDARD TABLE OF /ui2/pb_c_chip WITH EMPTY KEY.
    lt_chip = VALUE #( ( id = |X-SAP-UI2-PAGE:X-SAP-UI2-CATALOGPAGE:{ c_tech }:TILE1|
                         parentid = |X-SAP-UI2-CATALOGPAGE:{ c_tech }| ) ).
    go_sql->insert_test_data( lt_chip ).
  ENDMETHOD.

  METHOD exception_text_with_details.
    " the launchpad API puts the messages of the transport system into this attribute
    DATA(lx_error) = NEW lcx_with_details( ).
    lx_error->mt_additional_messages = VALUE #( ( plaintext = `Request locked` ) ( plaintext = `` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->exception_text( lx_error ) exp = `* / Request locked` ).
  ENDMETHOD.

  METHOD app_outside_menu_no_finding.
    " the merge never adds the values of an application that is not in the menu: no endless finding
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    given_proposal( '03' ).
    given_role( ).
    cl_abap_unit_assert=>assert_initial( mo_cut->role_lacks( ) ).
    given_job_in_menu( ).
    cl_abap_unit_assert=>assert_not_initial( mo_cut->role_lacks( ) ).
  ENDMETHOD.

  METHOD lost_value_of_sap_proposal.
    " no SU24 values of the customer: SAP's own (SU22) count
    DATA lt_x TYPE STANDARD TABLE OF usobx WITH EMPTY KEY.
    DATA lt_t TYPE STANDARD TABLE OF usobt WITH EMPTY KEY.
    lt_x = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' okflag = 'Y' ) ).
    lt_t = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' field = 'ACTVT' low = '03' ) ).
    go_sql->insert_test_data( lt_x ).
    go_sql->insert_test_data( lt_t ).
    given_job_in_menu( ).
    given_role_value( '03' ).
    given_role_value( i_low = '06' i_counter = '000002' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lost_values( ) exp = VALUE string_table( ( `Z_OBJ-ACTVT=06` ) ) ).
  ENDMETHOD.

  METHOD lost_value_field_opens.
    given_proposal( '' ).
    given_job_in_menu( ).
    given_role_value( '06' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lost_values( )
                                        exp = VALUE string_table( ( `Z_OBJ-ACTVT=06 (the field becomes open)` ) ) ).
  ENDMETHOD.

  METHOD lost_interval.
    DATA lt_values TYPE STANDARD TABLE OF agr_1251 WITH EMPTY KEY.
    lt_values = VALUE #( ( mandt = sy-mandt agr_name = p_role counter = '000001' object = 'Z_OBJ' field = 'ACTVT'
                           low = '01' high = '03' modified = 'S' ) ).
    go_sql->insert_test_data( lt_values ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->lost_values( )
                                        exp = VALUE string_table( ( `Z_OBJ-ACTVT=01..03` ) ) ).
  ENDMETHOD.

  METHOD open_org_level.
    DATA lt_org TYPE STANDARD TABLE OF agr_1252 WITH EMPTY KEY.
    lt_org = VALUE #( ( mandt = sy-mandt agr_name = p_role counter = '000001' varbl = '$BUKRS' ) ).
    go_sql->insert_test_data( lt_org ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->open_fields( )
                                        exp = VALUE string_table( ( `org level $BUKRS` ) ) ).
  ENDMETHOD.

  METHOD open_fields_keep_old_profile.
    given_profile( ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->profile_state( )
                                         exp = `profile T-TEST01 of 2026-01-02 stays active unchanged*` ).
  ENDMETHOD.

  METHOD services_without_app_index.
    " the BSP application is deployed, its UI5 application index not calculated yet
    DATA lt_bsp TYPE STANDARD TABLE OF o2appl WITH EMPTY KEY.
    lt_bsp = VALUE #( ( applname = 'ZTEST_BSP' version = 'A' ) ).
    go_sql->insert_test_data( lt_bsp ).
    input_catalog( ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->menu_differs( ) exp = `*index of ZTEST_BSP missing*` ).
  ENDMETHOD.

  METHOD services_of_empty_menu.
    input_catalog( ).
    cl_abap_unit_assert=>assert_initial( mo_cut->menu_differs( ) ).
  ENDMETHOD.

  METHOD bcat_new_in_test_run.
    p_bcat   = 'ZTEST_BC'.
    p_newbct = abap_true.
    given_chip( ).
    input_catalog( ).
    mo_cut->detect_bcat( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `BCAT_UPDATE` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*ZTEST_BC (new): 1 reference(s) to add*` ).
  ENDMETHOD.

  METHOD app_index_without_bsp.
    cl_abap_unit_assert=>assert_initial( mo_cut->app_index( `ZTEST_BSP` ) ).
  ENDMETHOD.

  METHOD real_run_of.
    DATA(ls_row) = VALUE lcl_deployer=>ty_row( category = i_category object = i_object obj_name = i_name ).
    mo_cut->execute( EXPORTING i_test = abap_false CHANGING cs_row = ls_row ).
    cl_abap_unit_assert=>assert_equals( act = ls_row-failed exp = i_failed msg = |{ i_category }: { ls_row-result }| ).
    r = ls_row-result.
  ENDMETHOD.

  METHOD given_error.
    mo_sap->mt_return = VALUE #( ( type = 'E' message = 'Locked' ) ).
  ENDMETHOD.

  METHOD given_assignment.
    DATA lt_users TYPE STANDARD TABLE OF agr_users WITH EMPTY KEY.
    lt_users = VALUE #( ( mandt = sy-mandt agr_name = p_role uname = p_user from_dat = '20260101' to_dat = '99991231' ) ).
    go_sql->insert_test_data( lt_users ).
  ENDMETHOD.

  METHOD given_bcat.
    DATA lt_page TYPE STANDARD TABLE OF /ui2/pb_c_pagem WITH EMPTY KEY.
    p_bcat  = 'ZTEST_BC'.
    lt_page = VALUE #( ( mandt = sy-mandt id = 'X-SAP-UI2-CATALOGPAGE:ZTEST_BC' ) ).
    go_sql->insert_test_data( lt_page ).
    mo_sap->mt_title = VALUE #( ( langu = 'E' title = i_title ) ).
    IF i_tile IS NOT INITIAL.
      mo_sap->mt_chip = VALUE #( ( id = 'REF1' ref_chip_id = |X-SAP-UI2-PAGE:X-SAP-UI2-CATALOGPAGE:{ c_tech }:{ i_tile }| ) ).
    ENDIF.
  ENDMETHOD.

  METHOD given_bcat_in_menu.
    DATA lt_menu TYPE STANDARD TABLE OF agr_buffi WITH EMPTY KEY.
    lt_menu = VALUE #( ( mandt = sy-mandt agr_name = p_role object_id = 8 url = 'X-SAP-UI2-CATALOGPAGE:ZTEST_BC' ) ).
    go_sql->insert_test_data( lt_menu ).
  ENDMETHOD.

  METHOD given_service_in_menu.
    DATA lt_menu TYPE STANDARD TABLE OF agr_buffi WITH EMPTY KEY.
    DATA lt_hier TYPE STANDARD TABLE OF agr_hier WITH EMPTY KEY.
    lt_menu = VALUE #( ( mandt = sy-mandt agr_name = p_role object_id = 9
                         url = |OT{ 'SERVICE' WIDTH = 20 }{ c_hash WIDTH = 30 }HT| ) ).
    lt_hier = VALUE #( ( mandt = sy-mandt agr_name = p_role object_id = i_parent report = 'CAT_PROVIDER' )
                       ( mandt = sy-mandt agr_name = p_role object_id = 9 parent_id = i_parent report = 'SERVICE' ) ).
    go_sql->insert_test_data( lt_menu ).
    go_sql->insert_test_data( lt_hier ).
  ENDMETHOD.

  METHOD given_bsp.
    DATA lt_bsp TYPE STANDARD TABLE OF o2appl WITH EMPTY KEY.
    lt_bsp = VALUE #( ( applname = 'ZTEST_BSP' version = 'A' ) ).
    go_sql->insert_test_data( lt_bsp ).
  ENDMETHOD.

  METHOD catalog_created.
    input_catalog( ).
    given_package( 'X' ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'LP_CATALOG' i_name = c_tech )
                                        exp = `Created in ZTEST_NAC, recorded in TSTK900001` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `create_catalog ZTEST_TC ZTEST_NAC TSTK900001` ) ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'LP_CATALOG' i_name = c_tech )
                                        exp = `Exists (created together with an app)` ).
  ENDMETHOD.

  METHOD catalog_in_local_package.
    " an entry in the request would block its release
    input_catalog( ).
    given_package( '' ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'LP_CATALOG' i_name = c_tech )
                                         exp = `*not recorded (package ZTEST_NAC records no changes)` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `create_catalog ZTEST_TC ZTEST_NAC` ) ).
  ENDMETHOD.

  METHOD catalog_refused.
    input_catalog( ).
    mo_sap->mv_raises = `create_catalog`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'LP_CATALOG' i_name = c_tech i_failed = abap_true )
                                         exp = `ERROR: *` ).
  ENDMETHOD.

  METHOD app_created_with_catalog.
    input_catalog( ).
    given_bsp( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'LP_APP' i_name = 'ZObject-manage' )
                                         exp = `Created UIAD * in ZTEST_NAC, recorded in TSTK900001; UI5 app index recalculated` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `create_catalog *` ) ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `create_app /sap/bc/ui5_ui5/sap/ztest_bsp ZTEST_NAC TSTK900001` ) ).
  ENDMETHOD.

  METHOD app_catalog_refused.
    input_catalog( ).
    mo_sap->mv_raises = `create_catalog`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'LP_APP' i_name = 'ZObject-manage' i_failed = abap_true )
                                         exp = `ERROR: catalog ZTEST_TC: ERROR*` ).
    cl_abap_unit_assert=>assert_false( mo_sap->called( `create_app*` ) ).
  ENDMETHOD.

  METHOD app_refused.
    input_catalog( ).
    given_catalog( ).
    mo_sap->mv_raises = `create_app`.
    real_run_of( i_category = 'LP_APP' i_name = 'ZObject-manage' i_failed = abap_true ).
  ENDMETHOD.

  METHOD app_not_there_afterwards.
    input_catalog( ).
    given_catalog( ).
    mo_sap->mt_idle = VALUE #( ( `create_app` ) ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'LP_APP' i_name = 'ZObject-manage' i_failed = abap_true )
                                        exp = `ERROR: written, but not found afterwards` ).
  ENDMETHOD.

  METHOD app_index_problems.
    given_bsp( ).
    mo_sap->mt_idle = VALUE #( ( `app_index` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->app_index( `ztest_bsp` ) exp = `; ERROR: * of ZTEST_BSP not recalculated*` ).
    CLEAR mo_sap->mt_idle.
    mo_sap->mv_reason = `index`.
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->app_index( `ztest_bsp` ) exp = `; ERROR: *recalculated with errors*` ).
    mo_sap->mv_raises = `app_index`.
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->app_index( `ztest_bsp` ) exp = `; ERROR app index: *` ).
    cl_abap_unit_assert=>assert_true( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD app_deleted.
    input_catalog( ).
    given_app( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_APP' i_name = 'ZObject-manage' )
                                         exp = `Deleted UIAD APP1, *` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `delete_app APP1 TSTK900001` ) ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'UNINST_APP' i_name = 'ZObject-manage' )
                                        exp = `Gone already` ).
  ENDMETHOD.

  METHOD app_not_deleted.
    input_catalog( ).
    given_app( ).
    mo_sap->mv_raises = `delete_app`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_APP' i_name = 'ZObject-manage' i_failed = abap_true )
                                         exp = `ERROR: app APP1: *` ).
  ENDMETHOD.

  METHOD catalog_deleted.
    given_catalog( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_CAT' i_name = c_tech ) exp = `Deleted, *` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `delete_catalog ZTEST_TC TSTK900001` ) ).
  ENDMETHOD.

  METHOD catalog_not_deleted.
    given_catalog( ).
    mo_sap->mv_raises = `delete_catalog`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_CAT' i_name = c_tech i_failed = abap_true )
                                         exp = `ERROR: catalog ZTEST_TC: *` ).
  ENDMETHOD.

  METHOD su24_written.
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'SU24_MISSING' i_object = 'SAJC' i_name = c_job )
                                         exp = `Added: *Z_OBJ*, recorded in TSTK900001` ).
    " first the request, then the values
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls exp = VALUE string_table( ( `record_su24` ) ( `write_su24` ) ) ).
  ENDMETHOD.

  METHOD su24_not_recorded_not_written.
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    mo_sap->mt_idle = VALUE #( ( `record_su24` ) ).
    mo_sap->mt_messages = VALUE #( ( severity = 'E' text = 'Request is released' ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'SU24_MISSING' i_object = 'SAJC' i_name = c_job
                                                            i_failed = abap_true )
                                         exp = `ERROR: SU24 not changed - *Request is released. Enter an open*` ).
    cl_abap_unit_assert=>assert_false( mo_sap->called( `write_su24` ) ).
  ENDMETHOD.

  METHOD su24_not_written.
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    given_error( ).
    mo_sap->mv_rc = 4.
    mo_sap->mt_idle = VALUE #( ( `write_su24` ) ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'SU24_MISSING' i_object = 'SAJC' i_name = c_job
                                                           i_failed = abap_true )
                                        exp = `ERROR: SU24 API returned 4: Locked` ).
  ENDMETHOD.

  METHOD su24_partly_written.
    " the application has values, SAP did not take the new one
    input_job( VALUE #( ( `03` ) ( `06` ) ) ).
    given_job( ).
    given_proposal( '03' ).
    mo_sap->mt_idle = VALUE #( ( `write_su24` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'SU24_UPDATE' i_object = 'SAJC' i_name = c_job
                                                            i_failed = abap_true )
                                         exp = `ERROR: SU24 still lacks: *` ).
  ENDMETHOD.

  METHOD su24_refused.
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    mo_sap->mv_raises = `write_su24`.
    real_run_of( i_category = 'SU24_MISSING' i_object = 'SAJC' i_name = c_job i_failed = abap_true ).
  ENDMETHOD.

  METHOD su24_deleted.
    given_job( ).
    given_proposal( '03' ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'UNINST_SU24' i_object = 'SAJC' i_name = c_job )
                                        exp = `Deleted, recorded in TSTK900001` ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'UNINST_SU24' i_object = 'SAJC' i_name = c_job )
                                        exp = `Gone already` ).
  ENDMETHOD.

  METHOD su24_not_deleted.
    given_job( ).
    given_proposal( '03' ).
    mo_sap->mt_idle = VALUE #( ( `record_su24` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_SU24' i_object = 'SAJC' i_name = c_job
                                                            i_failed = abap_true )
                                         exp = `ERROR: SU24 values not deleted - *` ).
    cl_abap_unit_assert=>assert_false( mo_sap->called( `delete_su24` ) ).
    CLEAR mo_sap->mt_idle.
    given_error( ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'UNINST_SU24' i_object = 'SAJC' i_name = c_job
                                                           i_failed = abap_true )
                                        exp = `ERROR: Locked` ).
  ENDMETHOD.

  METHOD su24_deletion_refused.
    given_job( ).
    given_proposal( '03' ).
    mo_sap->mv_raises = `delete_su24`.
    real_run_of( i_category = 'UNINST_SU24' i_object = 'SAJC' i_name = c_job i_failed = abap_true ).
  ENDMETHOD.

  METHOD bcat_created.
    p_bcat   = 'ZTEST_BC'.
    p_newbct = abap_true.
    given_chip( ).
    input_catalog( ).
    mo_cut->ms_content-catalogs[ 1 ]-titles = VALUE #( ( langu = `E` title = `Test apps` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'BCAT_UPDATE' )
                                         exp = `Business catalog ZTEST_BC created: 1 reference(s) added, 0 removed*LOCAL*` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_title[ langu = 'E' ]-title exp = `Test apps` ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_sap->mt_chip[
      ref_chip_id = |X-SAP-UI2-PAGE:X-SAP-UI2-CATALOGPAGE:{ c_tech }:TILE1| ] ) ) ).
    " a second run finds nothing
    cl_abap_unit_assert=>assert_initial( real_run_of( 'BCAT_UPDATE' ) ).
  ENDMETHOD.

  METHOD bcat_refused.
    given_bcat( ).
    given_chip( ).
    input_catalog( ).
    mo_sap->mv_raises = `write_bcat`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'BCAT_UPDATE' i_failed = abap_true )
                                         exp = `ERROR business catalog ZTEST_BC: *` ).
  ENDMETHOD.

  METHOD bcat_not_readable.
    given_bcat( ).
    input_catalog( ).
    mo_sap->mv_raises = `open_bcat`.
    mo_cut->detect_bcat( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `CONTENT_ERROR` ).
  ENDMETHOD.

  METHOD bcat_not_to_be_created.
    p_bcat = 'ZTEST_BC'.
    input_catalog( ).
    mo_cut->detect_bcat( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `BCAT_MISSING` ).
  ENDMETHOD.

  METHOD bcat_complete.
    given_bcat( i_tile = 'TILE1' ).
    given_chip( ).
    input_catalog( ).
    mo_cut->detect_bcat( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD bcat_reference_of_gone_app.
    " the reference of another catalog stays
    given_bcat( i_tile = 'TILE9' ).
    INSERT VALUE #( id = 'REF2' ref_chip_id = 'X-SAP-UI2-PAGE:X-SAP-UI2-CATALOGPAGE:ZOTHER:TILE1' ) INTO TABLE mo_sap->mt_chip.
    input_catalog( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'BCAT_UPDATE' ) exp = `*: 0 reference(s) added, 1 removed*` ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_sap->mt_chip ) exp = 1 ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( mo_sap->mt_chip[ id = 'REF2' ] ) ) ).
  ENDMETHOD.

  METHOD bcat_titles.
    " the ID set by an earlier version and a copy of the English title are replaced, a language is added
    given_bcat( i_title = 'ZTEST_BC' ).
    INSERT VALUE #( langu = 'D' title = 'Test apps' ) INTO TABLE mo_sap->mt_title.
    INSERT VALUE #( langu = 'I' title = 'Mio' ) INTO TABLE mo_sap->mt_title.
    input_catalog( ).
    mo_cut->ms_content-catalogs[ 1 ]-titles = VALUE #( ( langu = `E` title = `Test apps` ) ( langu = `D` title = `Testapps` )
                                                       ( langu = `F` title = `Essai` ) ( langu = `I` title = `Prova` ) ).
    real_run_of( 'BCAT_UPDATE' ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_title[ langu = 'E' ]-title exp = `Test apps` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_title[ langu = 'D' ]-title exp = `Testapps` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_title[ langu = 'F' ]-title exp = `Essai` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_title[ langu = 'I' ]-title exp = `Mio` ).
  ENDMETHOD.

  METHOD bcat_uninstalled.
    given_bcat( i_tile = 'TILE1' ).
    given_chip( ).
    input_catalog( ).
    CLEAR mo_cut->ms_content-apps.
    mo_cut->detect_uninstall_bcat( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_BCAT` ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'UNINST_BCAT' ) exp = `*, 1 removed*` ).
    cl_abap_unit_assert=>assert_initial( mo_sap->mt_chip ).
  ENDMETHOD.

  METHOD role_created.
    input_catalog( ).
    given_catalog( ).
    given_bsp( ).
    mo_cut->ms_content-catalogs[ 1 ]-titles = VALUE #( ( langu = `E` title = `Test apps` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'ROLE_UPDATE' )
      exp = `Role ZTEST_ROLE: catalog(s) ZTEST_TC in the menu, 0 authorization value(s), profile T-TEST01 generated, not recorded*` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls exp = VALUE string_table(
      ( `create_role Launchpad apps: ZTEST_TC` ) ( `app_index ZTEST_BSP` ) ( `open_menu` ) ( `add_catalog ZTEST_TC 'Test apps'` )
      ( `save_menu` ) ( `generate` ) ) ).
  ENDMETHOD.

  METHOD role_created_for_job.
    given_role_request( ).
    p_rolds = 'My role'.
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    given_client( '1' ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'ROLE_UPDATE' )
      exp = `Role ZTEST_ROLE: job catalog(s) ZJOB_TEST in the menu*, recorded in TSTK900003*` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `create_role My role` ) ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `add_job ZJOB_TEST` ) ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `record_menu TSTK900003` ) ).
  ENDMETHOD.

  METHOD role_not_created.
    input_catalog( ).
    given_catalog( ).
    given_error( ).
    mo_sap->mv_rc = 1.
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'ROLE_UPDATE' i_failed = abap_true )
                                        exp = `ERROR: role not created (1) / Locked` ).
    p_newrol = abap_false.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'ROLE_UPDATE' i_failed = abap_true )
                                         exp = `*"create if missing" is off*` ).
  ENDMETHOD.

  METHOD role_menu_locked.
    input_catalog( ).
    given_catalog( ).
    given_role( ).
    given_error( ).
    mo_sap->mt_idle = VALUE #( ( `open_menu` ) ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'ROLE_UPDATE' i_failed = abap_true )
                                        exp = `ERROR: role menu not changeable / Locked` ).
  ENDMETHOD.

  METHOD role_incomplete.
    " SAP took neither the catalog nor the recording
    given_role_request( ).
    input_catalog( ).
    given_catalog( ).
    given_bsp( ).
    given_role( ).
    given_error( ).
    mo_sap->mt_idle   = VALUE #( ( `add_catalog` ) ( `app_index` ) ( `record_role` ) ).
    mo_sap->mv_raises = `record_menu`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'ROLE_UPDATE' i_failed = abap_true )
      exp = `ERROR: role ZTEST_ROLE incomplete (catalogs missing: ZTEST_TC;*/ Locked*ERROR: UI5 app index*` &&
            `; role not recorded in TSTK900003 / Locked` ).
  ENDMETHOD.

  METHOD role_calculated_again.
    " the catalog is in the menu already; the node of a deleted job goes, a dropped value is named
    DATA lt_hash TYPE STANDARD TABLE OF usobhash WITH EMPTY KEY.
    lt_hash = VALUE #( ( name = c_hash type = 'HT' pgmid = 'R3TR' object = 'SAJC' obj_name = c_job ) ).
    go_sql->insert_test_data( lt_hash ).
    input_catalog( ).
    given_catalog( ).
    given_role( ).
    given_catalog_in_menu( ).
    given_job_in_menu( ).
    given_role_value( '06' ).
    given_role_value( i_low = '03' i_counter = '000002' ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'ROLE_UPDATE' )
      exp = `*deleted job catalog(s) ZJOB_TEST removed*dropped (SU24 no longer proposes them): Z_OBJ-ACTVT=06` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `delete_node 5` ) ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `calculate_node 7` ) ).
    cl_abap_unit_assert=>assert_false( mo_sap->called( `add_catalog*` ) ).
  ENDMETHOD.

  METHOD role_errors_of_nodes.
    DATA lt_hash TYPE STANDARD TABLE OF usobhash WITH EMPTY KEY.
    lt_hash = VALUE #( ( name = c_hash type = 'HT' pgmid = 'R3TR' object = 'SAJC' obj_name = c_job ) ).
    go_sql->insert_test_data( lt_hash ).
    given_bcat( ).
    given_error( ).
    input_catalog( ).
    given_catalog( ).
    given_role( ).
    given_bcat_in_menu( ).
    given_catalog_in_menu( ).
    given_job_in_menu( ).
    mo_sap->mt_idle = VALUE #( ( `delete_node` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'ROLE_UPDATE' i_failed = abap_true )
      exp = `*deleted job catalogs still there: ZJOB_TEST*next to ZTEST_BC: 1;*/ Locked / Locked / Locked*` ).
  ENDMETHOD.

  METHOD role_with_business_catalog.
    " the business catalog is filled first, the technical one leaves the menu
    given_bcat( ).
    given_chip( ).
    input_catalog( ).
    given_catalog( ).
    given_role( ).
    given_catalog_in_menu( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'ROLE_UPDATE' ) exp = `*catalog(s) ZTEST_BC in the menu*` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls exp = VALUE string_table(
      ( `open_bcat X-SAP-UI2-CATALOGPAGE:ZTEST_BC` ) ( `write_bcat` ) ( `open_menu` ) ( `delete_node 7` )
      ( `add_catalog ZTEST_BC 'ZTEST_BC'` ) ( `save_menu` ) ( `generate` ) ) ).
  ENDMETHOD.

  METHOD role_without_business_catalog.
    " not filled: the role stays as it is
    given_bcat( ).
    given_chip( ).
    input_catalog( ).
    given_role( ).
    mo_sap->mv_raises = `write_bcat`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'ROLE_UPDATE' i_failed = abap_true )
                                         exp = `ERROR business catalog*` ).
    cl_abap_unit_assert=>assert_false( mo_sap->called( `open_menu` ) ).
  ENDMETHOD.

  METHOD role_with_open_field.
    input_job( VALUE #( ( `` ) ) ).
    given_job( ).
    given_role( ).
    given_role_value( '' ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'ROLE_UPDATE' ) exp = `*; open field(s) Z_OBJ-ACTVT - *` ).
  ENDMETHOD.

  METHOD role_profile_not_generated.
    input_job( ).
    given_job( ).
    given_role( ).
    given_job_in_menu( ).
    given_profile( ).
    mo_sap->mv_rc = 1.
    given_error( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'ROLE_UPDATE' ) exp = `*, profile not generated / Locked*` ).
  ENDMETHOD.

  METHOD role_recorded_without_switch.
    " the client setting does not apply to roles: PFCG ignores the request, the deployer records (#311)
    given_role_request( ).
    given_client( '1' ).
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    mo_sap->mt_idle = VALUE #( ( `record_menu` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'ROLE_UPDATE' ) exp = `Role ZTEST_ROLE: *, recorded in TSTK900003*` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls[ lines( mo_sap->mt_calls ) ] exp = `record_role TSTK900003` ).
  ENDMETHOD.

  METHOD role_not_recorded.
    " the role is complete, but a request was asked for: failed, with the reason
    given_role_request( ).
    given_client( '1' ).
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    given_error( ).
    mo_sap->mt_idle = VALUE #( ( `record_menu` ) ( `record_role` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'ROLE_UPDATE' i_failed = abap_true )
      exp = `ERROR: role ZTEST_ROLE changed, but not recorded in TSTK900003 / Locked - *; Role ZTEST_ROLE: *` ).
  ENDMETHOD.

  METHOD role_client_without_transports.
    " no error: the client allows no transports, the row says "not recorded"; the request does not matter
    given_role_request( i_status = 'R' ).
    given_client( '3' ).
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    mo_sap->mt_idle = VALUE #( ( `record_menu` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'ROLE_UPDATE' ) exp = `Role ZTEST_ROLE: *, not recorded: TSTK900003 holds no entry*` ).
    cl_abap_unit_assert=>assert_false( mo_sap->called( `record_role*` ) ).
  ENDMETHOD.

  METHOD menu_recorded_without_switch.
    given_role_request( ).
    given_client( '1' ).
    input_catalog( ).
    given_role( i_mark = 'Mine' ).
    given_catalog_in_menu( ).
    mo_sap->mt_idle = VALUE #( ( `record_menu` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'UNINST_MENU' ) exp = `Catalog node(s)*removed*, recorded in TSTK900003*` ).
  ENDMETHOD.

  METHOD role_deleted_recorded.
    " recorded first: a role that is gone cannot be recorded any more
    given_role_request( ).
    given_client( '1' ).
    given_role( ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( 'UNINST_ROLE' ) exp = `Role ZTEST_ROLE deleted, recorded in TSTK900003` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls exp = VALUE string_table(
      ( `record_role TSTK900003` ) ( `delete_role` ) ) ).
  ENDMETHOD.

  METHOD role_kept_if_not_recorded.
    given_role_request( ).
    given_client( '1' ).
    given_role( ).
    given_error( ).
    mo_sap->mt_idle = VALUE #( ( `record_role` ) ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'UNINST_ROLE' i_failed = abap_true )
                                        exp = `ERROR: role ZTEST_ROLE not deleted - not recorded in TSTK900003 / Locked` ).
    cl_abap_unit_assert=>assert_false( mo_sap->called( `delete_role` ) ).
  ENDMETHOD.

  METHOD role_deleted.
    given_role( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'UNINST_ROLE' ) exp = `Role ZTEST_ROLE deleted*` ).
  ENDMETHOD.

  METHOD role_not_deleted.
    given_role( ).
    mo_sap->mv_rc = 1.
    mo_sap->mt_idle = VALUE #( ( `delete_role` ) ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'UNINST_ROLE' i_failed = abap_true )
                                        exp = `ERROR: role ZTEST_ROLE not deleted (rc 1, flag )` ).
  ENDMETHOD.

  METHOD menu_cleaned.
    given_role_request( ).
    input_catalog( ).
    input_job( ).
    given_job( ).
    given_role( i_mark = 'Mine' ).
    given_catalog_in_menu( ).
    given_job_in_menu( ).
    given_role_value( '' ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'UNINST_MENU' )
      exp = `Catalog node(s) and job catalog(s) removed*, recorded in TSTK900003; open field(s)*` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls exp = VALUE string_table(
      ( `open_menu` ) ( `delete_node 7` ) ( `delete_node 5` ) ( `record_menu TSTK900003` ) ( `save_menu` ) ( `generate` ) ) ).
  ENDMETHOD.

  METHOD menu_not_cleaned.
    given_role_request( ).
    input_catalog( ).
    given_role( i_mark = 'Mine' ).
    given_catalog_in_menu( ).
    given_error( ).
    mo_sap->mt_idle = VALUE #( ( `open_menu` ) ( `delete_node` ) ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( i_category = 'UNINST_MENU' i_failed = abap_true )
                                        exp = `ERROR: role menu not changeable / Locked` ).
    DELETE mo_sap->mt_idle INDEX 1.
    mo_sap->mv_raises = `record_menu`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_MENU' i_failed = abap_true )
                                         exp = `ERROR: catalog node(s) or job catalog(s) still in the menu*` ).
  ENDMETHOD.

  METHOD part_leaves_role.
    " a part of a project goes: the role stays, its services come from what is left in the business catalog
    p_part = abap_true.
    given_role( ).
    given_bcat( i_tile = 'TILE1' ).
    given_bcat_in_menu( ).
    given_chip( ).
    input_catalog( ).
    CLEAR mo_cut->ms_content-apps.
    mo_cut->detect_uninstall_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_BCAT UNINST_MENU` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 2 ]-info exp = `*services of ZTEST_BC to be calculated again` ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'UNINST_MENU' ) exp = `Catalog node(s)*removed*` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `calculate_node 8` ) ).
  ENDMETHOD.

  METHOD part_service_stays.
    p_part = abap_true.
    given_role( ).
    given_bcat( ).
    given_bcat_in_menu( ).
    given_service_in_menu( 8 ).
    input_catalog( ).
    CLEAR mo_cut->ms_content-apps.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'UNINST_MENU' i_failed = abap_true )
                                         exp = `ERROR: menu of ZTEST_ROLE still differs from ZTEST_BC (services new: 0, gone: 1)*` ).
  ENDMETHOD.

  METHOD services_new.
    input_catalog( ).
    CLEAR mo_cut->ms_content-apps.
    given_catalog_in_menu( ).
    mo_sap->mt_service = VALUE #( ( name = c_hash type = 'HT' ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->menu_differs( ) exp = `(services new: 1, gone: 0)` ).
    given_service_in_menu( 7 ).
    cl_abap_unit_assert=>assert_initial( mo_cut->menu_differs( ) ).
    mo_sap->mv_rc = 1.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->menu_differs( ) exp = `(services not calculable)` ).
  ENDMETHOD.

  METHOD job_below_catalog_stays.
    " the entry below a catalog node goes with the catalog
    given_job( ).
    given_service_in_menu( 7 ).
    cl_abap_unit_assert=>assert_initial( mo_cut->own_nodes( c_hash ) ).
  ENDMETHOD.

  METHOD user_assigned.
    given_role( ).
    given_profile( ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( 'USER_ASSIGN' )
      exp = `Role ZTEST_ROLE assigned to ZTEST_USER, profile T-TEST01 in the user master, cache cleared` ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls exp = VALUE string_table(
      ( `assign ZTEST_USER` ) ( `compare_users` ) ( `clear_user_cache ZTEST_USER` ) ) ).
    mo_cut->detect_user( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD user_assigned_no_profile.
    given_role( ).
    mo_sap->mv_raises = `clear_user_cache`.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'USER_ASSIGN' ) exp = `*but it grants nothing yet: no profile*` ).
  ENDMETHOD.

  METHOD user_not_compared.
    given_role( ).
    given_profile( ).
    mo_sap->mt_idle = VALUE #( ( `compare_users` ) ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'USER_ASSIGN' i_failed = abap_true )
                                         exp = `*profile T-TEST01 not in the user master (run PFUD)` ).
    mo_cut->detect_user( ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `*not its profile (user comparison)` ).
  ENDMETHOD.

  METHOD user_not_assigned.
    mo_sap->mt_idle = VALUE #( ( `assign` ) ).
    LOOP AT VALUE string_table( ( `unauthorized` ) ( `locked` ) ( `unknown` ) ( `none` ) ) INTO mo_sap->mv_reason.
      DATA(lv_result) = real_run_of( i_category = 'USER_ASSIGN' i_failed = abap_true ).
      cl_abap_unit_assert=>assert_char_cp( act = lv_result exp = SWITCH string( mo_sap->mv_reason
        WHEN `unauthorized` THEN `ERROR: no authorization*` WHEN `locked` THEN `*locked`
        WHEN `unknown` THEN `*does not exist` ELSE `*no reason returned*` ) ).
    ENDLOOP.
    mo_sap->mv_rc = 1.
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'USER_ASSIGN' i_failed = abap_true )
                                         exp = `ERROR: central user administration active*` ).
  ENDMETHOD.

  METHOD user_unassigned.
    given_role( i_mark = 'Mine' ).
    given_assignment( ).
    mo_cut->detect_uninstall_user( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_USER` ).
    mo_sap->mv_raises = `clear_user_cache`.
    cl_abap_unit_assert=>assert_equals( act = real_run_of( 'UNINST_USER' ) exp = `Role ZTEST_ROLE removed from ZTEST_USER` ).
    cl_abap_unit_assert=>assert_equals( act = real_run_of( 'UNINST_USER' ) exp = `Not assigned (nothing to do)` ).
  ENDMETHOD.

  METHOD user_not_unassigned.
    given_assignment( ).
    given_error( ).
    mo_sap->mt_idle = VALUE #( ( `unassign` ) ).
    LOOP AT VALUE string_table( ( `unauthorized` ) ( `locked` ) ( `none` ) ) INTO mo_sap->mv_reason.
      DATA(lv_result) = real_run_of( i_category = 'UNINST_USER' i_failed = abap_true ).
      cl_abap_unit_assert=>assert_char_cp( act = lv_result exp = SWITCH string( mo_sap->mv_reason
        WHEN `unauthorized` THEN `ERROR: no authorization*` WHEN `locked` THEN `*locked`
        ELSE `*not removed (rc 0) / Locked` ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD caches_all_users.
    p_test = abap_false.
    mo_cut->clear_lp_cache( i_always = abap_true ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `All launchpad caches cleared*` ).
    cl_abap_unit_assert=>assert_false( mo_cut->mt_rows[ 1 ]-failed ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls exp = VALUE string_table(
      ( `clear_global_caches` ) ( `clear_user_cache ZTEST_USER` ) ( |clear_user_cache { sy-uname }| ) ( `delete_cache_token` ) ) ).
  ENDMETHOD.

  METHOD caches_no_authorization.
    p_test = abap_false.
    mo_sap->mt_denied = VALUE #( ( `CACHES` ) ).
    mo_cut->clear_lp_cache( i_always = abap_true ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `No authorization for the global*` ).
    cl_abap_unit_assert=>assert_true( mo_cut->mt_rows[ 1 ]-failed ).
    cl_abap_unit_assert=>assert_false( mo_sap->called( `clear_global_caches` ) ).
  ENDMETHOD.

  METHOD caches_not_cleared.
    p_test = abap_false.
    given_error( ).
    mo_cut->clear_lp_cache( i_always = abap_true ).
    CLEAR mo_sap->mt_return.
    mo_sap->mt_denied = VALUE #( ( `CACHES` ) ).
    LOOP AT VALUE string_table( ( `clear_user_cache` ) ( `delete_cache_token` ) ) INTO mo_sap->mv_raises.
      mo_cut->clear_lp_cache( i_always = abap_true ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = lines( mo_cut->mt_rows ) exp = 3 ).
    LOOP AT mo_cut->mt_rows INTO DATA(ls_row).
      cl_abap_unit_assert=>assert_char_cp( act = ls_row-info exp = `Launchpad caches not (fully) cleared*` ).
      cl_abap_unit_assert=>assert_true( ls_row-failed ).
    ENDLOOP.
  ENDMETHOD.

  METHOD authorizations_developer.
    mo_sap->mt_denied = VALUE #( ( `UIAC 01 ZTEST_NAC` ) ( `UIAD 01 ZTEST_NAC` ) ( `CONFIG 02` ) ( `SUSK 02` ) ).
    p_json = `{}`.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->missing_auth( lcl_deployer=>c_dev )
      exp = `S_DEVELOP UIAC in ZTEST_NAC activity 01, S_DEVELOP UIAD in ZTEST_NAC activity 01, ` &&
            `S_WDR_ADM activity 02 (or S_DEVELOP WDCC activity 02) for the launchpad apps, S_DEVELOP SUSK activity 02` ).
    " uninstall: delete, in any package
    p_uninst = abap_true.
    mo_sap->mt_denied = VALUE #( ( `UIAC 06` ) ( `SUSK 06` ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->missing_auth( lcl_deployer=>c_dev )
                                        exp = `S_DEVELOP UIAC activity 06, S_DEVELOP SUSK activity 06` ).
  ENDMETHOD.

  METHOD authorizations_basis.
    p_bcat  = 'ZTEST_BC'.
    p_rltrk = 'TSTK900003'.
    mo_sap->mt_denied = VALUE #( ( `CONFIG 03` ) ( `ROLE 01` ) ( `ROLE 21` ) ( `ROLE 06` ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->missing_auth( lcl_deployer=>c_bas )
      exp = `S_WDR_ADM activity 02 and 03 (or S_DEVELOP WDCC activity 02 and 03) for business catalog ZTEST_BC, ` &&
            `S_USER_AGR ZTEST_ROLE activity 01, S_USER_AGR ZTEST_ROLE activity 21` ).
    " an existing role needs no activity 01, the uninstall 06 instead of 02 and 64
    CLEAR p_bcat.
    given_role( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->missing_auth( lcl_deployer=>c_bas )
                                        exp = `S_USER_AGR ZTEST_ROLE activity 21` ).
    p_uninst = abap_true.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->missing_auth( lcl_deployer=>c_bas )
                                        exp = `S_USER_AGR ZTEST_ROLE activity 06, S_USER_AGR ZTEST_ROLE activity 21` ).
  ENDMETHOD.

  METHOD authorizations_user.
    " maintaining users of the group (02) is enough
    mo_sap->mt_denied = VALUE #( ( `ASSIGN` ) ( `PFUD` ) ( `ROLE 22` ) ( `GROUP  22` ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->missing_auth( lcl_deployer=>c_usr )
      exp = `S_USER_SAS ZTEST_ROLE activity 22, S_TCODE PFUD (user comparison), S_USER_AGR ZTEST_ROLE activity 22` ).
    mo_sap->mt_denied = VALUE #( ( `GROUP  22` ) ( `GROUP  02` ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->missing_auth( lcl_deployer=>c_usr )
                                        exp = `S_USER_GRP user group '' activity 22` ).
  ENDMETHOD.

  METHOD step_without_authorization.
    " nothing is changed, the row says why
    p_test = abap_false.
    p_susr = abap_true.
    mo_sap->mt_denied = VALUE #( ( `PFUD` ) ).
    mo_cut->run( ).
    DATA(lt_rows) = exported( ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-category exp = 'CONTENT_ERROR' ).
    FREE MEMORY ID lcl_deployer=>c_memory_id.
    p_jobc = c_job.
    mo_cut = NEW #( ).
    inject( ).
    mo_cut->run( ).
    lt_rows = exported( ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-category exp = 'NO_AUTH' ).
    cl_abap_unit_assert=>assert_initial( mo_sap->mt_calls ).
  ENDMETHOD.

  METHOD screen_locks_step.
    p_start = abap_true.
    p_sdev = abap_true.
    p_sbas = abap_true.
    p_susr = abap_true.
    mo_sap->mt_denied = VALUE #( ( `SUSK 02` ) ( `ROLE 02` ) ( `PFUD` ) ).
    " a job or a calling program keeps the step, the run reports it
    mo_cut->lock_steps( abap_false ).
    cl_abap_unit_assert=>assert_true( p_susr ).
    mo_cut->lock_steps( abap_true ).
    cl_abap_unit_assert=>assert_initial( |{ p_sdev }{ p_sbas }{ p_susr }| ).
    cl_abap_unit_assert=>assert_char_cp( act = c_nusr exp = `No authorization: S_TCODE PFUD*` ).
    assert_fields( i_input = '0' i_text = '1' ).
    CLEAR mo_sap->mt_denied.
    mo_cut->lock_steps( abap_true ).
    cl_abap_unit_assert=>assert_initial( c_nusr ).
    assert_fields( i_input = '1' i_text = '0' ).
  ENDMETHOD.

  METHOD assert_fields.
    DATA ls_screen TYPE screen.
    LOOP AT VALUE string_table( ( `DEV` ) ( `BAS` ) ( `USR` ) ( `ND1` ) ( `ND2` ) ( `ND3` ) ) INTO DATA(lv_group).
      CLEAR ls_screen.
      ls_screen-group1 = lv_group.
      lcl_deployer=>lock_field( CHANGING cs_screen = ls_screen ).
      IF lv_group CP 'ND*'.
        cl_abap_unit_assert=>assert_equals( act = ls_screen-active exp = i_text msg = lv_group ).
      ELSE.
        cl_abap_unit_assert=>assert_equals( act = ls_screen-input exp = i_input msg = lv_group ).
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD screen_has_texts.
    lcl_deployer=>screen_texts( ).
    DATA(lt_texts) = VALUE string_table(
      ( |{ t_stp }| ) ( |{ c_sdev }| ) ( |{ c_sbas }| ) ( |{ c_susr }| ) ( |{ t_obj }| ) ( |{ c_srvb }| ) ( |{ c_jobc }| )
      ( |{ c_cat }| ) ( |{ t_dev }| ) ( |{ c_hdev }| ) ( |{ c_newcat }| ) ( |{ c_cattl }| ) ( |{ c_semobj }| ) ( |{ c_action }| )
      ( |{ c_ui5id }| ) ( |{ c_bsp }| ) ( |{ c_title }| ) ( |{ c_subtl }| ) ( |{ c_facnac }| ) ( |{ c_trkorr }| ) ( |{ t_bas }| )
      ( |{ c_hbas }| ) ( |{ c_role }| ) ( |{ c_newrol }| ) ( |{ c_rolds }| ) ( |{ c_rltrk }| ) ( |{ c_bcat }| ) ( |{ c_newbct }| )
      ( |{ t_usr }| ) ( |{ c_user }| ) ( |{ t_run }| ) ( |{ c_uninst }| ) ( |{ c_test }| ) ).
    " every field has its own text
    DATA(lv_all) = lines( lt_texts ).
    DELETE lt_texts WHERE table_line IS INITIAL.
    SORT lt_texts.
    DELETE ADJACENT DUPLICATES FROM lt_texts.
    cl_abap_unit_assert=>assert_equals( act = lines( lt_texts ) exp = lv_all ).
  ENDMETHOD.

  METHOD input_required.
    CLEAR: p_role, p_user, p_facnac, p_trkorr.
    assert_input_error( `Choose at least one step` ).
    p_sdev = abap_true.
    assert_input_error( `Developer: enter a service binding*` ).
    p_cat = c_tech.
    assert_input_error( `Developer: enter the package*` ).
    p_semobj = 'ZObject'.
    assert_input_error( `Developer: a launchpad app needs*` ).
    CLEAR p_semobj.
    p_facnac = 'ZTEST_NAC'.
    given_package( 'X' ).
    assert_input_error( `Developer: package ZTEST_NAC records changes*` ).
    p_trkorr = 'TSTK900001'.
    cl_abap_unit_assert=>assert_initial( lcl_deployer=>input_error( ) ).
    p_sbas = abap_true.
    assert_input_error( `Basis: enter a role or*` ).
    CLEAR: p_cat, p_sdev.
    assert_input_error( `Basis: enter the technical catalog*` ).
    CLEAR p_sbas.
    p_susr = abap_true.
    assert_input_error( `User: enter role and user` ).
  ENDMETHOD.

  METHOD assert_input_error.
    cl_abap_unit_assert=>assert_char_cp( act = lcl_deployer=>input_error( ) exp = i_text ).
  ENDMETHOD.

  METHOD list_shown.
    p_nodisp = abap_false.
    p_cache  = abap_true.
    mo_cut->run( ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mv_shown exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 1 ]-category exp = 'LP_CACHE' ).
    " nothing found: one row says so
    CLEAR: p_cache, mo_cut->mt_rows.
    p_jobc = c_job.
    mo_cut->run( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 1 ]-category exp = 'OK' ).
  ENDMETHOD.

  METHOD list_columns_shown.
    " test run: the planned action; the long texts are hidden
    p_nodisp = abap_false.
    p_cache  = abap_true.
    mo_cut->run( ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_sap->mt_column ) exp = 8 ).
    LOOP AT mo_sap->mt_column INTO DATA(ls_column).
      cl_abap_unit_assert=>assert_not_initial( act = ls_column-title msg = ls_column-name ).
      cl_abap_unit_assert=>assert_equals( act = ls_column-hidden msg = ls_column-name
        exp = xsdbool( ls_column-name = 'RESULT' OR ls_column-name = 'EXPLAIN' ) ).
    ENDLOOP.
    " an error in the test run: its text instead of the action
    mo_cut->mt_rows = VALUE #( ( category = 'LP_CATALOG' failed = abap_true ) ).
    DATA(lt_column) = mo_cut->list_columns( abap_false ).
    cl_abap_unit_assert=>assert_false( lt_column[ name = 'RESULT' ]-hidden ).
    cl_abap_unit_assert=>assert_true( lt_column[ name = 'ACTION' ]-hidden ).
    " real run: the result
    CLEAR mo_cut->mt_rows.
    p_test = abap_false.
    cl_abap_unit_assert=>assert_equals( act = lt_column[ name = 'RESULT' ]-title exp = `Plan or error` ).
    lt_column[ name = 'RESULT' ]-title = `Result`.
    cl_abap_unit_assert=>assert_equals( act = mo_cut->list_columns( abap_false ) exp = lt_column ).
    " background: every column, as wide as its texts
    LOOP AT mo_cut->list_columns( abap_true ) INTO ls_column.
      cl_abap_unit_assert=>assert_false( ls_column-hidden ).
      cl_abap_unit_assert=>assert_initial( ls_column-width ).
    ENDLOOP.
  ENDMETHOD.

  METHOD list_shows_details.
    " complete, also behind 255 characters, and no HTML of the texts is carried out
    DATA(lv_long) = repeat( val = `x` occ = 300 ) && `<b>&`.
    mo_cut->mt_rows = VALUE #( ( category = 'LP_APP' object = 'UIAD' obj_name = 'ZTest-show' info = lv_long
                                 action = lv_long result = lv_long ) ).
    mo_cut->display( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 1 ]-info exp = lv_long ).
    mo_cut->on_double_click( row = 1 ).
    cl_abap_unit_assert=>assert_equals( exp = 3
      act = count( val = mo_sap->mv_html sub = repeat( val = `x` occ = 300 ) && `&lt;b&gt;&amp;</td>` ) ).
    LOOP AT VALUE string_table( ( `Check` ) ( `Type` ) ( `Object` ) ( `Finding` ) ( `Action` ) ( `Status` )
                                ( `Plan or error` ) ( `Explanation` ) ) INTO DATA(lv_title).
      cl_abap_unit_assert=>assert_char_cp( act = mo_sap->mv_html exp = |*<b>{ lv_title }</b></td><td>*| ).
    ENDLOOP.
    " a hint has no action and no result; no row: nothing happens
    mo_cut->mt_out = VALUE #( ( category = 'LP_APP_WAITING' ) ).
    mo_cut->on_double_click( row = 1 ).
    cl_abap_unit_assert=>assert_char_np( act = mo_sap->mv_html exp = '*<b>Action*' ).
    CLEAR mo_sap->mv_html.
    mo_cut->on_double_click( row = 2 ).
    mo_cut->on_link_click( row = 2 column = 'INFO' ).
    cl_abap_unit_assert=>assert_initial( mo_sap->mv_html ).
  ENDMETHOD.

  METHOD list_status.
    mo_cut->mt_rows = VALUE #( ( category = 'LP_APP' action = `Create` ) ( category = 'LP_APP' action = `Create` failed = abap_true )
                               ( category = 'LP_APP_WAITING' ) ( category = 'SU24_DIFFERS' ) ( category = 'CONTENT_ERROR' )
                               ( category = 'LP_CACHE' ) ( category = 'LP_CACHE' failed = abap_true ) ).
    mo_cut->display( ).
    cl_abap_unit_assert=>assert_equals( act = VALUE string_table( FOR ls_out IN mo_cut->mt_out ( |{ ls_out-status }| ) )
      exp = VALUE string_table( ( `@0Y@ Planned` ) ( `@5C@ Error` ) ( `@AH@ Warning` ) ( `@0S@ Info` ) ( `@5C@ Error` )
                                ( `@0Y@ Planned` ) ( `@AH@ Warning` ) ) ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 2 ]-t_color[ 1 ]-color-col exp = col_negative ).
    mo_cut->on_double_click( 1 ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_sap->mv_html exp = `*<td>Planned: this was a test run, nothing was changed</td>*` ).
    p_test = abap_false.
    mo_cut->display( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 1 ]-status exp = '@5B@ Done' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 1 ]-t_color[ 1 ]-color-col exp = col_positive ).
    mo_cut->on_double_click( 2 ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_sap->mv_html exp = `*<td>Error</td>*` ).
    " uninstall with nothing to do
    CLEAR mo_cut->mt_rows.
    p_uninst = abap_true.
    mo_cut->display( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 1 ]-info exp = `Nothing to do: the content does not exist` ).
  ENDMETHOD.

  METHOD list_background.
    " the spool: the status as a word, no icon or colour, every column
    mo_sap->mv_background = abap_true.
    mo_cut->mt_rows = VALUE #( ( category = 'LP_APP' action = `Create` ) ( category = 'CONTENT_ERROR' ) ( category = 'SU24_DIFFERS' ) ).
    mo_cut->display( ).
    cl_abap_unit_assert=>assert_equals( act = VALUE string_table( FOR ls_out IN mo_cut->mt_out ( |{ ls_out-status }| ) )
      exp = VALUE string_table( ( `Planned` ) ( `Error` ) ( `Info` ) ) ).
    LOOP AT mo_cut->mt_out INTO DATA(ls_row).
      cl_abap_unit_assert=>assert_initial( ls_row-t_color ).
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_column exp = mo_cut->list_columns( abap_true ) ).
  ENDMETHOD.

  METHOD list_headline.
    DATA(ls_run)  = VALUE lcl_deployer=>ty_row( category = 'LP_APP' action = `Create` ).
    DATA(ls_fail) = VALUE lcl_deployer=>ty_row( category = 'LP_APP' action = `Create` failed = abap_true ).
    DATA(ls_warn) = VALUE lcl_deployer=>ty_row( category = 'LP_APP_WAITING' ).
    assert_headline( it_row = VALUE #( ) i_text = `Test run, nothing was changed: nothing to do` ).
    assert_headline( it_row = VALUE #( ( ls_warn ) ) i_text = `Test run, nothing was changed: no action planned, 1 warning` ).
    assert_headline( it_row = VALUE #( ( ls_run ) ( ls_run ) ( category = 'SU24_DIFFERS' ) )
                     i_text = `Test run, nothing was changed: 2 actions planned` ).
    p_uninst = abap_true.
    assert_headline( it_row = VALUE #( ( ls_run ) ) i_text = `Uninstall test, no changes: 1 action planned` ).
    p_test = abap_false.
    assert_headline( it_row = VALUE #( ( ls_run ) ) i_text = `Uninstall done: 1 action executed` ).
    assert_headline( it_row = VALUE #( ( ls_fail ) ) i_text = `Uninstall not complete: no action executed, 1 error` ).
    p_uninst = abap_false.
    assert_headline( it_row = VALUE #( ( ls_run ) ( ls_fail ) ( ls_fail ) ( ls_warn ) ( ls_warn ) )
                     i_text = `Not complete: 1 action executed, 2 errors, 2 warnings` ).
    assert_headline( it_row = VALUE #( ) i_text = `Done: nothing to do` ).
  ENDMETHOD.

  METHOD assert_headline.
    mo_cut->mt_rows = it_row.
    mo_cut->display( ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mv_title exp = i_text ).
  ENDMETHOD.

  METHOD list_names_fields.
    " the list names fields as the screen does; the rows for callers stay as they are
    lcl_deployer=>screen_texts( ).
    mo_cut->mt_rows = VALUE #( ( category = 'CONTENT_ERROR' obj_name = 'P_FACNAC' info = `P_ROLE, P_USER: ZAP_ROLE and P_ROLE_2` ) ).
    mo_cut->display( ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 1 ]-obj_name exp = '"Package of launchpad content"' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_out[ 1 ]-info exp = `"Role", "User": ZAP_ROLE and P_ROLE_2` ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->mt_rows[ 1 ]-obj_name exp = 'P_FACNAC' ).
  ENDMETHOD.

  METHOD list_opens_su24.
    given_job( ).
    mo_cut->mt_out = VALUE #( ( category = 'LP_APP' ) ( category = 'SU24_DIFFERS' object = 'SAJC' obj_name = c_job ) ).
    " only the object name of a SU24 row, everything else shows the texts
    mo_cut->on_link_click( row = 1 column = 'OBJ_NAME' ).
    mo_cut->on_link_click( row = 2 column = 'INFO' ).
    cl_abap_unit_assert=>assert_initial( mo_sap->mt_calls ).
    CLEAR mo_sap->mv_html.
    mo_cut->on_link_click( row = 2 column = 'OBJ_NAME' ).
    cl_abap_unit_assert=>assert_initial( mo_sap->mv_html ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_calls exp = VALUE string_table( ( |open_su24 { c_hash } HT| ) ) ).
    cl_abap_unit_assert=>assert_initial( mo_sap->mt_text ).
    mo_sap->mt_idle = VALUE #( ( `open_su24` ) ).
    mo_cut->on_link_click( row = 2 column = 'OBJ_NAME' ).
    mo_sap->mt_denied = VALUE #( ( `SU24` ) ).
    mo_cut->on_link_click( row = 2 column = 'OBJ_NAME' ).
    cl_abap_unit_assert=>assert_equals( act = mo_sap->mt_text exp = VALUE string_table(
      ( `SU24 does not open this application - start transaction SU24` ) ( `No authorization for transaction SU24` ) ) ).
    " the list marks the object name of such a row as a link, the texts say so
    mo_cut->mt_rows = VALUE #( ( category = 'SU24_DIFFERS' ) ( category = 'SU24_WAITING' ) ( category = 'LP_APP' ) ).
    mo_cut->display( ).
    DO 3 TIMES.
      mo_cut->on_double_click( sy-index ).
      cl_abap_unit_assert=>assert_equals( act = xsdbool( mo_sap->mv_html CS 'to open it in transaction SU24' )
                                          exp = xsdbool( sy-index = 1 ) ).
    ENDDO.
    CLEAR mo_sap->mv_html.
    " not known to SU24 yet: the texts
    mo_cut->mt_out = VALUE #( ( category = 'SU24_WAITING' object = 'SAJC' obj_name = 'ZTEST_UNKNOWN' ) ).
    mo_cut->on_link_click( row = 1 column = 'OBJ_NAME' ).
    cl_abap_unit_assert=>assert_not_initial( mo_sap->mv_html ).
  ENDMETHOD.

  METHOD one_finding_only.
    " a caller executes one finding (P_ITEM): the others are not carried out and not returned
    p_test = abap_false.
    p_sdev = abap_true.
    p_nocach = abap_true.
    p_json = `{"catalogs":[{"id":"ZTEST_TC"},{"id":"ZTEST_T2"}]}`.
    p_item = 'LP_CATALOG UIAC ZTEST_T2'.
    mo_cut->run( ).
    DATA(lt_rows) = exported( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_rows ) exp = 1 ).
    cl_abap_unit_assert=>assert_equals( act = lt_rows[ 1 ]-obj_name exp = 'ZTEST_T2' ).
    cl_abap_unit_assert=>assert_equals( act = lines( mo_sap->mt_calls ) exp = 1 ).
  ENDMETHOD.

  METHOD install_and_uninstall.
    " all steps for real, a second run finds nothing, the uninstall leaves nothing
    p_test = abap_false.
    p_sdev = abap_true.
    p_sbas = abap_true.
    p_susr = abap_true.
    p_json = `{"catalogs":[{"id":"ZTEST_TC","titles":[{"langu":"E","title":"Test apps"}]}],"su24":[{"object":"SAJC",` &&
             `"name":"ZJOB_TEST","authorizations":[{"object":"Z_OBJ","okflag":"X"}]}]}`.
    given_job( ).
    given_menu_time( '99991231' ).
    mo_cut->run( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `LP_CATALOG SU24_MISSING ROLE_UPDATE USER_ASSIGN LP_CACHE` ).
    LOOP AT mo_cut->mt_rows INTO DATA(ls_row).
      cl_abap_unit_assert=>assert_false( act = ls_row-failed msg = ls_row-result ).
    ENDLOOP.
    mo_cut = NEW #( ).
    inject( ).
    mo_cut->run( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
    p_uninst = abap_true.
    mo_cut->run( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `UNINST_ROLE UNINST_SU24 UNINST_CAT LP_CACHE` ).
    mo_cut = NEW #( ).
    inject( ).
    mo_cut->run( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
  ENDMETHOD.

  METHOD basis_both_catalogs.
    p_newrol = abap_false.
    given_bcat( ).
    given_chip( ).
    input_catalog( ).
    given_catalog( ).
    mo_cut->detect_basis( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `BCAT_UPDATE ROLE_MISSING` ).
  ENDMETHOD.

  METHOD bcat_gone_at_uninstall.
    p_bcat = 'ZTEST_BC'.
    input_catalog( ).
    mo_cut->detect_uninstall_bcat( ).
    cl_abap_unit_assert=>assert_initial( categories( ) ).
    cl_abap_unit_assert=>assert_initial( mo_sap->mt_calls ).
  ENDMETHOD.

  METHOD bcat_leaves_other_role.
    given_role( i_mark = 'Mine' ).
    given_bcat( ).
    given_bcat_in_menu( ).
    input_catalog( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( 'UNINST_MENU' ) exp = `Catalog node(s)*removed*` ).
    cl_abap_unit_assert=>assert_true( mo_sap->called( `delete_node 8` ) ).
  ENDMETHOD.

  METHOD user_after_new_role.
    mo_cut->mt_rows = VALUE #( ( category = 'ROLE_UPDATE' ) ).
    mo_cut->detect_user( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `ROLE_UPDATE USER_ASSIGN` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 2 ]-info exp = `*(created by step Basis first)` ).
  ENDMETHOD.

  METHOD app_without_package.
    CLEAR p_facnac.
    input_catalog( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'LP_APP' i_name = 'ZObject-manage' i_failed = abap_true )
                                         exp = `ERROR: P_FACNAC*` ).
  ENDMETHOD.

  METHOD app_of_unknown_catalog.
    " the catalog is not there and has no title in the input
    DATA lt_tadir TYPE STANDARD TABLE OF tadir WITH EMPTY KEY.
    lt_tadir = VALUE #( ( pgmid = 'R3TR' object = 'WAPA' obj_name = 'ZTEST_BSP' devclass = 'ZTEST' ) ).
    go_sql->insert_test_data( lt_tadir ).
    input_catalog( ).
    CLEAR mo_cut->ms_content-catalogs.
    mo_cut->detect( ).
    cl_abap_unit_assert=>assert_equals( act = categories( ) exp = `CONTENT_ERROR` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ 1 ]-info exp = `Catalog ZTEST_TC of app z.test is missing*` ).
  ENDMETHOD.

  METHOD su24_open_field.
    " a field without a value in the input: written open, for the role administration
    input_job( ).
    given_job( ).
    cl_abap_unit_assert=>assert_char_cp( act = real_run_of( i_category = 'SU24_MISSING' i_object = 'SAJC' i_name = c_job )
                                         exp = `Added: *Z_OBJ-ACTVT (open)*` ).
  ENDMETHOD.

  METHOD su24_many_differences.
    " the row is short: the first values by name, the rest as a number
    DATA lt_x TYPE STANDARD TABLE OF usobx_c WITH EMPTY KEY.
    DATA lt_t TYPE STANDARD TABLE OF usobt_c WITH EMPTY KEY.
    lt_x = VALUE #( ( name = c_hash type = 'HT' object = 'Z_OBJ' okflag = 'Y' ) ).
    lt_t = VALUE #( FOR i = 1 UNTIL i > 12
                    ( name = c_hash type = 'HT' object = 'Z_OBJ' field = 'ACTVT' low = |{ i WIDTH = 2 ALIGN = RIGHT PAD = '0' }| ) ).
    go_sql->insert_test_data( lt_x ).
    go_sql->insert_test_data( lt_t ).
    input_job( VALUE #( ( `03` ) ) ).
    given_job( ).
    mo_cut->detect( ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->mt_rows[ category = 'SU24_DIFFERS' ]-info
                                         exp = `Check in SU24: Z_OBJ-ACTVT=01, * and 6 more - not in the input*` ).
  ENDMETHOD.

  METHOD profile_holds_more.
    input_job( VALUE #( ( `03` ) ) ).
    given_profile( ).
    given_role_value( '03' ).
    given_active_value( '03' ).
    given_active_value( '06' ).
    cl_abap_unit_assert=>assert_equals( act = mo_cut->profile_differs( ) exp = `Z_OBJ-ACTVT=06 (only in the profile)` ).
  ENDMETHOD.

  METHOD profile_holds_org_level.
    " the role holds the variable, the profile its value: no difference
    input_job( VALUE #( ( `03` ) ) ).
    given_profile( ).
    given_role_value( '$BUKRS' ).
    given_active_value( '1000' ).
    cl_abap_unit_assert=>assert_initial( mo_cut->profile_differs( ) ).
  ENDMETHOD.

  METHOD second_run_changes_nothing.
    " real calls that find the target state and return before SAP's APIs
    input_catalog( ).
    given_catalog( ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->create_catalog( i_name = c_tech i_test = abap_false )
                                         exp = `Exists*` ).
    cl_abap_unit_assert=>assert_char_cp( act = mo_cut->unassign_role( abap_false ) exp = `Not assigned*` ).
    cl_abap_unit_assert=>assert_false( mo_cut->mv_failed ).
  ENDMETHOD.

  METHOD exception_text_plain.
    TRY.
        RAISE EXCEPTION TYPE cx_sy_zerodivide.
      CATCH cx_root INTO DATA(lx_error).
        cl_abap_unit_assert=>assert_equals( act = mo_cut->exception_text( lx_error ) exp = lx_error->get_text( ) ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.


" the calls of SAP that change nothing, with SAP itself: authorizations restricted by ABAP Unit, a role
" and a catalog that do not exist. The calls that change something run in the scenario tests only
CLASS ltc_sap DEFINITION FINAL FOR TESTING RISK LEVEL HARMLESS DURATION SHORT.
  PRIVATE SECTION.
    CONSTANTS c_none TYPE agr_name VALUE 'ZTEST_NO_SUCH_ROLE'.
    DATA mi_auth TYPE REF TO lif_auth.
    METHODS setup.
    METHODS teardown.
    " the user has this one authorization and no other; I_FIELDS: field=value, separated by a blank
    METHODS given_only IMPORTING i_object TYPE csequence i_fields TYPE csequence RAISING cx_static_check.
    METHODS develop_in_package FOR TESTING RAISING cx_static_check.
    METHODS develop_any_package FOR TESTING RAISING cx_static_check.
    METHODS role FOR TESTING RAISING cx_static_check.
    METHODS assign_role FOR TESTING RAISING cx_static_check.
    METHODS transactions FOR TESTING RAISING cx_static_check.
    METHODS user_group FOR TESTING RAISING cx_static_check.
    METHODS launchpad_config FOR TESTING RAISING cx_static_check.
    METHODS launchpad_config_developer FOR TESTING RAISING cx_static_check.
    METHODS global_caches FOR TESTING RAISING cx_static_check.
    METHODS menu_of_unknown_role FOR TESTING.
    METHODS services_of_unknown_catalog FOR TESTING.
    METHODS unknown_business_catalog FOR TESTING RAISING cx_static_check cx_dynamic_check.
    METHODS assignment_fits_sap FOR TESTING.
ENDCLASS.


CLASS ltc_sap IMPLEMENTATION.
  METHOD setup.
    mi_auth = NEW lcl_auth( ).
  ENDMETHOD.

  METHOD teardown.
    cl_aunit_authority_check=>get_controller( )->reset( ).
  ENDMETHOD.

  METHOD given_only.
    DATA lt_fields TYPE cl_aunit_auth_check_types_def=>authorization.
    SPLIT i_fields AT ` ` INTO TABLE DATA(lt_pairs).
    LOOP AT lt_pairs INTO DATA(lv_pair).
      SPLIT lv_pair AT `=` INTO DATA(lv_field) DATA(lv_value).
      INSERT VALUE #( fieldname = lv_field fieldvalues = VALUE #( ( lower_value = lv_value ) ) ) INTO TABLE lt_fields.
    ENDLOOP.
    cl_aunit_authority_check=>get_controller( )->restrict_authorizations_to(
      cl_aunit_authority_check=>create_auth_object_set( VALUE #( ( role_authorizations = VALUE #(
        ( object = i_object authorizations = VALUE #( ( lt_fields ) ) ) ) ) ) ) ).
  ENDMETHOD.

  METHOD develop_in_package.
    given_only( i_object = `S_DEVELOP` i_fields = `DEVCLASS=ZTEST_NAC OBJTYPE=UIAC OBJNAME=* P_GROUP=* ACTVT=01` ).
    cl_abap_unit_assert=>assert_true( mi_auth->develop( i_type = 'UIAC' i_activity = '01' i_package = 'ZTEST_NAC' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->develop( i_type = 'UIAC' i_activity = '01' i_package = 'ZOTHER' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->develop( i_type = 'UIAD' i_activity = '01' i_package = 'ZTEST_NAC' ) ).
  ENDMETHOD.

  METHOD develop_any_package.
    given_only( i_object = `S_DEVELOP` i_fields = `DEVCLASS=ZTEST_NAC OBJTYPE=SUSK OBJNAME=* P_GROUP=* ACTVT=02` ).
    cl_abap_unit_assert=>assert_true( mi_auth->develop( i_type = 'SUSK' i_activity = '02' i_package = '' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->develop( i_type = 'SUSK' i_activity = '06' i_package = '' ) ).
  ENDMETHOD.

  METHOD role.
    given_only( i_object = `S_USER_AGR` i_fields = `ACT_GROUP=ZTEST_ROLE ACTVT=02` ).
    cl_abap_unit_assert=>assert_true( mi_auth->role( i_role = 'ZTEST_ROLE' i_activity = '02' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->role( i_role = 'ZTEST_ROLE' i_activity = '06' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->role( i_role = c_none i_activity = '02' ) ).
  ENDMETHOD.

  METHOD assign_role.
    given_only( i_object = `S_USER_SAS` i_fields = `ACTVT=22 CLASS=* SUBSYSTEM=* ACT_GROUP=ZTEST_ROLE PROFILE=*` ).
    cl_abap_unit_assert=>assert_true( mi_auth->assign_role( 'ZTEST_ROLE' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->assign_role( c_none ) ).
  ENDMETHOD.

  METHOD transactions.
    given_only( i_object = `S_TCODE` i_fields = `TCD=PFUD` ).
    cl_abap_unit_assert=>assert_true( mi_auth->user_comparison( ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->su24( ) ).
    given_only( i_object = `S_TCODE` i_fields = `TCD=SU24` ).
    cl_abap_unit_assert=>assert_false( mi_auth->user_comparison( ) ).
  ENDMETHOD.

  METHOD user_group.
    given_only( i_object = `S_USER_GRP` i_fields = `CLASS=ZGROUP ACTVT=22` ).
    cl_abap_unit_assert=>assert_true( mi_auth->user_group( i_class = 'ZGROUP' i_activity = '22' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->user_group( i_class = 'ZGROUP' i_activity = '02' ) ).
  ENDMETHOD.

  METHOD launchpad_config.
    given_only( i_object = `S_WDR_ADM` i_fields = `WD_ACTVT=02 WD_COMPID=* WD_APPLID=*` ).
    cl_abap_unit_assert=>assert_true( mi_auth->launchpad_config( '02' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->launchpad_config( '03' ) ).
  ENDMETHOD.

  METHOD launchpad_config_developer.
    given_only( i_object = `S_DEVELOP` i_fields = `DEVCLASS=* OBJTYPE=WDCC OBJNAME=* P_GROUP=* ACTVT=02` ).
    cl_abap_unit_assert=>assert_true( mi_auth->launchpad_config( '02' ) ).
    cl_abap_unit_assert=>assert_false( mi_auth->launchpad_config( '03' ) ).
  ENDMETHOD.

  METHOD global_caches.
    given_only( i_object = `S_PB_CHIP` i_fields = `CHIP_NAME=X-SAP-UI2* ACTVT=06` ).
    cl_abap_unit_assert=>assert_true( mi_auth->global_caches( ) ).
    given_only( i_object = `S_PB_CHIP` i_fields = `CHIP_NAME=X-SAP-UI2* ACTVT=03` ).
    cl_abap_unit_assert=>assert_false( mi_auth->global_caches( ) ).
  ENDMETHOD.

  METHOD menu_of_unknown_role.
    " not changeable, and SAP says why
    CAST lif_role( NEW lcl_role( ) )->open_menu( EXPORTING i_role = c_none
                                                 IMPORTING e_open = DATA(lv_open) et_return = DATA(lt_return) ).
    cl_abap_unit_assert=>assert_false( lv_open ).
    cl_abap_unit_assert=>assert_true( xsdbool( line_exists( lt_return[ type = 'E' ] ) ) ).
  ENDMETHOD.

  METHOD services_of_unknown_catalog.
    CAST lif_role( NEW lcl_role( ) )->calculate_services( EXPORTING i_url = 'X-SAP-UI2-CATALOGPAGE:ZTEST_NO_SUCH_CATALOG'
                                                          IMPORTING et_service = DATA(lt_service) ).
    cl_abap_unit_assert=>assert_initial( lt_service ).
  ENDMETHOD.

  METHOD unknown_business_catalog.
    " opened for a change, nothing written: it still does not exist
    DATA(li_launchpad) = CAST lif_launchpad( NEW lcl_launchpad( ) ).
    li_launchpad->open_bcat( `X-SAP-UI2-CATALOGPAGE:ZTEST_NO_SUCH_CATALOG` ).
    SELECT SINGLE @abap_true FROM /ui2/pb_c_pagem WHERE id = 'X-SAP-UI2-CATALOGPAGE:ZTEST_NO_SUCH_CATALOG' INTO @DATA(lv_exists).
    cl_abap_unit_assert=>assert_false( lv_exists ).
  ENDMETHOD.

  METHOD assignment_fits_sap.
    " the type of the parameters behind PRGN_USER_ASSIGNMENT_CHANGE: another key ends in a dump there
    DATA lt_assignment TYPE lif_role=>tt_assignment.
    cl_abap_unit_assert=>assert_true(
      CAST cl_abap_datadescr( cl_abap_typedescr=>describe_by_name( 'SUID_TT_STR_AGRS' ) )->applies_to_data( lt_assignment ) ).
  ENDMETHOD.
ENDCLASS.
