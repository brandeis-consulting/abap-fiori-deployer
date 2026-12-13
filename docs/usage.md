# Usage

`ZFAD_APP_DEPLOYER` deploys one Fiori app (OData V4 service binding) or application job catalog to the launchpad
of an on-premise or private cloud ABAP system, with SAP's own APIs – the way the role administration would do it
by hand. One report, no DDIC objects; nothing depends on it.

## Three steps

Chosen by check box – one per run, one after the other, or all in one run. Each step has its own block of fields;
only the fields of the chosen steps are required. Shared by all steps: service binding or job catalog and the
technical catalog.

| Step | What it does | Fields | Recorded in |
| --- | --- | --- | --- |
| 1 Developer | Technical launchpad catalog (UIAC, created if missing), launchpad app (UIAD: target mapping and tile, stable IDs) and SU24 default values (`S_START`) of the service binding or job catalog | Create catalog if missing, catalog title, semantic object, action, UI5 app ID, BSP application, tile title and subtitle, SU24 `S_START`, **package** (Standard ABAP), **workbench request** | The package and request on the screen |
| 2 Basis | PFCG role (created if missing): the business catalog in the menu – without one the technical catalog, never both (every app would show twice) –, authorizations from SU24, profile generated. Business catalog (created if missing): references to the tiles and target mappings of the technical catalog | Role, create role if missing, role description, **customizing request**, business catalog, create business catalog if missing | Role: the customizing request (roles have no package). Business catalog: customizing of this client – no package, no request, repeat in every client |
| 3 My user | Assigns the role to a user (default: yourself), user comparison | User | – (user master of this client) |

After any launchpad change of a run (catalog, app, role, business catalog, assignment) the deployer clears all
launchpad caches of the system with SAP's report `/UI2/INVALIDATE_GLOBAL_CACHES` (row `LP_CACHE`): every user
loads the launchpad once more, so the first start is slower. This needs `S_PB_CHIP` for `X-SAP-UI2*`, activity 06;
without it only the cache of the chosen user and of your own user is cleared, and the row says so – then an
administrator runs transaction `/UI2/INVAL_CACHES`. Reload the launchpad in the browser (F5) or log on again
afterwards.

## Test run

The test run (default) lists what is missing and what each step would do; the column EXPLAIN says what happens,
how it gets into the transport system and whether it can be reversed. Existing content is never overwritten, with
one exception: SU24 values of an object named in the input that differ are written again from the input
(`SU24_UPDATE`; objects only in SU24 stay).

## Authorization values

Authorization values come from SU24 only. The role gets the SU24 default values of its apps, merged with the
values maintained in PFCG (they stay); the deployer never adds `*`. A field without a default value stays open
(`ROLE_OPEN`) – then the role grants nothing for it until the role administration maintains it. Where every value
is meant (e.g. a monitor over all processes), deliver `*` as the SU24 default value. When an open field gets an
SU24 value later, the next run merges it into the role.

## Roles of other origin

A role the deployer did not create is extended as well: catalogs into the menu, SU24 values merged, the role
assigned. An uninstall then removes only the catalog nodes from the menu and the assignment – the role stays
(`UNINST_MENU`). A role the deployer created is deleted on uninstall, also one created under its earlier name
`ZAFD_APP_DEPLOYER`. With a business catalog the deployer never
puts the technical catalog next to it and removes such a node it finds – the business catalog brings the same
services and SU24 values into the role. SAP roles (`SAP_*`, `/SAP*`) are never
changed (`ROLE_FOREIGN`): copy them first. A cross-client business catalog only gets a hint.

## Uninstall

Reverses the chosen steps (My user, Basis, Developer): removes the assignment, deletes or reduces the role as
above, removes the app's references from the business catalog, deletes launchpad app, SU24 values and catalog.

## Example

A new app `ZUI_MY_APP_O4` in your sandbox, everything in one run:

1. Start `ZFAD_APP_DEPLOYER`, check all three steps.
2. Object: service binding `ZUI_MY_APP_O4`, technical catalog `ZMY_CATALOG`.
3. Developer: semantic object `MyObject`, action `display`, UI5 app ID `my.app`, BSP application `ZMYAPP`, tile
   title, package `ZMY_FIORI_NAC` (Standard ABAP), workbench request.
4. Basis: role `ZMY_APP_USER`, business catalog `ZBC_MY_APP` (optional), customizing request (optional).
5. My user: your own user is the default.
6. F8 with **Test run only**, check the list, then again without it.

## Findings

Every row of the result list is a finding with a category. The full list with what each one does is in the header
of [`src/zfad_app_deployer.prog.abap`](../src/zfad_app_deployer.prog.abap).
