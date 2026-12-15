# Usage

For **developers** who bring their own Fiori app (OData V4 service binding) or application job catalog to the
launchpad, and for whoever runs the Basis or My user step for them.

## Before you start

- The service binding (or job catalog) is active and the service binding is published (ADT: Publish).
- The BSP application of your app exists (abapGit creates it). The UI5 app ID is `sap.app.id` in its
  `manifest.json`.
- A **package for the launchpad content** (Standard ABAP, not in an abapGit repository), e.g. `ZMY_FIORI_NAC`, and a
  workbench request if that package records changes.
- For the Basis step: a role name, optionally a business catalog and a customizing request.

## Run it

1. Start `ZFAD_APP_DEPLOYER` (transaction `SA38`).
2. Enter the service binding (or job catalog) and the technical catalog.
3. Check the steps you want and fill their fields:

   | Step | What it does | Fields |
   | --- | --- | --- |
   | 1 Developer | Technical catalog, launchpad app (target mapping and tile), SU24 default values | semantic object, action, UI5 app ID, BSP application, tile title, package, workbench request |
   | 2 Basis | PFCG role with the catalog and the SU24 values, generated profile; business catalog (optional, client-local, not transported) | role, business catalog, customizing request |
   | 3 My user | Assigns the role to a user and runs the user comparison | user (default: yourself) |

4. Press F8 with **Test run only** (the default). The list shows what is missing and what each step would do.
5. Run again without the test run, then reload the launchpad (F5).

Without a semantic object no app is created – only the catalog and the SU24 values.

## What you see

Every row of the result list is a finding: its category, the action, and the result after a real run. A column
explains each category, how the change reaches the transport system and whether it can be reversed. A row says
"not recorded" when the package or client records no changes.

A step you lack the authorizations for is locked on the screen, with a line naming what is missing, and appears as a
row `NO_AUTH` – you see it before anything changes. Hand that step to someone who has the rights; each step also
runs on its own, with the same input.

## Good to know

- Existing content stays. Exceptions: SU24 values of the input that differ are written again; an existing role is
  extended (with a business catalog, the technical catalog is removed from its menu); in the business catalog,
  references to apps that no longer exist are removed.
- The role gets its authorization values from SU24 only. A field without an SU24 default value stays open
  (`ROLE_OPEN`) until it is maintained in PFCG. Roles named `SAP_*` are never changed.
- After a launchpad change the deployer clears the launchpad caches of all users; the next launchpad start is
  slower.

## Uninstall

Check **Uninstall** and the steps to reverse; test run first. Uninstall deletes the role the deployer created (with
all its user assignments), the **whole** technical catalog with all its apps, and **all** SU24 values of the service
binding or job catalog. A role of other origin stays; only the catalog is removed from its menu.

## Check

The tile of your app is in the launchpad and starts the app, and the result list has no row with an `ERROR` result.
