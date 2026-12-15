# ABAP Fiori Deployer

Brings your Fiori app to the launchpad of an on-premise or private cloud ABAP system – technical catalog,
launchpad app, SU24 values, role, business catalog and role assignment – with SAP's own (partly unreleased) APIs,
no direct table changes, in one report.

For ABAP developers who build their own Fiori apps.

## Why

abapGit delivers your service binding, but not what makes the app usable: the launchpad catalog and app, the
authorization defaults, the role. Usually that is a page of manual steps in several transactions. The deployer is a
helper report that does them for you, in a sandbox, a trial system or your development system.

## Quickstart

1. Get the report `ZFAD_APP_DEPLOYER`: pull this repository with abapGit into a local package (e.g. `$ZFAD`), or
   copy [`src/zfad_app_deployer.prog.abap`](src/zfad_app_deployer.prog.abap) into a new report in `$TMP`
   and activate it.
2. Start it, enter the service binding and the technical catalog, choose the steps (Developer, Basis, My user) and
   fill their fields ([Usage](docs/usage.md)).
3. Run with **Test run only** (the default): the list shows what is missing and what each step would do.
4. Run again without the test run, then reload the launchpad (F5): the tile is there.

The deployer checks your authorizations first: a step you may not run is shown as locked, before anything changes,
so you can hand it to someone who may. Uninstall deletes the whole technical catalog and all SU24 values of the
service binding. Nothing depends on the report – delete it when you no longer need it.

## License

[MIT](LICENSE) – provided as is, without warranty or support obligation; test in a sandbox first. Security issues:
[SECURITY.md](SECURITY.md).

Not affiliated with or endorsed by SAP SE or the abapGit project. SAP, SAP Fiori, ABAP and other SAP products and
services mentioned are trademarks or registered trademarks of SAP SE (or an SAP affiliate company) in Germany and
other countries. GitHub is a trademark of GitHub, Inc.
