# Usage

For developers who bring their own Fiori app (OData V4 service binding) to the launchpad, and for the people who
run step 2 or step 3 for them.

## Before you start

- The service binding is active and published (ADT: Publish).
- The BSP application of the app exists. The UI5 app ID is `sap.app.id` in its `manifest.json`.
- A name for a new technical catalog, e.g. `ZMY_APP_TC`. Use it for this app only: an uninstall deletes the whole
  catalog.
- A package for the launchpad content, e.g. `ZMY_FIORI_NAC`: Standard ABAP, not part of an abapGit repository.
- A role name and the [requests](#requests).

## Run it

1. Start `ZFAD_APP_DEPLOYER`.
2. Enter **Service binding (OData V4)**. Select the steps and fill their fields:

   | Step | Creates | Fields |
   | --- | --- | --- |
   | 1 Developer | technical catalog, launchpad app, start authorization `S_START` in SU24 | Technical catalog, Semantic object, Action, UI5 app ID, BSP application, Tile: title, Package of launchpad content, Workbench request |
   | 2 Basis | role with the catalog and the authorizations from SU24, profile | Technical catalog, Role, Customizing request |
   | 3 User | assignment of the role to one user | Role, User |

3. Press F8 with **Test run only** (the default) and check the result. Click a finding to read the full texts of its row below the list:
   - Row `LP_APP_WAITING`: the BSP application is not in the system, so step 1 would not create the app. Correct **BSP
     application**, or deploy the UI5 application first. Then repeat the test run.
   - No row for the launchpad app: check **Semantic object**. If it is correct, the technical catalog already has an
     app with this semantic object and action, and the deployer does not change it.
   - No row for SU24: check **Service binding**. If it is correct, there is nothing to add.
4. Switch **Test run only** off and run step 1 alone.
5. Run step 2 as described in [Authorizations of the role](#authorizations-of-the-role).
6. Run step 3 and reload the launchpad (F5). The user finds the app in the App Finder and can start it.

If you lack authorizations for a step, it is locked, or skipped with the row `NO_AUTH`. Someone who has them can run it
alone, with the same values.

## Requests

| Request | Step | You need it if |
| --- | --- | --- |
| Workbench request | 1 | the package of the launchpad content, of the service binding or of the job catalog records changes |
| Customizing request | 2 | the role goes to other systems |

**Enter the requests before the first real run.** The report stops only if the package of the launchpad content needs
one. Otherwise it changes the system without recording it, and the row says "not recorded".

## Authorizations of the role

For the person responsible for the role. The deployer writes only the start authorization `S_START` to SU24.

1. **Complete SU24.** Add the authorization objects that the app or job checks. The role takes its authorizations from
   there.
2. **Do a test run of step 2 alone, after step 1 has run.** Step 2 merges the whole role. An existing role loses the
   values that SU24 no longer proposes, also those of other apps. Values you changed in PFCG stay.
   - The row `ROLE_UPDATE` does not name all lost values: it never shows values of `S_START`, `S_SERVICE`,
     `S_TCODE`, `S_RFC` or of removed apps.
   - If the role is in use, compare it in PFCG before and after the real run.
3. **Run step 2, then fill the open fields.** The result names them (click the finding), later the row
   `ROLE_OPEN` of another test run. Until they have values, the deployer generates no profile: maintain them and
   generate it in PFCG.
4. **Look for delete in PFCG** (field `ACTVT`, value 06, `*` or a range with 06). The deployer does not warn you. Check
   again after each run that changes the role.

If you change SU24 later, merge the role in PFCG: step 2 does not start a merge for this change alone.

## Business catalog

Leave **Business catalog** empty unless your roles use business catalogs. If you enter one, step 2 adds the apps of
the technical catalog to it, removes its references to deleted apps of this catalog, and puts it into the role in
place of the technical catalog.

- **The role gets all apps of the business catalog**, not only yours.
- **A cross-client business catalog is not changed.** It was made in `/UI2/FLPCM_CONF`, and step 2 shows the row
  `BCAT_FOREIGN` for it. Add your app to it there, after step 1 and before step 2.
  - **Check:** the business catalog has the tile and the target mapping of every app of the technical catalog.
  - **While one is missing,** a technical catalog that is already in the role stays there. A role without it does not
    get your app.
  - **You added the app only after step 2:** if the technical catalog is in the role, run step 2 again. It removes the
    technical catalog from the role. If it is not in the role, step 2 does not add the app. Use PFCG instead:
    update the role menu, merge the authorizations and generate the profile.
- **It is not transported.** The other clients that get the role need it too: create it there with SAP's tools, or
  with step 2 of this report and an **empty field Role**.
- Users of other roles with this business catalog can start the new app only after you update these roles in PFCG.

## Job catalog without an app

Enter the active job catalog in **Application job catalog**, the role and the [requests](#requests). Leave the service
binding, the fields of the app, the technical catalog, the package and the business catalog empty. Run the steps as
for an app; there is no row for a launchpad app.

## Update from a version before 0.3

You have an earlier version if step 3 on the screen is called "My user". It did not record the SU24 values in the
request, so they do not reach your next system with a transport.

Do this for each service binding and each job catalog:

1. Pull the repository again, or replace the source of your copy.
2. Enter the service binding (or the job catalog) and a workbench request. Select only step 1, switch **Test run
   only** off and run.
3. The row `SU24_UPDATE` says "recorded in" and your request. No such row: check the name you entered. If it is
   correct, there is nothing to record.
4. Check the SU24 values that you maintained yourself: an earlier version may have replaced them (if you started it on
   the screen, only those of `S_START`). Correct them in SU24, then merge the roles in PFCG.

If you uninstalled with an earlier version, the deletion of the SU24 values is not in the request either: check them in
the next systems.

## Uninstall

Select **Uninstall the chosen steps instead** and the steps. Enter the same values as for the installation, the package
too, and requests that are not released yet. Do a test run first. Its rows do not name everything:
read on.

The requests carry the deletions of step 1 and of the role to the next systems. Changes in the business catalog and of
step 3 are not transported.

### Step 1: technical catalog and SU24

- The **whole technical catalog** is deleted, with all its apps.
- **All SU24 values** of the service binding or job catalog are deleted, your own included. Other roles with the app
  lose these values at their next merge.

### Step 2: the role

**A role that the deployer created is deleted with all its user assignments, also if you changed it later.** The
test run shows it as `UNINST_ROLE`. A copy of such a role is deleted too: the deployer knows its role by the first
line of the long text ("Created by …"). To keep a role, remove this line in all languages.

Another role stays, but:

- **The business catalog you entered leaves its menu, with all its other apps.** The technical catalog and the job
  catalog leave the menu too.
- It is merged again. Values that SU24 no longer proposes are removed, and no row names them.
- With open fields, the old profile stays active until you generate a new one in PFCG.

To keep the business catalog in the role, run step 2 with an **empty field Role** and update the role in PFCG.

### Step 2: the business catalog

The business catalog stays and loses the references to your app. **If Service binding or Semantic object is empty, it
loses the references to all apps of the technical catalog.** A cross-client business catalog is not changed:
remove your app from it in `/UI2/FLPCM_CONF`.

### Step 3: the user

The role is removed from the user, whoever assigned it.
