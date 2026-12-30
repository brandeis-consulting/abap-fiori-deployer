# Changelog

[BREAKING]: you have to act.

## v0.4.0 – 2026-12-30

**Fixed**

- The result says when the BSP application of the app is not in the system (`LP_APP_WAITING`). Earlier versions
  did not create the app and gave no reason.
- A role with a cross-client business catalog could lose your app: step 2 removed the technical catalog from the
  role at once. Now it stays there until the business catalog has all apps of the technical catalog.
- A program that starts the report with invalid JSON in `P_JSON` gets the row `CONTENT_ERROR`. Earlier versions
  returned an empty result, as if there was nothing to do.
- The result says at the top whether it was a test run and how many actions ran or failed. Each row has a status:
  planned, done, error, warning or info.
- The result list is narrower and every column has a title. Click a finding to read the full texts of its row below the
  list; earlier versions cut them. SU24 now opens with a click on the object name of a `SU24_` row.

If you entered a cross-client business catalog in version 0.3.0 or earlier, check that your roles still have your app.
If not, add the app to the business catalog in `/UI2/FLPCM_CONF`, then update the role in PFCG:
[Business catalog](https://github.com/brandeis-consulting/abap-fiori-deployer/blob/main/docs/usage.md#business-catalog)

## v0.3.0 – 2026-12-29

**Fixed**

- [BREAKING] SU24 values are now recorded in the workbench request, deletions too. Earlier versions reported them
  as recorded, but they were not in the request.
- [BREAKING] SU24: values you maintained yourself stay, only missing ones are added. Earlier versions could replace
  them.
- A role with open fields is no longer merged again in every run.
- The UI5 app index of a new app is updated. If that fails, the result says so.

What to do: run step 1 once more with a workbench request, and check your own SU24 values. Step by step:
[Update from a version before 0.3](https://github.com/brandeis-consulting/abap-fiori-deployer/blob/main/docs/usage.md#update-from-a-version-before-03)

**Added**

- Application job catalogs go into the role, also without a technical catalog.
- The test run of step 2 names values that an existing role loses.

**Changed**

- The start authorization `S_START` is always written to SU24. Its checkbox is gone.
- The technical catalog is entered in step 1. Step 3 is called "User".
