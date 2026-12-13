# Authorizations

When the screen is shown, the deployer checks for every step the authorizations that SAP's APIs check (read from
their source). A step without them stays visible but locked, with a line naming what is missing (e.g.
`No authorization: S_USER_AGR ZMY_ROLE activity 22`). The APIs check again at run time; their errors are `ERROR`
results.

| Step | Authorization (checked in advance) | API |
| --- | --- | --- |
| Developer | `S_DEVELOP` object type `UIAC` and `UIAD` in the package, activity 01 (uninstall: 06); `S_DEVELOP` object type `SUSK`, activity 02 (uninstall: 06) | `CL_SUI_TM_CAT_WRITER`, `CL_SUI_TM_APP_WRITER` / `_MODIFIER`; `CL_SU2X_API` |
| Basis | `S_USER_AGR` for the role, activity 02 and 64, 01 if it is created, 21 with a request (uninstall: 06) | `PRGN_RFC_CREATE_AGR_MULTIPLE`, `CL_PFCG_MENU_MODIFY`, `PRGN_AUTO_GENERATE_PROFILE_NEW`, `PRGN_ACTIVITY_GROUP_DELETE` |
| My user | `S_USER_AGR` for the role, activity 22; `S_USER_GRP` for the user's group, activity 22 (or 02, by customizing) | `PRGN_RFC_ADD_USERS` / `PRGN_USER_ASSIGNMENT_CHANGE` |

Not checked in advance: `S_USER_STA` / `S_USER_VAL` for the menu applications and values (PFCG checks them per
value); the business catalog API has no authorization check of its own.

Clearing all launchpad caches after a launchpad change (row `LP_CACHE`, report `/UI2/INVALIDATE_GLOBAL_CACHES`)
needs `S_PB_CHIP` for `X-SAP-UI2*`, activity 06. It is not a step and locks nothing: without it the run clears
only the cache of the chosen user and of your own user and says so in the row.
