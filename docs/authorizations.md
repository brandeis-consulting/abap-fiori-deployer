# Authorizations

For **basis and security administrators** who decide whether developers may run `ZFAD_APP_DEPLOYER` in a system
and which authorizations to grant, and for **developers** who want to know why a step is locked. Read "What can a
user do with it?" first, then grant per step; the page ends with a check.

Object types used below: `UIAC` technical launchpad catalog, `UIAD` launchpad app, `SUSK` SU24 values, `WDCC` Web
Dynpro component configuration (a business catalog is one).

## What can a user do with it?

- **Grant authorizations to themselves or to others.** Step Developer writes the SU24 default values of the input
  (also `*`, and other objects than `S_START` when the installation kit passes the content as JSON). Step Basis merges them into the
  role unchanged – also into an existing customer role – and regenerates its profile. Step My user assigns the role
  and runs the user comparison for the role, so **every** user of the role gets the new profile, not only the
  chosen one. In a shared system restrict `S_USER_AGR` `ACT_GROUP` to the roles meant for it (e.g. `ZDEV_*`) and
  give `S_USER_GRP` activities `22` and `02` only to administrators.
- **Remove things others use (uninstall).** Step Basis deletes a role the deployer created with all its user
  assignments. Step Developer deletes the whole technical catalog with every app in it, and all SU24 values of the
  service binding or job catalog. Step Basis removes the app references from the business catalog (without an app
  in the input: all references to the technical catalog).
- **Change client customizing.** A business catalog is client-specific and not transported; changing it needs the
  authorization in the row "Basis: business catalog" below.

## Grant per step

When the screen is shown, the deployer checks for every chosen step the authorizations below – the checks SAP's
APIs and launchpad tools make. A step without them stays visible but locked, with a line naming what is missing
(e.g. `No authorization: S_USER_AGR ZMY_ROLE activity 22`). Grant them in a role of the person who runs the report
(transaction `PFCG`, tab Authorizations, "Change authorization data", then "Manually" for each object). A test
run needs the same authorizations: the steps are locked by the same check. "The role" is the role on the screen,
"the user" the user of step My user (default: the person who runs the report).

| Step | Authorization object: field = value (checked in advance) |
| --- | --- |
| Start the report | `S_TCODE` `TCD` = `SA38`, or a transaction you create for the report – not checked by the deployer; not needed when the report runs as a background job |
| Developer: catalog and app | `S_DEVELOP` `DEVCLASS` = the package on the screen, `OBJTYPE` = `UIAC` and `UIAD`, `OBJNAME` = `*`, `P_GROUP` = `*`, `ACTVT` = `01`. Uninstall: `ACTVT` = `06` for the package of the catalog (checked in advance for any package; the API checks the real one) |
| Developer: apps (with a semantic object, content from the installation kit, and always on uninstall) | `S_WDR_ADM` `WD_ACTVT` = `02`, `WD_COMPID` = `*`, `WD_APPLID` = `*` – or `S_DEVELOP` `DEVCLASS` = `*`, `OBJTYPE` = `WDCC`, `OBJNAME` = `*`, `P_GROUP` = `*`, `ACTVT` = `02` (SAP's app API checks it when it deletes an app; uninstall deletes the catalog with its apps) |
| Developer: SU24 values (only when SU24 values are written: check box "SU24 `S_START`", on by default, or content from the installation kit) | `S_DEVELOP` `DEVCLASS` = `*`, `OBJTYPE` = `SUSK`, `OBJNAME` = `*`, `P_GROUP` = `*`, `ACTVT` = `02` (uninstall: `06`) |
| Basis: business catalog (only with one) | `S_WDR_ADM` `WD_ACTVT` = `02` and `03`, `WD_COMPID` = `*`, `WD_APPLID` = `*` – or `S_DEVELOP` `DEVCLASS` = `*`, `OBJTYPE` = `WDCC`, `OBJNAME` = `*`, `P_GROUP` = `*`, `ACTVT` = `02` and `03` |
| Basis: role (only with one) | `S_USER_AGR` `ACT_GROUP` = the role, `ACTVT` = `02` and `64`; `01` if the role is created; `21` with a customizing request. Uninstall: `06` for a role the deployer created; `02`, `64` (and `21`) for a role of other origin – the latter not checked in advance |
| My user | `S_USER_AGR` `ACT_GROUP` = the role, `ACTVT` = `22`; `S_USER_GRP` `CLASS` = the user group of the user, `ACTVT` = `22` (the deployer also accepts `02`); `S_USER_SAS` `ACTVT` = `22`, `ACT_GROUP` = the role and blank, `CLASS` = the user group of the user, `PROFILE` = the role's generated profile (e.g. `T-*`) and blank, `SUBSYSTEM` = blank and the logical system of this client; `S_TCODE` `TCD` = `PFUD` (user comparison) |

The deployer checks `S_USER_SAS` and `PFUD` in advance only for the role and activity; the other `S_USER_SAS` fields
are checked by SAP's functions at run time. Also not checked in advance: `S_USER_STA` / `S_USER_VAL` for the menu
entries and values of the role (PFCG checks them per value), and `S_ABPLNGVS` `ACTVT` = `06` with `ABP_LNG_VS` = the
ABAP language version of the app, which SAP checks when an app is deleted if the switchable authorization scenario
`ABAP_LANGUAGE_VERSION` (transaction `SACF`) is active. A missing one appears as an `ERROR` result in a real
run; transaction `SU53` of the user shows which. We ran this page's role on an SAP S/4HANA 2025 system for step
Developer, Basis and My user; your release may check more.

## Who may clear the launchpad caches for all users?

After a launchpad change (catalog, app, role, business catalog, assignment – also on uninstall) the deployer clears
the launchpad caches with SAP's report `/UI2/INVALIDATE_GLOBAL_CACHES`: all users in all clients load the launchpad
once more, so their first start is slower. This needs `/UI2/CHIP` `/UI2/CHIP` = `X-SAP-UI2*`, `ACTVT` = `06` – SAP's report accepts `S_PB_CHIP` `CHIP_NAME` =
`X-SAP-UI2*`, `ACTVT` = `06` instead. It is
not a step and locks nothing: without it the run clears only the launchpad cache of the chosen user and of your
own user (the UI5 resources for all users), and the result row `LP_CACHE` says so – then an administrator runs
transaction `/UI2/INVAL_CACHES`.

## Check

Run the report with **Test run only** and the steps you granted. No block shows a "No authorization" line, and the
result list has no row `NO_AUTH` (a chosen step skipped for lack of authorizations). Authorizations that are not
checked in advance show up only in a real run, as `ERROR` results.

This page describes the checks of the current version; it is provided as is (see [LICENSE](../LICENSE)) – check it
against your own security concept.
