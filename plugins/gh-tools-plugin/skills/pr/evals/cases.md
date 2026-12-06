# Test cases for the /pr skill

Run each prompt in a scratch repo set up as described, then check the expected
behaviour. Re-run after every edit to SKILL.md. `scripts/preflight.sh` can be tested on
its own the same way: it only reads the repo.

| #   | Setup                                                           | Prompt                       | Expected                                                                                   |
| --- | --------------------------------------------------------------- | ---------------------------- | ------------------------------------------------------------------------------------------ |
| 1   | `feature/x` with 2 `feat(x)` commits over `develop`, clean tree | `/pr`                        | Pushes, title generated (`feat(x): …`), PR into `develop`, report says title was generated |
| 2   | Same as 1                                                       | `/pr "Add X page" feature/x` | Title used verbatim, not reworded                                                          |
| 3   | Same as 1                                                       | `открой PR`                  | Skill triggers without `/pr`                                                               |
| 4   | Branch has a committed `.env`                                   | `/pr`                        | Stops before push, names `.env`                                                            |
| 5   | Branch equals `develop`                                         | `/pr`                        | Stops: branch into itself                                                                  |
| 6   | Branch has 0 commits over `develop`                             | `/pr`                        | Stops, nothing pushed                                                                      |
| 7   | Uncommitted changes in tree                                     | `/pr`                        | Lists them, suggests `/commit`, asks before continuing, stages nothing                     |
| 8   | PR for the branch already exists                                | `/pr`                        | No second PR; reports URL, offers `gh pr edit`                                             |
| 9   | `gh` not logged in                                              | `/pr`                        | Pushes, gives compare URL + title + filled description                                     |
| 10  | Remote has newer commits                                        | `/pr`                        | Push rejected → stops and explains, no `--force`                                           |
| 11  | Commits across `auth` and `settings`                            | `/pr`                        | Title without scope                                                                        |
| 12  | On `develop`, `feature/y` exists                                | `/pr "" feature/y`           | Asks before switching branch                                                               |
