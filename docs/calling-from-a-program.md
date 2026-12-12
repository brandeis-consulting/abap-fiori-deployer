# Calling it from a program

A program can run the deployer with `SUBMIT` – e.g. an installer that deploys the apps of a project – and read
its findings from ABAP memory. The caller needs no object of the deployer; it only knows the report name, the
parameters below and the row structure.

## Parameters

The fields of the screen, plus three that only `SUBMIT` uses:

| Parameter | Meaning |
| --- | --- |
| `p_json` | Content as JSON instead of the fields of the object and Developer blocks; several catalogs, apps and SU24 objects |
| `p_item` | Execute only the finding `<category> <object> <name>` |
| `p_nodisp` | No list: findings only in memory |
| `p_sdev`, `p_sbas`, `p_susr` | Steps Developer, Basis, My user |
| `p_newcat`, `p_facnac`, `p_trkorr`, `p_start` | Developer: create catalog if missing, package, workbench request, SU24 `S_START` |
| `p_role`, `p_newrol`, `p_rolds`, `p_rltrk`, `p_bcat`, `p_newbct` | Basis: role, create if missing, description, customizing request, business catalog, create if missing |
| `p_user` | My user |
| `p_test`, `p_uninst` | Test run, uninstall |

JSON of `p_json`:

```json
{"catalogs":[{"id":"","titles":[{"langu":"","title":""}]}],
 "apps":[{"catalog":"","semanticObject":"","action":"","ui5AppId":"","bsp":"","texts":[{"langu":"","title":"","subtitle":""}]}],
 "su24":[{"object":"","name":"","authorizations":[{"object":"","okflag":"","fields":[{"field":"","values":[]}]}]}]}
```

## Findings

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
         failed   TYPE abap_bool,   " the action failed (explicit, do not parse RESULT)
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

Read results from the fields, never from the texts: `FAILED` says whether an action failed, `STEP` to which step a
row belongs – e.g. a `NO_AUTH` row with `STEP = 'BAS'` means the step Basis was skipped for lack of authorizations.

A change of this structure is a change of the contract: `IMPORT` fails with `CX_SY_IMPORT_MISMATCH_ERROR` when the
caller's structure differs.
