# Calling it from a program

For **developers of an installer or another program** that deploys apps with `ZFAD_APP_DEPLOYER` and reads the
result. The program runs the deployer with `SUBMIT` and reads its findings from ABAP memory. It needs no object of
the deployer; it only knows the report name, the parameters, the JSON format and the row structure below.

## Which parameters to pass

All parameters of the screen, plus five that only `SUBMIT` uses (marked *SUBMIT only*). Check boxes are
`abap_bool` (`X` or blank). Parameters you do not pass keep their default – e.g. pass `p_sdev = abap_false` for a
run of step Basis only.

| Parameter | Type | Default | Meaning |
| --- | --- | --- | --- |
| `p_sdev`, `p_sbas`, `p_susr` | check box | `X`, blank, blank | Steps Developer, Basis, My user |
| `p_srvb` | `sobj_name` | – | Service binding (OData V4) |
| `p_jobc` | `sobj_name` | – | Application job catalog |
| `p_cat` | char 60 | – | Technical launchpad catalog |
| `p_newcat` | check box | `X` | Developer: create the technical catalog if missing |
| `p_cattl` | char 60 | the catalog ID | Developer: catalog title (logon language) |
| `p_semobj`, `p_action` | char 30, char 60 | – | Developer: semantic object and action of the app; without `p_semobj` no app |
| `p_ui5id`, `p_bsp` | char 70, char 30 | – | Developer: UI5 app ID and BSP application (must exist) |
| `p_title`, `p_subtl` | char 60 | – | Developer: tile title and subtitle (logon language) |
| `p_start` | check box | `X` | Developer: SU24 value `S_START` for the service binding or job catalog |
| `p_facnac` | `devclass` | – | Developer: package of catalog and app (Standard ABAP, not in an abapGit repository) |
| `p_trkorr` | `trkorr` | – | Developer: workbench request (used when the package records changes) |
| `p_role` | `agr_name` | – | Basis and My user: PFCG role |
| `p_newrol` | check box | `X` | Basis: create the role if missing |
| `p_rolds` | char 80 | – | Basis: role description |
| `p_rltrk` | `trkorr` | – | Basis: customizing request for the role (optional) |
| `p_bcat` | char 35 | – | Basis: business catalog (optional) |
| `p_newbct` | check box | `X` | Basis: create the business catalog if missing |
| `p_user` | `xubname` | `sy-uname` | My user: the user who gets the role |
| `p_uninst` | check box | blank | Uninstall the chosen steps |
| `p_test` | check box | `X` | Test run: nothing is changed. **Pass `p_test = abap_false` for a real run.** |
| `p_json` | string | – | *SUBMIT only*: the content as JSON (below) instead of `p_srvb`, `p_jobc`, `p_cat`, `p_cattl`, `p_semobj` … `p_subtl` and `p_start`; `p_facnac`, `p_trkorr`, `p_newcat` and the Basis and My user fields still apply |
| `p_item` | string | – | *SUBMIT only*: execute only the finding `<category> <object> <name>` – take `CATEGORY`, `OBJECT` and `OBJ_NAME` of a row of a test run, separated by single blanks. The exported rows are reduced to that finding, `NO_AUTH` rows and `LP_CACHE`; input errors are not exported. No row of the finding means it was not found (done already, mistyped, or invalid input – run without `p_item` to see `CONTENT_ERROR`) |
| `p_nodisp` | `abap_bool` | blank | *SUBMIT only*: no list, findings only in memory |
| `p_nocach` | `abap_bool` | blank | *SUBMIT only*: no launchpad cache step in this run |
| `p_cache` | `abap_bool` | blank | *SUBMIT only*: only the launchpad cache step (`LP_CACHE`), no detection; with `p_test` a preview row |

Each run with a launchpad change clears the launchpad caches of all users (see [Usage](usage.md)). A program that
executes findings one by one sets `p_nocach` on each call and clears the caches once at the end with `p_cache`.

## How to pass the content as JSON (`p_json`)

```json
{"catalogs":[{"id":"ZMY_CATALOG","titles":[{"langu":"E","title":"My apps"}]}],
 "apps":[{"catalog":"ZMY_CATALOG","semanticObject":"MyObject","action":"display","ui5AppId":"my.app","bsp":"ZMYAPP",
          "texts":[{"langu":"E","title":"My app","subtitle":""}]}],
 "su24":[{"object":"G4BA","name":"ZUI_MY_APP_O4",
          "authorizations":[{"object":"S_START","okflag":"X","fields":[]}]}]}
```

| Key | Type | Required | Meaning |
| --- | --- | --- | --- |
| `catalogs[].id` | string | yes | Technical catalog ID |
| `catalogs[].titles[]` | array of objects | no | `langu`: 1-character SAP language key (e.g. `E`, not `EN`); `title` |
| `apps[].catalog` | string | yes | Technical catalog of the app – in `catalogs` or already in the system |
| `apps[].semanticObject`, `action` | string | yes | Intent of the target mapping |
| `apps[].ui5AppId`, `bsp` | string | yes | UI5 app ID (`sap.app.id` of the manifest) and BSP application (must exist, else the app is skipped without a row) |
| `apps[].texts[]` | array of objects | no | `langu`, `title`, `subtitle` of the tile |
| `su24[].object`, `name` | string | yes | `G4BA` with the service binding name, or `SAJC` with the job catalog name; an object that does not exist is skipped without a row |
| `su24[].authorizations[]` | array of objects | yes | `object`: authorization object; `okflag`: SU24 proposal status (`USOBX_C-OKFLAG`), written as given – use `Y` "default with field values" (the values go into the role) or `X` "no default" (checked, no values); `fields[]`: `field` (string) and `values` (array of strings) – give values only with `Y` |

