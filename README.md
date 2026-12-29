# ABAP Fiori Deployer

One report for ABAP developers that brings their own Fiori app to the launchpad of an on-premise or private cloud ABAP
system: technical catalog, launchpad app, start authorization in SU24, role and role assignment.

It replaces the manual steps in several transactions that are left after abapGit has delivered your service binding. It
uses SAP's own APIs (some are not released and can change with an upgrade) and changes no database table directly. It is
a helper tool for a sandbox, a trial system or your development system.

## Quickstart

1. Get the report `ZFAD_APP_DEPLOYER`: pull this repository with abapGit into a local package (e.g. `$ZFAD`). Or
   copy [`src/zfad_app_deployer.prog.abap`](src/zfad_app_deployer.prog.abap) into a new report in `$TMP` and
   activate it.
2. Start it, fill the fields and run it with **Test run only** (the default): [Usage](docs/usage.md).
3. Switch the test run off and run step 1. Complete the
   [authorizations](docs/usage.md#authorizations-of-the-role), then run steps 2 and 3. The user finds the app in the App
   Finder of the launchpad.

You can delete the report after the run: the launchpad content works without it.

**Uninstall deletes more than the deployer added**, for example the whole technical catalog and the role with all
its user assignments. Read [Uninstall](docs/usage.md#uninstall) first.

## License

[MIT](LICENSE). The report is provided as is, without warranty and without an obligation to give support. Test it
in a sandbox first. Security issues: [SECURITY.md](SECURITY.md).

Not affiliated with or endorsed by SAP SE or the abapGit project. SAP, SAP Fiori, ABAP and other SAP products and
services mentioned are trademarks or registered trademarks of SAP SE (or an SAP affiliate company) in Germany and
other countries. GitHub is a trademark of GitHub, Inc.
