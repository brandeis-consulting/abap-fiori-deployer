# Changelog

[BREAKING]: you have to act.

## v0.4.0 – 2026-12-30

**Fixed**

- The result says when the BSP application of the app is not in the system.
- A role with a cross-client business catalog no longer loses your app. If you used one before, check your roles:
  [Business catalog](https://github.com/brandeis-consulting/abap-fiori-deployer/blob/main/docs/usage.md#business-catalog)
- The result shows a status for each row and a summary at the top.
- Click a finding to read its full texts below the list.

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
