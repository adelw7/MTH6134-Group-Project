# MTH6134 Statistical Modelling II: Group L

Statistical analysis of the 2023/24 Midland Premier League season for Ashford United FC.

## Where things are

| Folder or file | What it holds |
|---|---|
| `league_players.csv`, `ashford_matches.csv` | The two datasets. Every script reads them from the repository root. |
| `MTH6134.Rproj` | Open this in RStudio so the working directory is the repository root. |
| `code/` | One final R script per analysis (`question1_injuries.R`, `q2_goals.R`, `q3_minutes.R`) and `eda_figures.R`, plus our weekly exploration scripts. |
| `outputs/graphs/` | Figures written by the scripts. The report reads its figures from here. |
| `outputs/model_results/` | Text output written by the scripts. |
| `notes/decision-notes.md` | Every modelling decision and the reason for it. |
| `notes/who-did-what.md` | Who did each piece of work. |
| `notes/engagement-log.md` | Meetings, attendance, deadlines and reminders. |
| `reports/group_report.tex` | The group report. We edit it together on Overleaf. |

## Running the code

1. Open `MTH6134.Rproj` in RStudio. This makes the repository root the working directory, so the relative paths in every script work.
2. Install the packages once: `install.packages(c("lme4", "rlang"))`.
3. Run a script, for example `source("code/q3_minutes.R", echo = TRUE)`. It writes its outputs into `outputs/`.

Do not use `file.choose()` or a full path such as `/Users/name/...` in a script. Either one stops the code running on anyone else's computer.

## Conventions

1. File names are lower case with underscores, no spaces, and always have an extension: `q2_goals.R`, `q2_residuals.png`, `q2_results.txt`. Outputs start with their question number.
2. Commit messages say what changed, for example "Add Q2 sensitivity check" rather than "Add files via upload".
3. Commit under your own GitHub account. The history is part of how individual contributions are weighted.
4. After each piece of work, add it to `notes/who-did-what.md`, and record any modelling decision in `notes/decision-notes.md`.
5. Individual reports are submitted on QM+ by each person. They never go in this repository.

## Deadline

The group report and contribution log are due on Wednesday 6 January 2027 at 23:59. We aim to submit on Tuesday 5 January.
