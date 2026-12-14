# Usage

For **developers** who bring their own Fiori app (OData V4 service binding) or application job catalog to the
launchpad of an on-premise or private cloud ABAP system, and for **role administrators** who run the Basis step.
`ZFAD_APP_DEPLOYER` does with SAP's own APIs what the role administration would do by hand. One report, no DDIC
objects; nothing depends on it. Authorizations: [Authorizations](authorizations.md).

## Before you start

- The service binding (or job catalog) is active, and the BSP application of your app exists – an app whose BSP
  application does not exist is skipped without a row. SU24 values need the activated service binding
  (otherwise the row `SU24_WAITING`).
- A **package for the launchpad content** (Standard ABAP, not in an abapGit repository – the launchpad content is
  not serialized), e.g. `ZMY_FIORI_NAC`. A package that records changes needs a **workbench request**.
- For the Basis step: a role name, optionally a business catalog and a **customizing request**.

## Choose the steps

Chosen by check box – one per run, one after the other, or all in one run. Each step has its own block of fields;
only the fields of the chosen steps are required.

| Step | What it does | Fields | Where it is recorded |
| --- | --- | --- | --- |
| 1 Developer | Technical launchpad catalog (object type `UIAC`, created if missing), launchpad app (`UIAD`: target mapping and tile, stable IDs), UI5 application index of the BSP application recalculated, SU24 default values (`S_START`) of the service binding or job catalog | service binding or job catalog, technical catalog, create catalog if missing (default: on), catalog title, semantic object, action, UI5 app ID, BSP application, tile title and subtitle, SU24 `S_START` (default: on), package, workbench request | Catalog and app: the package on the screen; SU24 values: the package of the service binding or job catalog. Recorded in the workbench request when that package records changes – otherwise not recorded (e.g. `$TMP`), and the row says so |
| 2 Basis | PFCG role (created if missing): the business catalog in the menu – without one the technical catalog, never both (every app would show twice) –, authorizations from SU24, profile generated. Business catalog (created if missing): references to the tiles and target mappings of the technical catalog; a title that is still the catalog ID is replaced by the technical catalog's title | technical catalog, role, create role if missing (default: on), role description, customizing request (optional), business catalog (optional), create business catalog if missing (default: on) | Role: the customizing request (roles have no package); without one, or in a client that allows no transports, the role is not recorded and the row says so. Business catalog: customizing of this client – no package, no request, repeat in every client |
| 3 My user | Assigns the role to a user (default: yourself), user comparison | user | – (user master of this client) |

Without a semantic object no app is created – only the catalog and SU24 values.

## Run a test run first

The test run (**Test run only**, the default) lists what is missing and what each step would do; the column EXPLAIN
says what happens, how it gets into the transport system and whether it can be reversed. Then run again without it.

Existing content is not overwritten, with these exceptions:

- SU24 values of an object named in the input that differ are written again from the input (`SU24_UPDATE`;
  objects only in SU24 stay).
- An existing role is extended (see "Use a role that already exists").
- A business catalog title that equals the catalog ID is replaced.

## Authorization values in the role

The values come from SU24 only. The role gets the SU24 default values of its apps, merged with the values maintained
in PFCG (they stay); the deployer itself never adds `*`, but SU24 values of the input go into the role as they are.
A field without a default value stays open (`ROLE_OPEN`) – the role grants nothing for it until the role
administration maintains it. Where every value is meant (e.g. a monitor over all processes), deliver `*` as the
SU24 default value. When an open field gets an SU24 value later, the next run merges it into the role.

## Use a role that already exists

A role the deployer did not create is extended as well: catalogs into the menu, SU24 values merged, the role
assigned. With a business catalog the deployer never puts the technical catalog next to it and removes such a node
it finds – the business catalog brings the same services and SU24 values into the role. Roles named `SAP_*` or
`/SAP*` are never changed (`ROLE_FOREIGN`): copy them first. A cross-client business catalog is not changed either
(`BCAT_FOREIGN`): maintain it in transaction `/UI2/FLPCM_CONF`.

## After the run: launchpad caches

After a launchpad change the deployer clears the launchpad caches of all users in all clients (row `LP_CACHE`): the
next launchpad start of every user is slower. Without the authorization for it only your cache and that of the
chosen user are cleared, and the row says so (see [Authorizations](authorizations.md)). Reload the launchpad in the
browser (F5) or log on again.

## Uninstall

Check **Uninstall** and the steps to reverse; the deployer runs them in the order My user, Basis, Developer. Test
run first, as always.

- My user: removes the assignment of the role to the user.
- Basis: deletes a role the deployer created – with **all** its user assignments, also those of other users (also a
  role created under the earlier name `ZAFD_APP_DEPLOYER`). A role of other origin stays: only the catalog nodes
  are removed from its menu (`UNINST_MENU`). Removes the app's references from the business catalog.
- Developer: deletes the launchpad app, **all** SU24 values of the service binding or job catalog, and the
  **whole** technical catalog – with all its apps, also apps not deployed by this run.

SU24 values that a run wrote again (`SU24_UPDATE`) are not restored.

## Example

A new app `ZUI_MY_APP_O4` in your sandbox, everything in one run:

1. Start `ZFAD_APP_DEPLOYER` (transaction `SA38`), check all three steps.
2. Object: service binding `ZUI_MY_APP_O4`, technical catalog `ZMY_CATALOG`.
3. Developer: semantic object `MyObject`, action `display`, UI5 app ID `my.app`, BSP application `ZMYAPP`, tile
   title, package `ZMY_FIORI_NAC`, workbench request.
4. Basis: role `ZMY_APP_USER`, business catalog `ZBC_MY_APP` (optional), customizing request (optional).
5. My user: your own user is the default.
6. F8 with **Test run only**, check the list, then again without it.

## Check

Open the launchpad (reload with F5): the tile of your app is in the catalog of your role and starts the app. The
result list has no row with an `ERROR` result.

Every row of the result list is a finding with a category; the categories are listed in
[Calling it from a program](calling-from-a-program.md#categories).
