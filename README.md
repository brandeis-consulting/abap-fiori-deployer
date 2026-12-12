# ABAP Fiori Deployer

Brings your Fiori app to the launchpad of an on-premise or private cloud ABAP system – technical catalog,
launchpad app, SU24 values, role, business catalog and role assignment – with SAP's own APIs, in one report.

## Why

abapGit delivers your service binding, but not what makes the app usable: the launchpad catalog and app, the
authorization defaults, the role. Usually that is a page of manual steps in several transactions, split between
developer and role administration. The deployer does these steps, checks the authorizations first and records
everything in the requests you name.

It is meant for in-house development: your own Fiori apps (OData V4 service bindings) and application job catalogs,
in a sandbox, a trial system or your development system, where the developer is often the administrator as well.

## Quickstart

1. Get the report `ZFAD_APP_DEPLOYER`: pull this repository with abapGit into a local package (e.g. `$ZFAD`), or
   copy [`src/zfad_app_deployer.prog.abap`](src/zfad_app_deployer.prog.abap) into a new report in `$TMP`
   and activate it.
2. Start it, enter the service binding (or job catalog) and the technical catalog, choose the steps.
3. Run with **Test run only** (the default): the list shows what is missing and what each step would do.
4. Run again without the test run.

Nothing depends on the report – delete it when you no longer need it.

## Three steps

Chosen by check box – one per run, one after the other, or all in one run:

| Step | What it does |
| --- | --- |
| 1 Developer | Technical launchpad catalog, launchpad app (target mapping and tile) and SU24 default values – in your package and workbench request |
| 2 Basis | Business catalog with references to the tiles; PFCG role with that catalog (without one: the technical catalog) and the SU24 authorizations, generated profile |
| 3 My user | Assigns the role to a user (default: yourself) |

Existing content is never overwritten. An uninstall reverses the chosen steps.

## More

- [Usage](docs/usage.md) – fields of each step, test run, uninstall, example
- [Authorizations](docs/authorizations.md) – what each step needs and why
- [Calling it from a program](docs/calling-from-a-program.md) – `SUBMIT` with JSON, findings from memory

## License

[MIT](LICENSE). Security issues: [SECURITY.md](SECURITY.md). Not affiliated with or endorsed by SAP SE or the abapGit
project.
