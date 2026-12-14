# Authorizations

For **basis and security administrators** who decide whether developers may run `ZFAD_APP_DEPLOYER` in a system
and which authorizations to grant, and for **developers** who want to know why a step is locked. Read "What the
steps allow together" first; then grant per step; the last part is the check.

## What the steps allow together

- **Developer + Basis + My user together let a user grant authorizations to themselves or to others.** Step
  Developer writes the SU24 default values given in the input (also `*`, also other objects than `S_START` when
  the report is called with JSON); step Basis merges these values into the role unchanged; step My user assigns the
  role to any user the caller may maintain. In a shared system restrict `S_USER_AGR` field `ACT_GROUP` to a
  namespace (e.g. `ZDEV_*`) and give `S_USER_GRP` activity 22 only to administrators.
- **A business catalog needs no authorization.** Step Basis with only a business catalog (no role) checks nothing
  in advance, and the business catalog API has no check of its own: whoever can start the report can create or
  extend business catalogs in this client (client customizing, not transported).
- **Starting the report** needs what your system requires for running a report (e.g. `S_TCODE` for `SA38`, or a
  transaction you create for it). The deployer does not check this.

## Grant per step

When the screen is shown, the deployer checks for every chosen step the authorizations below – the checks SAP's
APIs make, read from their source. A step without them stays visible but locked, with a line naming what is missing
(e.g. `No authorization: S_USER_AGR ZMY_ROLE activity 22`). The APIs check again at run time; their errors are
`ERROR` results.

| Step | Authorization object, field = value (checked in advance) | API |
| --- | --- | --- |
| Developer (catalog, app) | `S_DEVELOP` `DEVCLASS` = the package on the screen, `OBJTYPE` = `UIAC` and `UIAD`, `ACTVT` = `01`. Uninstall: `ACTVT` = `06`, any package | `CL_SUI_TM_CAT_WRITER`, `CL_SUI_TM_APP_WRITER` / `_MODIFIER` |
| Developer (SU24 values) | `S_DEVELOP` `OBJTYPE` = `SUSK`, `ACTVT` = `02` (uninstall: `06`) – only when SU24 values are written (`S_START` checked, or JSON input) | `CL_SU2X_API` |
| Basis (role) | `S_USER_AGR` `ACT_GROUP` = the role, `ACTVT` = `02` and `64`; `01` if the role is created; `21` with a customizing request. Uninstall: `06`. Checked only when a role is given | `PRGN_RFC_CREATE_AGR_MULTIPLE`, `CL_PFCG_MENU_MODIFY`, `PRGN_AUTO_GENERATE_PROFILE_NEW`, `PRGN_ACTIVITY_GROUP_DELETE` |
| My user | `S_USER_AGR` `ACT_GROUP` = the role, `ACTVT` = `22`; `S_USER_GRP` `CLASS` = the user group of the user, `ACTVT` = `22` (or `02`, depending on your customizing) | `PRGN_RFC_ADD_USERS` / `PRGN_USER_ASSIGNMENT_CHANGE` |

Grant them in a PFCG role of the person who runs the report. Not checked in advance: `S_USER_STA` / `S_USER_VAL`
for the menu entries and values of the role – PFCG checks them per value when the role is changed.

## Clearing the launchpad caches

After a launchpad change (catalog, app, role, business catalog, assignment – also on uninstall) the deployer clears
the launchpad caches with SAP's report `/UI2/INVALIDATE_GLOBAL_CACHES`: all users in all clients load the launchpad
once more, so their first start is slower. This needs `S_PB_CHIP` `CHIP_NAME` = `X-SAP-UI2*`, `ACTVT` = `06`. It is
not a step and locks nothing: without it the run clears only the launchpad cache of the chosen user and of your
own user (the UI5 resources for all users), and the result row `LP_CACHE` says so – then an administrator runs
transaction `/UI2/INVAL_CACHES`.

## Check

Run the report with **Test run only** and the steps you granted. No block shows a "No authorization" line, and the
result list has no row `NO_AUTH`.