Keys are case-sensitive camelCase as shown; unknown or misspelled keys are ignored without a row. JSON input adds
no `S_START` by itself: list it under `su24` as in the example.

## How to read the result

The deployer exports its rows to memory ID `ZFAD_APP_DEPLOYER`. Import them into a table with the same structure
(earlier versions named report and memory ID `ZAFD_APP_DEPLOYER`; a caller changes both names):

```abap
TYPES: BEGIN OF ty_row,
         category TYPE c LENGTH 14,
         object   TYPE trobjtype,
         obj_name TYPE sobj_name,
         info     TYPE string,
         action   TYPE string,      " empty = hint only
         follow   TYPE abap_bool,   " follow-up (not part of the content itself)
         result   TYPE string,
         failed   TYPE abap_bool,   " see below
         step     TYPE c LENGTH 3,  " DEV, BAS, USR: step of the finding (empty: before the steps)
       END OF ty_row.
DATA rows TYPE STANDARD TABLE OF ty_row WITH EMPTY KEY.

FREE MEMORY ID 'ZFAD_APP_DEPLOYER'.
SUBMIT zfad_app_deployer WITH p_json   = json
                         WITH p_sdev   = abap_true
                         WITH p_facnac = package
                         WITH p_trkorr = request
                         WITH p_test   = abap_true
                         WITH p_nodisp = abap_true
                         AND RETURN.
IMPORT rows = rows FROM MEMORY ID 'ZFAD_APP_DEPLOYER'.
```

Read results from the fields, never from the texts:

- **Failure:** `FAILED = X` on a row with an action – that action failed.
- **Warning:** `FAILED = X` on the row `LP_CACHE` – the caches were cleared only partly, the content is in place.
- **Not done:** a row `CONTENT_ERROR` – part of the input is incomplete or invalid, and that part did not run (its
  `STEP` says which step; with `OBJECT = 'PROG'` the input could not be read and nothing ran). A row `NO_AUTH` –
  the step in `STEP` was skipped for lack of authorizations. Both have `FAILED` blank: check the category.
- **Hint:** a row without action (`ACTION` empty) – the category in the table below says what is open.
- Whether a change was recorded in a request is only in the text of `RESULT` ("recorded in", "not recorded").

A change of this structure is a change of the contract: `IMPORT` fails with `CX_SY_IMPORT_MISMATCH_ERROR` when the
caller's structure differs.

## What each category means

| Category | Step | Action | Meaning |
| --- | --- | --- | --- |
| `LP_CATALOG` | DEV | yes | Technical catalog missing: created |
| `CAT_MISSING` | DEV | no | Technical catalog missing, `p_newcat` off: not created |
| `LP_BROKEN_REF` | DEV | no | Business catalogs reference apps of the catalog that no longer exist |
| `LP_APP` | DEV | yes | Launchpad app missing: created, UI5 application index recalculated |
| `SU24_WAITING` | DEV | no | The service binding is not activated yet: no SU24 values possible |
| `SU24_MISSING` | DEV | yes | No SU24 values yet: written |
| `SU24_UPDATE` | DEV | yes | SU24 values of an object of the input differ: written again |
| `ROLE_UPDATE` | BAS | yes | Role missing or incomplete: created or extended, profile generated |
| `ROLE_OPEN` | BAS | no | Fields without a default value stay open |
| `ROLE_MISSING` | BAS | no | Role missing, `p_newrol` off: not created |
| `ROLE_WAITING` | BAS | no | The technical catalog does not exist yet |
| `ROLE_FOREIGN` | BAS | no | `SAP_*` or `/SAP*` role: never changed |
| `BCAT_UPDATE` | BAS | yes | Business catalog missing or incomplete (references, title): created or filled |
| `BCAT_MISSING` | BAS | no | Business catalog missing, `p_newbct` off: not created |
| `BCAT_FOREIGN` | BAS | no | Business catalog is cross-client: not changed |
| `USER_ASSIGN` | USR | yes | Role not assigned (or no user comparison): assigned |
| `USER_WAITING` | USR | no | The role does not exist yet |
| `UNINST_USER` | USR | yes | Uninstall: assignment removed |
| `UNINST_ROLE` | BAS | yes | Uninstall: role deleted (only a role the deployer created) |
| `UNINST_MENU` | BAS | yes | Uninstall: catalogs removed from the menu of a role of other origin |
| `UNINST_BCAT` | BAS | yes | Uninstall: app references removed from the business catalog |
| `UNINST_APP` | DEV | yes | Uninstall: launchpad app deleted |
| `UNINST_SU24` | DEV | yes | Uninstall: SU24 values deleted |
| `UNINST_CAT` | DEV | yes | Uninstall: technical catalog deleted |
| `NO_AUTH` | any | no | A chosen step lacks authorizations: skipped |
| `LP_CACHE` | last step of the run (empty with `p_cache`) | no | Launchpad caches cleared (or a preview in a test run) |
| `CONTENT_ERROR` | any (empty: input unreadable) | no | Part of the input is incomplete or invalid: that part did not run |

## Check

Run your call once with `p_test = abap_true`: the imported table has no row `CONTENT_ERROR` or `NO_AUTH` (an empty
table means there is nothing to do). Then run it with `p_test = abap_false` and check `FAILED`.
