# ABAP Fiori Deployer

Brings your Fiori app to the launchpad of an on-premise or private cloud ABAP system – technical catalog,
launchpad app, SU24 values, role, business catalog and role assignment – with SAP's own (partly unreleased) APIs,
no direct table changes, in one report.

For ABAP developers who build their own Fiori apps, and for the role administrators of their systems.

## Why

abapGit delivers your service binding, but not what makes the app usable: the launchpad catalog and app, the
authorization defaults, the role. Usually that is a page of manual steps in several transactions, split between
developer and role administration. The deployer does these steps and checks the main authorizations first. It
records the changes in the requests you name where the package and the client record changes; the business
catalog is client-local and never transported. The result list says for each change whether it was recorded.

It is meant for in-house development: your own Fiori apps (OData V4 service bindings) and application job catalogs,
in a sandbox, a trial system or your development system, where the developer is often the administrator as well.
Together its steps let a user grant authorizations to themselves – see [Authorizations](docs/authorizations.md)
before you offer it in a shared system.

## Quickstart

1. Get the report `ZFAD_APP_DEPLOYER`: pull this repository with abapGit into a local package (e.g. `$ZFAD`), or
   copy [`src/zfad_app_deployer.prog.abap`](src/zfad_app_deployer.prog.abap) into a new report in `$TMP`
   and activate it.
2. Start it, enter the service binding (or job catalog) and the technical catalog, choose the steps and fill their
   fields – for step Developer the semantic object, action, UI5 app ID, BSP application, a package for launchpad
   content and a workbench request ([Usage](docs/usage.md)).
3. Run with **Test run only** (the default): the list shows what is missing and what each step would do.
4. Run again without the test run, then reload the launchpad (F5): the tile is there.

Nothing depends on the report – delete it when you no longer need it.

## Three steps

Chosen by check box – one per run, one after the other, or all in one run:

| Step | What it does |
| --- | --- |
| 1 Developer | Technical launchpad catalog, launchpad app (target mapping and tile) and SU24 default values – in your package and workbench request |
| 2 Basis | Business catalog with references to the tiles; PFCG role with that catalog (without one: the technical catalog) and the SU24 authorizations, generated profile |
| 3 My user | Assigns the role to a user (default: yourself) |

After a launchpad change the deployer clears the launchpad caches of all users, so everybody's next launchpad start
is slower.

Existing content is not overwritten, except SU24 values of the input that differ; existing roles are extended and the
business catalog is cleaned up ([Usage](docs/usage.md#run-a-test-run-first)). An
uninstall removes what the steps created – including the whole technical catalog and all SU24 values of the
service binding – and a deleted role loses all its user assignments ([Usage](docs/usage.md#uninstall)).

## More

- [Usage](docs/usage.md) – fields of each step, test run, uninstall, example
- [Authorizations](docs/authorizations.md) – what each step needs and allows
- [Calling it from a program](docs/calling-from-a-program.md) – `SUBMIT` with JSON, parameters, result rows

## License

[MIT](LICENSE) – provided as is, without warranty or support obligation; test in a sandbox first. Security issues:
[SECURITY.md](SECURITY.md).

Not affiliated with or endorsed by SAP SE or the abapGit project. SAP, SAP Fiori, ABAP and other SAP products and
services mentioned are trademarks or registered trademarks of SAP SE (or an SAP affiliate company) in Germany and
other countries. GitHub is a
trademark of GitHub, Inc.
